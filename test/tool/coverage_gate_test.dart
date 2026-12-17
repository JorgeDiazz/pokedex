import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/coverage_gate.dart';

/// An lcov record of [file] with [hit] of its [found] lines executed.
String _record(String file, {required int hit, required int found}) => [
  'SF:$file',
  for (var line = 1; line <= found; line++) 'DA:$line,${line <= hit ? 1 : 0}',
  'LF:$found',
  'LH:$hit',
  'end_of_record',
].join('\n');

void main() {
  group('checkCoverage', () {
    List<String> check(List<String> records, {int minimum = 90}) =>
        checkCoverage(
          lcov: records.join('\n'),
          packageDir: '/repo/packages/app_ui',
          minimum: minimum,
        ).failures;

    test('AC-E11 passes a package that reaches its minimum', () {
      final failures = check([_record('lib/a.dart', hit: 9, found: 10)]);

      expect(failures, isEmpty);
    });

    test('AC-E11 fails a package under its minimum', () {
      final failures = check([
        _record('lib/a.dart', hit: 99, found: 100),
      ], minimum: 100);

      expect(failures, hasLength(1));
      expect(failures.single, contains('the package is at 99.0 %'));
    });

    test('G-T6 fails a file under 80 % in a package over its minimum', () {
      final failures = check([
        _record('lib/a.dart', hit: 100, found: 100),
        _record('lib/b.dart', hit: 7, found: 10),
      ]);

      expect(failures, hasLength(1));
      expect(failures.single, contains('lib/b.dart is at 70.0 %'));
    });

    test('G-T6 passes a file that is exactly at 80 %', () {
      final failures = check([
        _record('lib/a.dart', hit: 100, found: 100),
        _record('lib/b.dart', hit: 8, found: 10),
      ]);

      expect(failures, isEmpty);
    });

    for (final excluded in [
      'lib/src/pokemon_dto.g.dart',
      'lib/src/database.steps.dart',
      'lib/l10n/gen/app_localizations.dart',
      'lib/pokedex/view/pokedex_preview.dart',
      'lib/src/tables.dart',
    ]) {
      test('AC-E11 does not count $excluded', () {
        final failures = check([
          _record('lib/a.dart', hit: 10, found: 10),
          _record(excluded, hit: 0, found: 100),
        ], minimum: 100);

        expect(failures, isEmpty);
      });
    }

    test('AC-E11 does not count the files of other packages', () {
      final verdict = checkCoverage(
        lcov: [
          _record('lib/a.dart', hit: 10, found: 10),
          _record('packages/app_ui/lib/b.dart', hit: 0, found: 100),
        ].join('\n'),
        packageDir: '/repo',
        minimum: 100,
      );

      expect(verdict.failures, isEmpty);
      expect(verdict.coverage, equals('100.0 % of 10 lines, minimum 100 %'));
    });

    test('AC-E11 reads the absolute paths that dart test writes', () {
      final failures = check([
        _record('/repo/packages/app_ui/lib/a.dart', hit: 0, found: 10),
      ]);

      expect(failures, hasLength(2));
      expect(failures.first, startsWith('lib/a.dart is at 0.0 %'));
    });

    test('AC-E11 adds up the records that repeat a file', () {
      final failures = check([
        _record('lib/a.dart', hit: 0, found: 10),
        _record('lib/a.dart', hit: 10, found: 10),
      ], minimum: 100);

      expect(failures, isEmpty);
    });

    test('AC-E11 passes a package without executable lines', () {
      final failures = check([], minimum: 100);

      expect(failures, isEmpty);
    });
  });

  group('checkWorkspace', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('coverage_gate_test');
      addTearDown(() => root.deleteSync(recursive: true));
    });

    void writeReport(String package, String lcov) {
      File('${root.path}/$package/coverage/lcov.info')
        ..createSync(recursive: true)
        ..writeAsStringSync(lcov);
    }

    Map<String, List<String>> failures() => {
      for (final MapEntry(:key, :value) in checkWorkspace(root).entries)
        if (value.failures.isNotEmpty) key: value.failures,
    };

    test('AC-E11 passes when every package reaches its minimum', () {
      for (final package in packageMinimums.keys) {
        writeReport(package, _record('lib/a.dart', hit: 10, found: 10));
      }

      expect(checkWorkspace(root), hasLength(packageMinimums.length));
      expect(failures(), isEmpty);
    });

    test('AC-E11 holds each package to its own minimum', () {
      for (final package in packageMinimums.keys) {
        writeReport(package, _record('lib/a.dart', hit: 95, found: 100));
      }
      const under = 'the package is at 95.0 %, under its minimum of 100 %';

      expect(
        failures(),
        equals({
          'packages/pokedex_data': [under],
          'packages/pokedex_domain': [under],
        }),
      );
    });

    test('AC-E11 reads the absolute paths of the app and of a package', () {
      for (final package in packageMinimums.keys) {
        final dir = package == '.' ? root.path : '${root.path}/$package';
        writeReport(package, _record('$dir/lib/a.dart', hit: 0, found: 10));
      }

      expect(failures(), hasLength(packageMinimums.length));
    });

    test('AC-E11 fails a package whose tests left no report', () {
      for (final package in packageMinimums.keys.skip(1)) {
        writeReport(package, _record('lib/a.dart', hit: 10, found: 10));
      }

      expect(failures().keys, equals(['app']));
      expect(failures()['app']?.single, contains('no coverage/lcov.info'));
    });
  });
}
