import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Runs the hook script [name] the way Claude Code does: with the event as
/// JSON on its standard input.
///
/// With [path], the script only finds the programs of that directory, and
/// it starts in [workingDirectory].
Future<({int exitCode, String stderr})> _run(
  String name,
  Map<String, Object?> event, {
  String? path,
  String? workingDirectory,
}) async {
  final process = await Process.start(
    File('.claude/hooks/$name.sh').absolute.path,
    [],
    environment: {'PATH': ?path},
    workingDirectory: workingDirectory,
  );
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
    final hooks = settings['hooks'] as Map<String, dynamic>;

    for (final (event, matcher, script) in [
      ('PreToolUse', 'Edit|Write', 'guard_edit.sh'),
      ('PostToolUse', 'Edit|Write', 'format_dart.sh'),
      ('Stop', null, 'stop_check.sh'),
    ]) {
      test('AC-H3 $event runs only $script, on ${matcher ?? 'every stop'}', () {
        final [group] = (hooks[event] as List).cast<Map<String, dynamic>>();
        final [hook] = (group['hooks'] as List).cast<Map<String, dynamic>>();

        expect(group['matcher'], equals(matcher));
        expect(hook['type'], equals('command'));
        expect(
          hook['command'],
          equals('\${CLAUDE_PROJECT_DIR}/.claude/hooks/$script'),
        );
        expect(File('.claude/hooks/$script').existsSync(), isTrue);
        expect(
          File('.claude/hooks/$script').statSync().modeString(),
          contains('x'),
        );
      });
    }

    test('AC-H3 has no hook on any other event', () {
      expect(
        hooks.keys,
        unorderedEquals(['PreToolUse', 'PostToolUse', 'Stop']),
      );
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

  group('.claude/hooks', () {
    late Directory temp;

    test('AC-H3 jq is installed: the hooks read their input with it', () {
      expect(
        Process.runSync('which', ['jq']).exitCode,
        equals(0),
        reason: 'install jq to run the tests of the hooks',
      );
    });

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
        expect(result.stderr, contains('routes.g.dart is not edited by hand'));
        expect(result.stderr, contains('dart run build_runner build'));
      });

      test('AC-H3 blocks writing over a golden image', () async {
        final result = await _run(
          'guard_edit',
          _edit('/repo/test/goldens/ci/app_theme.png', tool: 'Write'),
        );

        expect(result.exitCode, equals(2));
        expect(result.stderr, contains('tool/check.sh --update-goldens'));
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

      test('AC-H3 does not interrupt on a file that does not parse', () async {
        final file = write('a.dart', 'void main( {');

        final result = await _run('format_dart', edited(file));

        expect(result.exitCode, equals(0));
        expect(result.stderr, isEmpty);
        expect(file.readAsStringSync(), equals('void main( {'));
      });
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
              'echo "==> Format"\n'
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

      test('AC-H3 runs the quick verification where the agent works', () async {
        fakeRepository(exitCode: 0);

        final result = await _run('stop_check', stop(continuing: false));

        expect(result.exitCode, equals(0));
        expect(ran().readAsStringSync().trim(), equals('--quick'));
      });

      test('AC-H3 hands a failing verification back to the agent', () async {
        fakeRepository(exitCode: 1);

        final result = await _run('stop_check', stop(continuing: false));

        expect(result.exitCode, equals(2));
        expect(
          result.stderr,
          contains('tool/check.sh --quick failed at "Format"'),
        );
        expect(result.stderr, contains('Changed lib/a.dart'));
      });

      test('AC-H3 says that a red test commit is the accepted case', () async {
        fakeRepository(exitCode: 1);

        final result = await _run('stop_check', stop(continuing: false));

        expect(result.stderr, isNot(contains('Fix it before you stop')));
        expect(
          result.stderr,
          contains(
            'a "test:" commit that is red on purpose and waits for the '
            'commit that makes it pass',
          ),
        );
      });

      test('AC-H3 lets the agent stop when jq is not installed', () async {
        fakeRepository(exitCode: 1);
        final bin = Directory('${temp.path}/bin')..createSync();
        for (final tool in ['bash', 'cat', 'dirname', 'git', 'grep', 'tail']) {
          final found = Process.runSync('which', [tool]).stdout as String;
          Link('${bin.path}/$tool').createSync(found.trim());
        }

        final result = await _run(
          'stop_check',
          stop(continuing: true),
          path: bin.path,
          workingDirectory: temp.path,
        );

        expect(result.exitCode, equals(0));
        expect(ran().existsSync(), isFalse);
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
  });
}
