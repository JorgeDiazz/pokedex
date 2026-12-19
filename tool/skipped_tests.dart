// No test is skipped (G-T9).
//
// A skipped test passes: the run ends green and what it covered is not
// tested, on the VM or on Chrome alike. Every run of the tests in
// `tool/check.sh` writes a report with the json reporter, and this reads
// them all and fails on a test that was skipped:
//
//     dart run tool/skipped_tests.dart build/test_reports/*.json
//
// A file whose @TestOn leaves out the platform of a run is not skipped: it
// is not loaded, and the report has nothing of it. Neither is a golden test
// left out by its tag.

import 'dart:convert';
import 'dart:io';

/// One line, `file: test`, for each test that [reports] say was skipped.
///
/// Each report is the output of the json reporter of `flutter test` or
/// `dart test`: one event per line.
List<String> skippedTests(Iterable<String> reports) {
  final skipped = <String>[];
  for (final report in reports) {
    final suites = <Object?, String>{};
    final tests = <Object?, (String, Object?)>{};
    for (final line in const LineSplitter().convert(report)) {
      final Object? event;
      try {
        event = jsonDecode(line);
      } on FormatException {
        continue;
      }
      if (event is! Map<String, Object?>) continue;
      switch (event) {
        case {'type': 'suite', 'suite': {'id': final id, 'path': final path}}:
          suites[id] = '$path';
        case {
          'type': 'testStart',
          'test': {'id': final id, 'name': final name, 'suiteID': final suite},
        }:
          tests[id] = ('$name', suite);
        case {
              'type': 'testDone',
              'testID': final id,
              'skipped': true,
              'hidden': false,
            }
            when tests[id] != null:
          final (name, suite) = tests[id]!;
          skipped.add('${suites[suite]}: $name');
      }
    }
  }
  return skipped;
}

void main(List<String> paths) {
  final root = '${Directory.current.path}/';
  final skipped = skippedTests([
    for (final path in paths)
      if (File(path).existsSync()) File(path).readAsStringSync(),
  ]).map((line) => line.replaceFirst(root, '')).toList();
  for (final line in skipped) {
    stdout.writeln('SKIPPED $line');
  }
  if (skipped.isNotEmpty) {
    stdout.writeln('A skipped test passes without testing anything (G-T9).');
    exitCode = 1;
  }
}
