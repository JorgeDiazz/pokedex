import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Stands in for `flutter`, `dart`, `git` and `node`: writes down where and
/// how it was called, and answers what `tool/check.sh` reads from them. A
/// check of the syntax of a script ends with the code in `node_exit`. A golden
/// run ends with the code in the file `golden_exit` of its package, if any,
/// and the traceability with the code in `traceability_exit`. Generating the
/// test databases of drift writes the file `regenerated` of the package, if
/// any, over the one that is versioned, and exporting its schema ends with
/// the code in `schema_exit`. The search for skipped tests ends with the
/// code in `skipped_exit`. `chromedriver` says that it started, and
/// `flutter drive` ends with the code in `drive_exit`.
const _program = r'''
#!/bin/sh
name=$(basename "$0")
case "$name $*" in
  'flutter --version') echo 'Flutter 1.2.3 • channel stable'; exit 0 ;;
  'git branch --show-current') echo ci/linux_check; exit 0 ;;
  'git symbolic-ref'*) echo origin/main; exit 0 ;;
esac
echo "${PWD#"$SANDBOX"}/ $name $*" >>"$SANDBOX/calls"
case "$name $*" in
  'flutter test'*' --tags golden'*)
    if [ -f golden_exit ]; then exit "$(cat golden_exit)"; fi ;;
  'dart run tool/traceability.dart'*)
    if [ -f traceability_exit ]; then exit "$(cat traceability_exit)"; fi ;;
  'dart run tool/skipped_tests.dart'*)
    if [ -f skipped_exit ]; then exit "$(cat skipped_exit)"; fi ;;
  'dart run drift_dev make-migrations')
    if [ -f schema_exit ]; then exit "$(cat schema_exit)"; fi ;;
  'node --check'*)
    if [ -f node_exit ]; then exit "$(cat node_exit)"; fi ;;
  'chromedriver'*)
    echo 'ChromeDriver was started successfully on port 4444.' ;;
  'flutter drive'*)
    if [ -f drive_exit ]; then exit "$(cat drive_exit)"; fi ;;
  'dart run drift_dev schema generate'*)
    if [ -f regenerated ]; then
      cp regenerated test/drift/pokedex/generated/schema_v1.dart
    fi ;;
esac
exit 0
''';

void main() {
  // The script runs for real, in a copy of the layout of the repository
  // where the tools it calls only write down that they were called.
  group('tool/check.sh', () {
    late Directory sandbox;

    void write(String path, String content) => File('${sandbox.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

    setUp(() {
      sandbox = Directory.systemTemp.createTempSync('check_test');
      write('tool/check.sh', File('tool/check.sh').readAsStringSync());
      write('.fvmrc', '{"flutter": "1.2.3"}');
      write('pubspec.yaml', 'dependencies:\n  flutter:\n    sdk: flutter\n');
      write('lib/app/routes.g.dart', '');
      write('test/main_test.dart', '');
      write('docs/traceability.md', '');
      write('packages/app_ui/pubspec.yaml', 'flutter:\n  sdk: flutter\n');
      write('packages/app_ui/test/app_theme_test.dart', '');
      write('packages/pokedex_domain/pubspec.yaml', 'name: pokedex_domain\n');
      write('packages/pokedex_domain/test/pokemon_test.dart', '');
      write('bin/uname', '#!/bin/sh\necho "\$SYSTEM"\n');
      for (final program in ['flutter', 'dart', 'git', 'node']) {
        write('bin/$program', _program.trimLeft());
      }
      Process.runSync('chmod', [
        '+x',
        for (final file in ['tool/check.sh', 'bin/uname', 'bin/flutter'])
          '${sandbox.path}/$file',
        for (final file in ['bin/dart', 'bin/git', 'bin/node'])
          '${sandbox.path}/$file',
      ]);
    });

    tearDown(() => sandbox.deleteSync(recursive: true));

    /// Runs the script with [option] and its [arguments] on a machine whose
    /// system is [on] and whose programs are in [system].
    ProcessResult check({
      String? option,
      List<String> arguments = const [],
      String on = 'Darwin',
      String? chrome,
      String system = '/usr/bin:/bin',
    }) => Process.runSync(
      '${sandbox.path}/tool/check.sh',
      [?option, ...arguments],
      environment: {
        'PATH': '${sandbox.path}/bin:$system',
        'SANDBOX': sandbox.path,
        'SYSTEM': on,
        'CHROME_EXECUTABLE': ?chrome,
      },
      includeParentEnvironment: false,
    );

    /// What the script called, as `directory/ program arguments`.
    List<String> calls() {
      final file = File('${sandbox.path}/calls');
      return file.existsSync() ? file.readAsLinesSync() : [];
    }

    /// The calls that run tests, golden or not.
    Iterable<String> testRuns() => calls().where(
      (call) => call.contains(' flutter test ') || call.contains(' dart test '),
    );

    Iterable<String> goldenRuns() =>
        calls().where((call) => call.contains(' --tags golden'));

    void expectPassed(ProcessResult result) =>
        expect(result.exitCode, equals(0), reason: '${result.stderr}');

    group('without an option', () {
      test('G-T3 leaves the golden tests out on Linux', () {
        final result = check(on: 'Linux');

        expectPassed(result);
        expect(testRuns(), hasLength(3));
        expect(testRuns(), everyElement(contains(' --exclude-tags golden')));
        expect(goldenRuns(), isEmpty);
      });

      test('G-T3 runs the golden tests of the Flutter packages on macOS', () {
        final result = check();

        expectPassed(result);
        expect(
          goldenRuns().map((call) => call.split(' ').first),
          equals(['/', '/packages/app_ui/']),
        );
      });

      test('G-T3 measures the coverage without the golden tests, also on '
          'macOS', () {
        final result = check();

        expectPassed(result);
        final measured = calls().where((call) => call.contains('--coverage'));
        expect(measured, hasLength(3));
        expect(measured, everyElement(contains(' --exclude-tags golden')));
        expect(goldenRuns(), everyElement(isNot(contains('--coverage'))));
      });

      test('G-P1 runs every other check on Linux too', () {
        final result = check(on: 'Linux');

        expectPassed(result);
        for (final step in [
          'dart format',
          'flutter analyze',
          'bloc lint',
          'build_runner build',
          'tool/coverage_gate.dart',
          'tool/traceability.dart',
          'tool/commit_messages.dart',
          'tool/branch_name.dart',
        ]) {
          expect(calls(), contains(contains(step)));
        }
      });
    });

    group('the code only for the web', () {
      /// A Chrome that the check can find: it never starts.
      String chrome() {
        write('bin/chrome', '#!/bin/sh\n');
        Process.runSync('chmod', ['+x', '${sandbox.path}/bin/chrome']);
        return '${sandbox.path}/bin/chrome';
      }

      void writeWebCode() =>
          write('lib/app/platform_web.dart', 'void main() {}\n');

      // Found by its name, whatever its @TestOn says.
      void writeWebTest() => write(
        'test/app/platform_web_test.dart',
        "@TestOn('chrome')\nlibrary;\n",
      );

      test('G-P1 is tested on Chrome by every test named after it', () {
        writeWebCode();
        writeWebTest();
        final run =
            '/ flutter test --platform chrome '
            '--test-randomize-ordering-seed random '
            '--reporter failures-only --exclude-tags golden '
            '--file-reporter json:${sandbox.path}/build/test_reports/chrome.json '
            'test/app/platform_web_test.dart';

        final result = check(on: 'Linux', chrome: chrome());

        expectPassed(result);
        expect(
          calls().where((call) => call.contains(' --platform chrome ')),
          equals([run]),
        );
      });

      test('G-P1 fails the check when no test of it runs on Chrome', () {
        writeWebCode();
        write('test/app/platform_test.dart', "@TestOn('browser')\nlibrary;\n");

        final result = check(on: 'Linux', chrome: chrome());

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('no test of the code only for the web'));
        expect(calls(), everyElement(isNot(contains('--platform chrome'))));
      });

      test('G-P1 fails the check when Chrome is missing', () {
        writeWebCode();
        writeWebTest();

        final result = check(
          on: 'Linux',
          chrome: '${sandbox.path}/bin/no_chrome',
        );

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('need Chrome'));
        expect(calls(), everyElement(isNot(contains('--platform chrome'))));
      });

      test('G-P1 says so when there is none to test on Chrome', () {
        final result = check(on: 'Linux');

        expectPassed(result);
        expect(result.stdout, contains('No code only for the web'));
        expect(calls(), everyElement(isNot(contains('--platform chrome'))));
      });
    });

    group('the skipped tests', () {
      test('G-T9 are looked for in a report of every run of the tests', () {
        final result = check(on: 'Linux');

        expectPassed(result);
        expect(testRuns(), isNotEmpty);
        expect(
          testRuns(),
          everyElement(contains(' --file-reporter json:${sandbox.path}/build')),
        );
        expect(
          calls(),
          contains(
            startsWith(
              '/ dart run tool/skipped_tests.dart '
              '${sandbox.path}/build/test_reports/',
            ),
          ),
        );
      });

      test('G-T9 fail the check', () {
        write('skipped_exit', '1');

        final result = check(on: 'Linux');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('skipped tests'));
      });
    });

    group('the JavaScript of the web', () {
      // No compiler reads it: Flutter copies the bootstrap into the build
      // without parsing it, and the worker is written from a template.
      test('G-P12 is parsed by Node, the bootstrap with its placeholders', () {
        final result = check(on: 'Linux');

        expectPassed(result);
        expect(
          calls(),
          containsAll([
            '/ node --check web/flutter_bootstrap.js',
            '/ node --check tool/service_worker.js',
          ]),
        );
      });

      test('G-P12 fails the check when it does not parse', () {
        write('node_exit', '1');

        final result = check(on: 'Linux');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('does not parse'));
      });
    });

    group('--no-goldens', () {
      test('G-T3 leaves the golden tests out on macOS, as Linux does', () {
        final result = check(option: '--no-goldens');

        expectPassed(result);
        expect(testRuns(), hasLength(3));
        expect(testRuns(), everyElement(contains(' --exclude-tags golden')));
        expect(calls(), contains(contains('tool/coverage_gate.dart')));
      });
    });

    group('--goldens', () {
      test('G-T3 runs only the golden tests of the Flutter packages', () {
        final result = check(option: '--goldens');

        expectPassed(result);
        expect(calls(), hasLength(3));
        expect(calls().first, equals('/ flutter pub get --enforce-lockfile'));
        expect(
          goldenRuns().map((call) => call.split(' ').first),
          equals(['/', '/packages/app_ui/']),
        );
      });

      test('G-T3 passes when one of the packages has no golden test', () {
        write('golden_exit', '79');

        expectPassed(check(option: '--goldens'));
      });

      test('G-T3 fails when a golden test fails', () {
        write('packages/app_ui/golden_exit', '1');

        final result = check(option: '--goldens');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('golden tests of packages/app_ui'));
      });

      test('G-T3 compares the images of the next package when one fails', () {
        write('golden_exit', '1');

        final result = check(option: '--goldens');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('golden tests of .'));
        expect(goldenRuns(), hasLength(2));
      });

      test('G-T3 fails when no package has a golden test', () {
        write('golden_exit', '79');
        write('packages/app_ui/golden_exit', '79');

        final result = check(option: '--goldens');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('no golden test ran'));
      });

      test('G-T3 refuses to compare the images outside macOS', () {
        final result = check(option: '--goldens', on: 'Linux');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('only on macOS'));
        expect(testRuns(), isEmpty);
      });
    });

    group('--update-goldens', () {
      test('G-T3 writes the images of every Flutter package again, and '
          'runs nothing else', () {
        final result = check(option: '--update-goldens');

        expectPassed(result);
        expect(calls(), hasLength(3));
        expect(calls().first, equals('/ flutter pub get --enforce-lockfile'));
        expect(
          goldenRuns().map((call) => call.split(' ').first),
          equals(['/', '/packages/app_ui/']),
        );
        expect(goldenRuns(), everyElement(contains(' --update-goldens')));
      });

      test('G-T3 writes the images of the next package when one fails', () {
        write('golden_exit', '1');

        final result = check(option: '--update-goldens');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('golden tests of .'));
        expect(goldenRuns(), hasLength(2));
      });

      test('G-T3 refuses to write the images outside macOS', () {
        final result = check(option: '--update-goldens', on: 'Linux');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('only on macOS'));
        expect(testRuns(), isEmpty);
      });
    });

    group('the traceability step', () {
      const step = '/ dart run tool/traceability.dart --check';

      test('G-P1 compares the matrix, without writing it, on Linux', () {
        expectPassed(check(on: 'Linux'));

        expect(calls(), contains(step));
      });

      test('G-P1 compares the matrix on macOS with the golden tests', () {
        expectPassed(check());

        expect(calls(), contains(step));
      });

      test('G-P1 compares the matrix with --no-goldens', () {
        expectPassed(check(option: '--no-goldens'));

        expect(calls(), contains(step));
      });

      test('G-T3 does not run with --goldens', () {
        expectPassed(check(option: '--goldens'));

        expect(calls(), isNot(contains(contains('traceability'))));
      });

      test('G-P1 lets the steps after it run when it fails, and fails the '
          'check at the end', () {
        write('traceability_exit', '1');

        final result = check(on: 'Linux');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('FAILED: traceability'));
        expect(
          calls(),
          containsAllInOrder([
            step,
            contains('tool/agent_instructions.dart'),
            contains('tool/commit_messages.dart'),
            contains('tool/branch_name.dart'),
          ]),
        );
      });
    });

    group('the test databases of drift', () {
      const generation =
          '/packages/pokedex_data/ dart run drift_dev schema generate '
          '--data-classes --companions drift_schemas/pokedex '
          'test/drift/pokedex/generated';

      setUp(() {
        const package = 'packages/pokedex_data';
        write('$package/pubspec.yaml', 'name: pokedex_data\n');
        write('$package/drift_schemas/pokedex/drift_schema_v1.json', '{}');
        write('$package/test/drift/pokedex/generated/schema_v1.dart', 'old');
      });

      test('G-D4 are written again from the exported schemas, after the '
          'rest of the generated code', () {
        expectPassed(check(on: 'Linux'));

        expect(
          calls(),
          containsAllInOrder([contains('build_runner build'), generation]),
        );
      });

      test('G-D4 fail the check when they are not the ones that the '
          'exported schemas give', () {
        write('packages/pokedex_data/regenerated', 'new');

        final result = check(on: 'Linux');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('generated code was out of date'));
        expect(testRuns(), isEmpty);
      });

      test('G-D4 are written only after the exported schema was compared '
          'with the tables', () {
        expectPassed(check(on: 'Linux'));

        expect(
          calls(),
          containsAllInOrder([
            '/packages/pokedex_data/ dart run drift_dev make-migrations',
            generation,
          ]),
        );
      });

      test('G-D4 fail the check when the exported schema is not the one '
          'that the tables give', () {
        write('packages/pokedex_data/schema_exit', '255');

        final result = check(on: 'Linux');

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('exported schema'));
        expect(calls(), isNot(contains(generation)));
        expect(testRuns(), isEmpty);
      });

      test('G-D4 are not written with --quick', () {
        expectPassed(check(option: '--quick'));

        expect(calls(), isNot(contains(contains('drift_dev'))));
      });
    });

    group('--e2e', () {
      /// A Chrome that the check can find: it never starts.
      String chrome() {
        write('bin/chrome', '#!/bin/sh\n');
        Process.runSync('chmod', ['+x', '${sandbox.path}/bin/chrome']);
        return '${sandbox.path}/bin/chrome';
      }

      /// The chromedriver that comes with Chrome for Testing.
      void writeChromedriver() {
        write('bin/chromedriver', _program.trimLeft());
        Process.runSync('chmod', ['+x', '${sandbox.path}/bin/chromedriver']);
      }

      test('AC-E10 runs only the end-to-end flow, on Chrome through '
          'chromedriver', () {
        writeChromedriver();
        const drive =
            '/ flutter drive --driver test_driver/integration_test.dart '
            '--target integration_test/app_test.dart -d web-server '
            '--browser-name chrome';

        final result = check(option: '--e2e', on: 'Linux', chrome: chrome());

        expectPassed(result);
        expect(
          calls(),
          equals([
            '/ flutter pub get --enforce-lockfile',
            '/ chromedriver --port=4444',
            drive,
          ]),
        );
      });

      test('AC-E10 fails when the flow fails', () {
        writeChromedriver();
        write('drive_exit', '1');

        final result = check(option: '--e2e', on: 'Linux', chrome: chrome());

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('end-to-end flow'));
      });

      test('AC-E10 runs the flow on the device that it is given, without '
          'chromedriver', () {
        const drive =
            '/ flutter drive --driver test_driver/integration_test.dart '
            '--target integration_test/app_test.dart -d emulator-5554 '
            '--profile';

        final result = check(
          option: '--e2e',
          arguments: ['emulator-5554', '--profile'],
          on: 'Linux',
        );

        expectPassed(result);
        expect(
          calls(),
          equals(['/ flutter pub get --enforce-lockfile', drive]),
        );
      });

      test('AC-E10 fails when the flow fails on a device', () {
        write('drive_exit', '1');

        final result = check(option: '--e2e', arguments: ['emulator-5554']);

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('end-to-end flow on emulator-5554'));
      });

      test('AC-E10 refuses an option of the flow on a device that it does '
          'not know', () {
        final result = check(
          option: '--e2e',
          arguments: ['emulator-5554', '--release'],
        );

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('--release'));
        expect(calls(), isEmpty);
      });

      /// The programs of the system without its chromedriver, which the
      /// runners of CI have in `/usr/bin`.
      String systemWithoutChromedriver() {
        final system = Directory('${sandbox.path}/system')..createSync();
        for (final directory in ['/usr/bin', '/bin']) {
          for (final program in Directory(directory).listSync()) {
            final name = program.path.split('/').last;
            final link = Link('${system.path}/$name');
            if (name != 'chromedriver' && !link.existsSync()) {
              link.createSync(program.path);
            }
          }
        }
        return system.path;
      }

      test('AC-E10 says what is missing without chromedriver', () {
        final result = check(
          option: '--e2e',
          on: 'Linux',
          chrome: chrome(),
          system: systemWithoutChromedriver(),
        );

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('chromedriver'));
        expect(calls(), isEmpty);
      });

      test('AC-E10 says what is missing without Chrome', () {
        writeChromedriver();

        final result = check(
          option: '--e2e',
          on: 'Linux',
          chrome: '${sandbox.path}/bin/no_chrome',
        );

        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('Chrome'));
        expect(calls(), isEmpty);
      });
    });

    test('G-P1 runs only the format and the analysis with --quick', () {
      final result = check(option: '--quick');

      expectPassed(result);
      expect(
        calls(),
        equals([
          '/ dart format --output=none --set-exit-if-changed .',
          '/ flutter analyze',
        ]),
      );
    });

    test('G-P1 refuses an option that it does not know', () {
      final result = check(option: '--golden');

      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('--golden'));
      expect(calls(), isEmpty);
    });
  });
}
