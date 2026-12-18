import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Runs the hook script [name] the way Claude Code does: with the event as
/// JSON on its standard input.
Future<({int exitCode, String stderr})> _run(
  String name,
  Map<String, Object?> event,
) async {
  final process = await Process.start('.claude/hooks/$name.sh', []);
  process.stdin.write(jsonEncode(event));
  await process.stdin.close();
  final [_, stderr] = await Future.wait([
    process.stdout.transform(utf8.decoder).join(),
    process.stderr.transform(utf8.decoder).join(),
  ]);
  return (exitCode: await process.exitCode, stderr: stderr);
}

Map<String, Object?> _edit(String path, {String tool = 'Edit'}) => {
  'hook_event_name': 'PreToolUse',
  'tool_name': tool,
  'tool_input': {'file_path': path, 'content': '"file_path": "a.g.dart"'},
};

void main() {
  final settings = jsonDecode(
    File('.claude/settings.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  group('.claude/settings.json', () {
    test('AC-H3 every hook runs a script of the repository that exists', () {
      final hooks = settings['hooks'] as Map<String, dynamic>;
      final commands = [
        for (final groups in hooks.values.cast<List<dynamic>>())
          for (final group in groups.cast<Map<String, dynamic>>())
            for (final hook
                in (group['hooks'] as List<dynamic>)
                    .cast<Map<String, dynamic>>())
              hook['command'] as String,
      ];

      expect(hooks.keys, equals(['PreToolUse', 'PostToolUse', 'Stop']));
      expect(commands, hasLength(3));
      for (final command in commands) {
        const root = r'${CLAUDE_PROJECT_DIR}/';
        expect(command, startsWith('$root.claude/hooks/'));

        final script = File(command.substring(root.length));
        expect(script.existsSync(), isTrue, reason: command);
        expect(script.statSync().modeString(), contains('x'), reason: command);
      }
    });

    test('G-P4 turns off the trailers that the agent adds to commits', () {
      final attribution = settings['attribution'] as Map<String, dynamic>;

      expect(attribution['commit'], isEmpty);
      expect(attribution['sessionUrl'], isFalse);
    });

    test('0008 does not widen what an agent may run without asking', () {
      final permissions = settings['permissions'] as Map<String, dynamic>?;

      expect(permissions?['allow'], isNull);
      expect(permissions?['defaultMode'], isNull);
    });
  });

  group(
    '.claude/hooks',
    skip: Process.runSync('which', ['jq']).exitCode == 0
        ? null
        : 'the hooks read their input with jq, which is not installed',
    () {
      late Directory temp;

      setUp(() {
        temp = Directory.systemTemp.createTempSync('hooks_test');
        addTearDown(() => temp.deleteSync(recursive: true));
      });

      File write(String path, String content) => File('${temp.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(content);

      group('guard_edit', () {
        test('AC-H3 blocks a hand edit of generated code', () async {
          final result = await _run(
            'guard_edit',
            _edit('${Directory.current.path}/lib/app/routes.g.dart'),
          );

          expect(result.exitCode, equals(2));
          expect(
            result.stderr,
            contains('routes.g.dart is not edited by hand'),
          );
          expect(result.stderr, contains('dart run build_runner build'));
        });

        test('AC-H3 blocks writing over a golden image', () async {
          final result = await _run(
            'guard_edit',
            _edit('/repo/test/goldens/ci/app_theme.png', tool: 'Write'),
          );

          expect(result.exitCode, equals(2));
          expect(result.stderr, contains('flutter test --update-goldens'));
        });

        test('AC-H3 lets the edit of a hand-written file through', () async {
          final result = await _run(
            'guard_edit',
            _edit('${Directory.current.path}/lib/app/routes.dart'),
          );

          expect(result.exitCode, equals(0));
          expect(result.stderr, isEmpty);
        });
      });

      group('format_dart', () {
        Map<String, Object?> edited(File file) => {
          'hook_event_name': 'PostToolUse',
          'tool_name': 'Edit',
          'tool_input': {'file_path': file.path},
        };

        test('AC-H3 formats the Dart file that was edited', () async {
          final file = write('a.dart', 'void  main( ){print( 1 );}');

          final result = await _run('format_dart', edited(file));

          expect(result.exitCode, equals(0));
          expect(
            file.readAsStringSync(),
            equals('void main() {\n  print(1);\n}\n'),
          );
        });

        test('AC-H3 leaves a file that is not Dart as it is', () async {
          final file = write('a.md', 'void  main( ){}');

          final result = await _run('format_dart', edited(file));

          expect(result.exitCode, equals(0));
          expect(file.readAsStringSync(), equals('void  main( ){}'));
        });

        test(
          'AC-H3 does not interrupt on a file that does not parse',
          () async {
            final file = write('a.dart', 'void main( {');

            final result = await _run('format_dart', edited(file));

            expect(result.exitCode, equals(0));
            expect(result.stderr, isEmpty);
            expect(file.readAsStringSync(), equals('void main( {'));
          },
        );
      });

      group('stop_check', () {
        /// A repository whose quick verification ends with [exitCode], and
        /// leaves in `ran` the arguments it was called with.
        void fakeRepository({required int exitCode}) {
          Process.runSync('git', ['init', '--quiet', temp.path]);
          write(
            'tool/check.sh',
            '#!/usr/bin/env bash\n'
                'echo "\$@" > "\$(dirname "\$0")/../ran"\n'
                'echo "Changed lib/a.dart"\n'
                'exit $exitCode\n',
          );
          Process.runSync('chmod', ['+x', '${temp.path}/tool/check.sh']);
          Directory('${temp.path}/packages/app_ui').createSync(recursive: true);
        }

        Map<String, Object?> stop({required bool continuing}) => {
          'hook_event_name': 'Stop',
          'cwd': '${temp.path}/packages/app_ui',
          'stop_hook_active': continuing,
        };

        File ran() => File('${temp.path}/ran');

        test(
          'AC-H3 runs the quick verification where the agent works',
          () async {
            fakeRepository(exitCode: 0);

            final result = await _run('stop_check', stop(continuing: false));

            expect(result.exitCode, equals(0));
            expect(ran().readAsStringSync().trim(), equals('--quick'));
          },
        );

        test('AC-H3 hands a failing verification back to the agent', () async {
          fakeRepository(exitCode: 1);

          final result = await _run('stop_check', stop(continuing: false));

          expect(result.exitCode, equals(2));
          expect(result.stderr, contains('tool/check.sh --quick failed'));
          expect(result.stderr, contains('Changed lib/a.dart'));
        });

        test('AC-H3 lets the agent stop on the second pass', () async {
          fakeRepository(exitCode: 1);

          final result = await _run('stop_check', stop(continuing: true));

          expect(result.exitCode, equals(0));
          expect(result.stderr, isEmpty);
          expect(ran().existsSync(), isFalse);
        });

        test('AC-H3 lets the agent stop outside a repository', () async {
          final result = await _run('stop_check', stop(continuing: false));

          expect(result.exitCode, isNot(equals(2)));
        });
      });
    },
  );
}
