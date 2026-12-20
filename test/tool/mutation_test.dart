import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Stands in for `dart`: writes down how it was called, and ends with the
/// code in the file `<target>_exit` of the sandbox, if any, as
/// `mutation_test` ends with an error when a target is under its minimum.
const _dart = r'''
#!/bin/sh
echo "$*" >>"$SANDBOX/calls"
for last; do :; done
target=$(basename "$last" .xml)
if [ -f "$SANDBOX/${target}_exit" ]; then exit "$(cat "$SANDBOX/${target}_exit")"; fi
exit 0
''';

void main() {
  // The script runs for real, in a copy of the layout of the repository
  // where `dart` only writes down that it was called.
  group('tool/mutation.sh', () {
    late Directory sandbox;

    void write(String path, String content) => File('${sandbox.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

    setUp(() {
      sandbox = Directory.systemTemp.createTempSync('mutation_test');
      write('tool/mutation.sh', File('tool/mutation.sh').readAsStringSync());
      for (final configuration in ['domain', 'data', 'cubits', 'rules']) {
        write('tool/mutation/$configuration.xml', '<mutations/>\n');
      }
      write('bin/dart', _dart.trimLeft());
      Process.runSync('chmod', [
        '+x',
        '${sandbox.path}/tool/mutation.sh',
        '${sandbox.path}/bin/dart',
      ]);
    });

    tearDown(() => sandbox.deleteSync(recursive: true));

    ProcessResult run() => Process.runSync(
      '${sandbox.path}/tool/mutation.sh',
      [],
      environment: {
        'PATH': '${sandbox.path}/bin:/usr/bin:/bin',
        'SANDBOX': sandbox.path,
      },
      includeParentEnvironment: false,
    );

    /// How `dart` was called, one line per call.
    List<String> calls() {
      final file = File('${sandbox.path}/calls');
      return file.existsSync() ? file.readAsLinesSync() : [];
    }

    /// How `mutation_test` runs on [target], with its configuration.
    String runOf(String target) =>
        'run mutation_test --rules tool/mutation/rules.xml --builtin '
        '--exclude-strings --output build/mutation/$target '
        'tool/mutation/$target.xml';

    test('AC-E8 runs mutation testing on the domain, the data and the '
        'Cubits, each with its configuration', () {
      final result = run();

      expect(result.exitCode, equals(0), reason: '${result.stderr}');
      expect(
        calls(),
        equals([runOf('domain'), runOf('data'), runOf('cubits')]),
      );
    });

    test('AC-E8 fails when a target is under its minimum score, and runs '
        'none after it', () {
      write('data_exit', '255');

      final result = run();

      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('data is under its minimum'));
      expect(calls(), equals([runOf('domain'), runOf('data')]));
    });

    test('AC-E8 fails before it runs anything when a target has no '
        'configuration', () {
      File('${sandbox.path}/tool/mutation/cubits.xml').deleteSync();

      final result = run();

      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('tool/mutation/cubits.xml'));
      expect(calls(), isEmpty);
    });
  });
}
