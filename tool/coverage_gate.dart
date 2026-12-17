// Coverage gate of the workspace (G-T6, AC-E11).
//
// Reads the `coverage/lcov.info` that the tests of each package leave behind
// and fails when a package is under its minimum or when any single file is
// under the file minimum. `tool/check.sh` runs it after the tests:
//
//     dart run tool/coverage_gate.dart

import 'dart:io';

/// Minimum line coverage, in percent, of each package of the workspace.
const packageMinimums = <String, int>{
  '.': 90,
  'packages/app_ui': 90,
  'packages/pokedex_data': 100,
  'packages/pokedex_domain': 100,
};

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
  // Entry points of the Widget Previewer.
  RegExp(r'_preview\.dart$'),
  // Declarations of the drift tables.
  RegExp(r'(^|/)tables\.dart$'),
];

/// What the gate found in one package: its line coverage and why it fails.
typedef Verdict = ({String coverage, List<String> failures});

/// Judges the package at [packageDir], whose report is [lcov].
///
/// [minimum] is the percentage that the package as a whole has to reach.
/// Only the files under the `lib/` of the package count: the report of the
/// app also lists the files of the other packages of the workspace.
// ponytail: a file that no test loads is not in the report, so it is
// invisible here. Every package is tested through its barrel file and the
// app through `main.dart`, which load everything reachable. If that stops
// being enough, compare the report against the listing of `lib/`.
Verdict checkCoverage({
  required String lcov,
  required String packageDir,
  required int minimum,
}) {
  final prefix = '${_posix(packageDir).replaceFirst(RegExp(r'/+$'), '')}/';
  final failures = <String>[];
  var found = 0;
  var hit = 0;
  for (final MapEntry(key: file, value: hits) in _linesByFile(
    lcov,
    prefix,
  ).entries) {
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
      current = file == null || excludedFiles.any((it) => it.hasMatch(file))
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

String _posix(String path) => path.replaceAll(r'\', '/');

bool _isUnder(int minimum, {required int hit, required int found}) =>
    hit * 100 < minimum * found;

String _percent(int hit, int found) =>
    '${(found == 0 ? 100 : hit * 100 / found).toStringAsFixed(1)} %';

/// Judges every package under [root], keyed by the name to show for it.
///
/// A package without a report fails: its tests did not run with coverage.
Map<String, Verdict> checkWorkspace(Directory root) => {
  for (final MapEntry(key: package, value: minimum) in packageMinimums.entries)
    package == '.' ? 'app' : package: _checkPackage(
      '${root.absolute.path}/$package'.replaceFirst(RegExp(r'/\.$'), ''),
      minimum,
    ),
};

Verdict _checkPackage(String packageDir, int minimum) {
  final report = File('$packageDir/coverage/lcov.info');
  if (!report.existsSync()) {
    return (
      coverage: 'no report',
      failures: ['there is no coverage/lcov.info; run the tests with coverage'],
    );
  }
  return checkCoverage(
    lcov: report.readAsStringSync(),
    packageDir: packageDir,
    minimum: minimum,
  );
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
