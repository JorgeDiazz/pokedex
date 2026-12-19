// Coverage gate of the workspace (G-T6, AC-E11).
//
// Reads the `coverage/lcov.info` that the tests of each package leave behind
// and fails when a package is under its minimum, when any single file is
// under the file minimum, or when a file is not in the report at all because
// no test loads it. `tool/check.sh` runs it after the tests:
//
//     dart run tool/coverage_gate.dart

import 'dart:io';

import 'package:yaml/yaml.dart';

import 'web_imports.dart';

/// Minimum line coverage, in percent, of the packages that need more than
/// [defaultMinimum].
const packageMinimums = <String, int>{
  'packages/pokedex_data': 100,
  'packages/pokedex_domain': 100,
};

/// Minimum line coverage, in percent, of the app and of every package of the
/// workspace that [packageMinimums] does not name.
const defaultMinimum = 90;

/// Minimum line coverage, in percent, of every single file.
const fileMinimum = 80;

/// Files that do not count, matched against their path inside the package.
///
/// They are generated, or they only declare: the tools do not record
/// execution in them even when they are used.
final excludedFiles = <RegExp>[
  // Output of build_runner: JSON models, database and routes.
  RegExp(r'\.g\.dart$'),
  // Schema steps that drift generates for the migrations.
  RegExp(r'\.steps\.dart$'),
  // Output of gen-l10n.
  RegExp('^lib/l10n/gen/'),
  // Declarations of the drift tables.
  RegExp(r'(^|/)tables\.dart$'),
];

/// Files with nothing to execute, by their path from the root.
///
/// They only export or declare a contract, so a report never lists them even
/// when a test loads them. Every other file under a `lib/` has to be in the
/// report of its package.
const declarationOnlyFiles = <String>{
  'packages/app_ui/lib/app_ui.dart',
  'packages/app_ui/lib/previews.dart',
  'packages/app_ui/lib/src/previews/gallery_preview.dart',
  'packages/app_ui/lib/src/tokens/app_breakpoints.dart',
  'packages/app_ui/lib/src/tokens/app_layout.dart',
  'packages/app_ui/lib/src/tokens/app_spacing.dart',
  'packages/pokedex_data/lib/pokedex_data.dart',
  'packages/pokedex_domain/lib/pokedex_domain.dart',
  'packages/pokedex_domain/lib/previews.dart',
  'packages/pokedex_domain/lib/src/connection_monitor.dart',
  'packages/pokedex_domain/lib/src/error_reporter.dart',
  'packages/pokedex_domain/lib/src/pokemon_repository.dart',
  'packages/pokedex_domain/lib/src/pokemon_type.dart',
  'packages/pokedex_domain/lib/src/storage_status.dart',
};

/// What the gate found in one package: its line coverage and why it fails.
typedef Verdict = ({String coverage, List<String> failures});

/// Judges the package at [packageDir], whose report is [lcov].
///
/// [minimum] is the percentage that the package as a whole has to reach.
/// Only the files under the `lib/` of the package count: the report of the
/// app also lists the files of the other packages of the workspace.
///
/// [sourceFiles] are the files of the package that have to be in the report,
/// by their path inside it. One that is missing was never loaded by a test.
Verdict checkCoverage({
  required String lcov,
  required String packageDir,
  required int minimum,
  Iterable<String> sourceFiles = const [],
}) {
  final prefix = '${_posix(packageDir).replaceFirst(RegExp(r'/+$'), '')}/';
  final lines = _linesByFile(lcov, prefix);
  final failures = <String>[
    for (final file in sourceFiles)
      if (!lines.containsKey(file) && !_isExcluded(file))
        '$file is not in the coverage report: no test loads it',
  ];
  var found = 0;
  var hit = 0;
  for (final MapEntry(key: file, value: hits) in lines.entries) {
    final fileHit = hits.values.where((count) => count > 0).length;
    found += hits.length;
    hit += fileHit;
    if (_isUnder(fileMinimum, hit: fileHit, found: hits.length)) {
      failures.add(
        '$file is at ${_percent(fileHit, hits.length)}, '
        'under the file minimum of $fileMinimum %',
      );
    }
  }
  if (_isUnder(minimum, hit: hit, found: found)) {
    failures.add(
      'the package is at ${_percent(hit, found)}, '
      'under its minimum of $minimum %',
    );
  }
  return (
    coverage: '${_percent(hit, found)} of $found lines, minimum $minimum %',
    failures: failures,
  );
}

/// Hits per line of each counted file, keyed by its path in the package.
Map<String, Map<int, int>> _linesByFile(String lcov, String packagePrefix) {
  final lines = <String, Map<int, int>>{};
  Map<int, int>? current;
  for (final line in lcov.split('\n').map((line) => line.trim())) {
    if (line.startsWith('SF:')) {
      final source = _posix(line.substring(3));
      final absolute = source.startsWith('/') || source.contains(':/')
          ? source
          : '$packagePrefix$source';
      final file = absolute.startsWith('${packagePrefix}lib/')
          ? absolute.substring(packagePrefix.length)
          : null;
      current = file == null || _isExcluded(file)
          ? null
          : lines.putIfAbsent(file, () => {});
    } else if (line.startsWith('DA:') && current != null) {
      final [number, count, ...] = line.substring(3).split(',');
      current.update(
        int.parse(number),
        (hits) => hits + int.parse(count),
        ifAbsent: () => int.parse(count),
      );
    }
  }
  return lines;
}

bool _isExcluded(String file) =>
    excludedFiles.any((pattern) => pattern.hasMatch(file));

String _posix(String path) => path.replaceAll(r'\', '/');

bool _isUnder(int minimum, {required int hit, required int found}) =>
    hit * 100 < minimum * found;

String _percent(int hit, int found) =>
    '${(found == 0 ? 100 : hit * 100 / found).toStringAsFixed(1)} %';

/// Judges the app at [root] and every package that its `pubspec.yaml`
/// declares in the workspace, keyed by the name to show for each.
///
/// [declarationOnly] are the files that no report can list, by their path
/// from [root].
Map<String, Verdict> checkWorkspace(
  Directory root, {
  Set<String> declarationOnly = declarationOnlyFiles,
}) {
  final pubspec = File('${root.path}/pubspec.yaml').readAsStringSync();
  final workspace = (loadYaml(pubspec) as YamlMap)['workspace'] as YamlList?;
  return {
    for (final package in ['.', ...?workspace?.cast<String>()])
      package == '.' ? 'app' : package: _checkPackage(
        package == '.' ? root.absolute.path : '${root.absolute.path}/$package',
        packageMinimums[package] ?? defaultMinimum,
        declarationOnly: {
          for (final file in declarationOnly)
            if (package == '.' && file.startsWith('lib/'))
              file
            else if (file.startsWith('$package/'))
              file.substring(package.length + 1),
        },
      ),
  };
}

/// The Dart files under the `lib/` of [packageDir], by their path inside it.
List<String> _sourceFiles(String packageDir) {
  final lib = Directory('$packageDir/lib');
  if (!lib.existsSync()) return [];
  return [
    for (final file in lib.listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart'))
        _posix(file.path.substring(packageDir.length + 1)),
  ]..sort();
}

Verdict _checkPackage(
  String packageDir,
  int minimum, {
  required Set<String> declarationOnly,
}) {
  final sourceFiles = _sourceFiles(packageDir);
  final stale = [
    for (final file in declarationOnly)
      if (!sourceFiles.contains(file))
        '$file is declaration-only but does not exist',
  ];
  final webFiles = sourceFiles.where(_webOnly.hasMatch).toList();
  final untested = _untestedWebFiles(packageDir, webFiles);
  final required = sourceFiles
      .where(
        (file) =>
            !declarationOnly.contains(file) &&
            !_isExcluded(file) &&
            !webFiles.contains(file),
      )
      .toList();
  final report = File('$packageDir/coverage/lcov.info');
  if (!report.existsSync() && required.isNotEmpty) {
    return (
      coverage: 'no report',
      failures: [
        ...stale,
        ...untested,
        'there is no coverage/lcov.info; run the tests with coverage',
      ],
    );
  }
  final verdict = checkCoverage(
    lcov: report.existsSync() ? report.readAsStringSync() : '',
    packageDir: packageDir,
    minimum: minimum,
    sourceFiles: required,
  );
  return (
    coverage: verdict.coverage,
    failures: [...stale, ...untested, ...verdict.failures],
  );
}

/// Why a file only for the web fails the gate.
const _noBrowserTest =
    'runs only on the web and no browser test imports it: '
    'test/**/*_web_test.dart';

/// Code that compiles only for the web, by its path inside the package.
final _webOnly = RegExp(r'_web\.dart$');

/// One failure for each of [webFiles] that no browser test of the package at
/// [packageDir] imports.
///
/// That code does not compile on the VM, where the coverage is measured, and
/// Chrome measures none. So instead of coverage each file needs a test named
/// after it, `test/**/*_web_test.dart`, which `tool/check.sh` runs on Chrome,
/// and that test has to import it.
List<String> _untestedWebFiles(String packageDir, List<String> webFiles) {
  if (webFiles.isEmpty) return [];
  final pubspec = File('$packageDir/pubspec.yaml');
  final name = pubspec.existsSync()
      ? (loadYaml(pubspec.readAsStringSync()) as YamlMap)['name'] as String
      : packageDir.split('/').last;
  final tests = Directory('$packageDir/test');
  final imports = {
    if (tests.existsSync())
      for (final file in tests.listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('_web_test.dart'))
          ...importsOf(file.readAsStringSync()),
  };
  return [
    for (final file in webFiles)
      if (!imports.contains('package:$name/${file.substring(4)}'))
        '$file $_noBrowserTest',
  ];
}

void main() {
  var failed = false;
  for (final MapEntry(key: package, value: verdict) in checkWorkspace(
    Directory.current,
  ).entries) {
    stdout.writeln('$package: ${verdict.coverage}');
    for (final failure in verdict.failures) {
      failed = true;
      stdout.writeln('  FAIL $failure');
    }
  }
  if (failed) exitCode = 1;
}
