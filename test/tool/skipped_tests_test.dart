import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/skipped_tests.dart';

/// The events that the json reporter writes for one test in [path].
List<Map<String, Object?>> _run(
  String path,
  String name, {
  int id = 2,
  bool skipped = false,
  bool hidden = false,
}) => [
  {
    'type': 'suite',
    'suite': {'id': 0, 'platform': 'vm', 'path': path},
  },
  {
    'type': 'testStart',
    'test': {'id': id, 'name': name, 'suiteID': 0},
  },
  {
    'type': 'testDone',
    'testID': id,
    'result': 'success',
    'skipped': skipped,
    'hidden': hidden,
  },
];

String _report(List<Map<String, Object?>> events) =>
    events.map(jsonEncode).join('\n');

void main() {
  group('skippedTests', () {
    test('G-T9 names the file and the test of a test that was skipped', () {
      final report = _report(
        _run(
          'test/platform/platform_web_test.dart',
          'creates a client',
          skipped: true,
        ),
      );

      expect(
        skippedTests([report]),
        equals(['test/platform/platform_web_test.dart: creates a client']),
      );
    });

    test('G-T9 finds the skipped tests of every report', () {
      final reports = [
        _report(_run('test/a_test.dart', 'one', skipped: true)),
        _report(_run('test/b_test.dart', 'two')),
        _report(_run('test/c_test.dart', 'three', skipped: true)),
      ];

      expect(
        skippedTests(reports),
        equals(['test/a_test.dart: one', 'test/c_test.dart: three']),
      );
    });

    test('G-T9 passes the tests that ran, and the hidden ones that load a '
        'file', () {
      final report = _report([
        ..._run('test/a_test.dart', 'loading test/a_test.dart', hidden: true),
        ..._run('test/a_test.dart', 'runs', id: 3),
      ]);

      expect(skippedTests([report]), isEmpty);
    });

    test('G-T9 reads the lines that are not events, as a report can end '
        'with one', () {
      final report =
          '${_report(_run('test/a_test.dart', 'one', skipped: true))}'
          '\n\n';

      expect(skippedTests([report]), equals(['test/a_test.dart: one']));
    });
  });
}
