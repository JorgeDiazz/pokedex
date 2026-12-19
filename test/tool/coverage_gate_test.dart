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
    List<String> check(
      List<String> records, {
      int minimum = 90,
      List<String> sourceFiles = const [],
    }) => checkCoverage(
      lcov: records.join('\n'),
      packageDir: '/repo/packages/app_ui',
      minimum: minimum,
      sourceFiles: sourceFiles,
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

    test('AC-E11 counts the previews of the Widget Previewer, which the '
        'tests draw', () {
      final failures = check([
        _record('lib/a.dart', hit: 10, found: 10),
        _record('lib/src/previews/list_preview.dart', hit: 0, found: 100),
      ]);

      expect(failures, hasLength(2));
      expect(
        failures.first,
        startsWith('lib/src/previews/list_preview.dart is at 0.0 %'),
      );
    });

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

    test('G-T6 fails a file under lib/ that no test loads', () {
      final failures = check(
        [_record('lib/a.dart', hit: 10, found: 10)],
        sourceFiles: ['lib/a.dart', 'lib/src/b.dart'],
      );

      expect(
        failures,
        equals([
          'lib/src/b.dart is not in the coverage report: no test loads it',
        ]),
      );
    });

    test('G-T6 does not ask for an excluded file in the report', () {
      final failures = check(
        [_record('lib/a.dart', hit: 10, found: 10)],
        sourceFiles: [
          'lib/a.dart',
          'lib/app/routes.g.dart',
          'lib/l10n/gen/app_localizations.dart',
        ],
      );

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

    void write(String path, String content) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
    }

    /// Declares [packages] in the workspace, each with one tested file.
    void writeWorkspace(List<String> packages, {int hit = 10}) {
      write(
        'pubspec.yaml',
        'name: app\nworkspace:\n${packages.map((it) => '  - $it\n').join()}',
      );
      for (final package in ['.', ...packages]) {
        write('$package/lib/a.dart', '');
        write(
          '$package/coverage/lcov.info',
          _record('lib/a.dart', hit: hit, found: 10),
        );
      }
    }

    Map<String, List<String>> failures({
      Set<String> declarationOnly = const {},
    }) => {
      for (final MapEntry(:key, :value) in checkWorkspace(
        root,
        declarationOnly: declarationOnly,
      ).entries)
        if (value.failures.isNotEmpty) key: value.failures,
    };

    test('AC-E11 discovers the packages from the workspace declaration', () {
      writeWorkspace(['packages/one', 'modules/two']);

      expect(
        checkWorkspace(root).keys,
        equals(['app', 'packages/one', 'modules/two']),
      );
      expect(failures(), isEmpty);
    });

    test(
      'AC-E11 holds the domain and the data to 100 % and the rest to 90 %',
      () {
        writeWorkspace([
          'packages/pokedex_data',
          'packages/pokedex_domain',
          'packages/new_package',
        ], hit: 9);
        const under = 'the package is at 90.0 %, under its minimum of 100 %';

        expect(
          failures(),
          equals({
            'packages/pokedex_data': [under],
            'packages/pokedex_domain': [under],
          }),
        );
      },
    );

    test('AC-E11 holds a package that nobody listed to 90 %', () {
      writeWorkspace(['packages/new_package'], hit: 8);

      expect(
        failures()['packages/new_package'],
        equals(['the package is at 80.0 %, under its minimum of 90 %']),
      );
    });

    test('AC-E11 reads the absolute paths of the app and of a package', () {
      writeWorkspace(['packages/one']);
      write(
        'coverage/lcov.info',
        _record('${root.path}/lib/a.dart', hit: 0, found: 10),
      );
      write(
        'packages/one/coverage/lcov.info',
        _record('${root.path}/packages/one/lib/a.dart', hit: 0, found: 10),
      );

      expect(failures().keys, equals(['app', 'packages/one']));
    });

    test('G-T6 fails a file of a package that is not in its report', () {
      writeWorkspace(['packages/one']);
      write('packages/one/lib/src/never_loaded.dart', '');
      write('lib/app/never_loaded.dart', '');
      const missing = 'is not in the coverage report: no test loads it';

      expect(
        failures(),
        equals({
          'app': ['lib/app/never_loaded.dart $missing'],
          'packages/one': ['lib/src/never_loaded.dart $missing'],
        }),
      );
    });

    test('G-T6 accepts a declaration-only file that is not in the report', () {
      writeWorkspace(['packages/one']);
      write('packages/one/lib/one.dart', '');

      expect(failures(declarationOnly: {'packages/one/lib/one.dart'}), isEmpty);
    });

    test('G-T6 fails a declaration-only file that does not exist', () {
      writeWorkspace(['packages/one']);

      expect(
        failures(
          declarationOnly: {'packages/one/lib/gone.dart', 'lib/gone.dart'},
        ),
        equals({
          'app': ['lib/gone.dart is declaration-only but does not exist'],
          'packages/one': [
            'lib/gone.dart is declaration-only but does not exist',
          ],
        }),
      );
    });

    test('AC-E11 fails a file only for the web that no browser test '
        'imports', () {
      writeWorkspace([]);
      write('lib/app/sown_web.dart', '');
      write(
        'test/app/sown_test.dart',
        "import 'package:app/app/sown_web.dart';",
      );

      const untested =
          'lib/app/sown_web.dart runs only on the web and no browser test '
          'imports it: test/**/*_web_test.dart';

      expect(
        failures(),
        equals({
          'app': [untested],
        }),
      );
    });

    test('AC-E11 takes a file only for the web that a browser test imports '
        'as tested, without coverage of the VM', () {
      writeWorkspace(['packages/one']);
      write('lib/app/platform_web.dart', '');
      write(
        'test/platform/platform_web_test.dart',
        "@TestOn('browser')\nlibrary;\n\n"
            "import 'package:app/app/platform_web.dart';",
      );
      write('packages/one/pubspec.yaml', 'name: one\n');
      write('packages/one/lib/src/storage_web.dart', '');
      write(
        'packages/one/test/src/storage_web_test.dart',
        "import 'package:one/src/storage_web.dart';",
      );

      expect(failures(), isEmpty);
    });

    test('AC-E11 does not take as a browser test one that names the file '
        'only in a comment', () {
      writeWorkspace([]);
      write('lib/app/platform_web.dart', '');
      write(
        'test/platform/platform_web_test.dart',
        "// import 'package:app/app/platform_web.dart';\nvoid main() {}\n",
      );

      expect(failures().keys, equals(['app']));
    });

    test('AC-E11 fails a package with code and no report', () {
      writeWorkspace(['packages/one']);
      File('${root.path}/packages/one/coverage/lcov.info').deleteSync();

      expect(failures().keys, equals(['packages/one']));
      expect(
        failures()['packages/one']?.single,
        contains('no coverage/lcov.info'),
      );
    });

    test('AC-E11 passes a package with only declarations and no report', () {
      writeWorkspace(['packages/one']);
      File('${root.path}/packages/one/coverage/lcov.info').deleteSync();

      expect(failures(declarationOnly: {'packages/one/lib/a.dart'}), isEmpty);
    });
  });
}
