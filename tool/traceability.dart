// Traceability between the acceptance criteria and the tests (AC-H5, G-T2).
//
// Crosses the criteria of `specs/01-acceptance.md` with the tests that name
// them, with `docs/manual-checklist.md` and with the blocks of
// `specs/03-plan.md`, and writes the matrix to `docs/traceability.md`.
// Without options it writes the matrix:
//
//     dart run tool/traceability.dart
//
// `tool/check.sh` runs it after the tests with `--check`, which writes
// nothing: it fails when the versioned matrix is not the one it would write.
//
// The evidence of a criterion is taken block by block. For a block, it is a
// test that names the criterion and lives where the plan says that the tests
// of that block live, or an entry in the checklist. A test that names the
// criterion from another place is listed, but it does not let a block close:
// a rule of the domain is not the screen that shows it.
//
// It fails when a test, a group, the checklist or the plan names an ID that
// does not exist, when no block covers a criterion, or when a closed block
// has a criterion without evidence. A block is closed when the plan has its
// real time. In an open block, a criterion without evidence is pending.
//
// The matrix has one section per criterion and nothing that depends on more
// than one: two branches that add tests for different criteria change
// different sections, and git merges them into what this script would write.
// The totals are only printed.
//
// A row of the checklist is evidence for the block it names, even before
// somebody does the check: some checks can only be done later. The matrix
// always shows those rows as pending manual verification, next to the test
// if there is one. A row can also be postponed, while the pending items of
// the README name its criterion. Before a version is tagged, the strict mode
// fails while any row is pending, and not for a postponed one:
//
//     dart run tool/traceability.dart --strict

import 'dart:io';

import 'package:yaml/yaml.dart';

/// Where tests of a block live: a directory or a file, from the root of the
/// repository. With `only`, just the tests declared with that function
/// count, like `goldenTest` for a block that shares a directory with the
/// widget tests of another.
typedef Place = ({String path, String? only});

/// A block of the plan: the criteria it covers, the places where its tests
/// live and whether it is closed.
typedef Block = ({
  String name,
  Set<String> criteria,
  List<Place> places,
  bool closed,
});

/// A row of the manual checklist: the check of the criterion `id` for the
/// block with the number `block`, whether somebody has done it, and whether
/// it was postponed, as one of the pending items of the README.
typedef ManualCheck = ({String id, String block, bool done, bool postponed});

/// What the cross found: why it fails, the matrix and a one-line summary.
typedef Trace = ({List<String> failures, String matrix, String summary});

/// The state that a row of the manual checklist has when its check was done.
/// Any other value, like "Pendiente", is a check that nobody has done yet.
const checkedByHand = 'Verificado a mano';

/// The state of a row whose check was decided to be left for later. It is
/// valid only while the pending items of the README name its criterion.
const postponedByDecision = 'Pospuesto';

/// The functions that declare a test.
const testFunctions = ['test', 'testWidgets', 'goldenTest', 'blocTest'];

const _checklist = 'docs/manual-checklist.md';
const _outOfDate =
    'docs/traceability.md is out of date. Regenerate it with "dart run '
    'tool/traceability.dart", in the last commit of the branch';
const _id = r'(?:AC|G)-[A-Z]+\d+';
final _definition = RegExp('^\\| *($_id) *\\|', multiLine: true);
final _manualRow = RegExp('^\\| *($_id) *\\|(.*)\$', multiLine: true);
final _blockRow = RegExp(r'^\| *\d+\. .*$', multiLine: true);
final _place = RegExp(r'^`([^`]+)`(?: \(solo (\w+)\))?$');
final _path = RegExp(r'^[\w.-]+(?:/[\w.-]+)*/?$');
final _range = RegExp(r'\b(AC-[A-Z]+)(\d+) a \1(\d+)\b');
final _cited = RegExp('\\b$_id\\b');
final _commentLine = RegExp(r'^\s*//.*$', multiLine: true);
const _pendingItems = '### P-9';
final _heading = RegExp('^#{2,3} ', multiLine: true);
final _literal = RegExp(r'''\s*r?(['"])((?:\\.|(?!\1).)*)\1''');

/// The IDs that open a table row of [markdown], in the order of the file.
///
/// That is how the criteria and the rules are declared. An ID in prose or
/// in another column defines nothing.
List<String> definedIn(String markdown) => [
  for (final match in _definition.allMatches(markdown)) match.group(1)!,
];

/// The rows of the manual [checklist].
///
/// A row is `| ID | block | how to check it | state | date and what was
/// seen |`. The block is the number of the block that the check is evidence
/// for: a criterion of two blocks needs a row for each one that has no test
/// of its own. The check is done only when the state is exactly
/// [checkedByHand].
List<ManualCheck> manualIn(String checklist) => [
  for (final match in _manualRow.allMatches(checklist))
    if (match.group(2)!.split('|') case [final block, _, final state, _, ...])
      (
        id: match.group(1)!,
        block: block.trim(),
        done: state.trim() == checkedByHand,
        postponed: state.trim() == postponedByDecision,
      )
    else
      throw FormatException(
        'a row of the manual checklist needs its criterion, the number of '
        'its block, how to check it and its state',
        match.group(0),
      ),
];

/// The IDs that the pending items of [readme] name: its section P-9, up to
/// the next heading.
Set<String> pendingItemsIn(String readme) {
  final start = readme.indexOf(_pendingItems);
  if (start < 0) return {};
  final rest = readme.substring(start + _pendingItems.length);
  final section = rest.substring(0, _heading.firstMatch(rest)?.start);
  return {for (final match in _cited.allMatches(section)) match.group(0)!};
}

/// The blocks of [plan]: the table rows that start with a number.
///
/// The column of tests holds the places where the tests of the block live:
/// directories or files between backticks, separated by commas. A place may
/// be followed by `(solo goldenTest)`, or another test function, to count
/// only the tests of that kind. Anything else in the column is an error: a
/// time typed there would leave the block open without a word.
List<Block> blocksIn(String plan) => [
  for (final match in _blockRow.allMatches(plan))
    if (match.group(0)!.split('|').map((cell) => cell.trim()).toList() case [
      '',
      final name,
      _,
      _,
      final criteria,
      final tests,
      final real,
      '',
    ])
      (
        name: name,
        criteria: _criteriaOf(criteria),
        places: _placesOf(tests, name),
        closed: real.isNotEmpty,
      )
    else
      throw FormatException(
        'a block of the plan needs six columns: block, branch, content, '
        'criteria, tests and real time',
        match.group(0),
      ),
];

/// The places that the [cell] of the tests of the [block] names.
List<Place> _placesOf(String cell, String block) => [
  if (cell.isNotEmpty)
    for (final entry in cell.split(',').map((entry) => entry.trim()))
      if (_place.firstMatch(entry) case final match?
          when _path.hasMatch(match[1]!) &&
              (match[2] == null || testFunctions.contains(match[2])))
        (path: match[1]!, only: match[2])
      else
        throw FormatException(
          'the tests of the block "$block" are paths from the root between '
          'backticks, separated by commas, each one alone or followed by '
          '"(solo goldenTest)" or another of ${testFunctions.join(', ')}',
          entry,
        ),
];

/// Whether [file] is in [place]: the same file, or under that directory.
/// Whole segments count: `test/ma` is not the place of `test/main_test.dart`.
bool _holds(Place place, String file) {
  final path = place.path.replaceFirst(RegExp(r'/$'), '');
  return file == path || file.startsWith('$path/');
}

/// The criteria that [cell] names. A range like `AC-H1 a AC-H8` counts as
/// every criterion in between.
Set<String> _criteriaOf(String cell) {
  final expanded = cell.replaceAllMapped(_range, (range) {
    final first = int.parse(range.group(2)!);
    final last = int.parse(range.group(3)!);
    return [
      for (var number = first; number <= last; number++)
        '${range.group(1)}$number',
    ].join(', ');
  });
  return {for (final id in _cited.allMatches(expanded)) id.group(0)!};
}

/// The IDs that the test descriptions of [source] name.
///
/// Only the description of a test counts as evidence: not the name of its
/// group, not its body and not a comment.
Set<String> citedIn(String source) => _namedBy(testFunctions.join('|'), source);

/// The IDs that the tests of [source] declared with [function] name.
Set<String> citedBy(String function, String source) =>
    _namedBy(function, source);

/// The IDs that the names of the groups of [source] mention.
///
/// They are not evidence, but they have to exist.
Set<String> groupedIn(String source) => _namedBy('group', source);

/// The IDs in the first argument of the calls to [functions] in [source],
/// when it is a string: all of it, also when it is written as several
/// literals in a row.
// ponytail: reads the source with regular expressions, so a skipped test
// still counts as evidence. The reviewer agent checks that by hand; parse
// with package:analyzer if it ever misleads.
Set<String> _namedBy(String functions, String source) {
  final code = source.replaceAll(_commentLine, '');
  final ids = <String>{};
  final calls = RegExp('\\b(?:$functions)(?:<[^(]*>)?\\(');
  for (final call in calls.allMatches(code)) {
    for (
      var literal = _literal.matchAsPrefix(code, call.end);
      literal != null;
      literal = _literal.matchAsPrefix(code, literal.end)
    ) {
      ids.addAll(_cited.allMatches(literal.group(2)!).map((id) => id[0]!));
    }
  }
  return ids;
}

/// Crosses the [criteria] with their evidence, block by block.
///
/// [tests] are the IDs that the tests of each file name, by its path from
/// the root, and [groups] the IDs that its groups mention. [manual] are the
/// rows of the manual checklist: each one is evidence of its criterion for
/// the block it names, and for no other. [rules] are the other IDs that a
/// test may name.
///
/// [byFunction] has, for a test function, the IDs that the tests declared
/// with it name in each file: it is what a place for one kind of test reads.
/// With [exists], the places of a closed block have to be in the repository.
///
/// [deferred] has the IDs that the pending items of the README name: a
/// postponed manual check is valid only for one of them.
///
/// With [strict], a manual check that nobody has done yet is a failure. A
/// postponed one is not: the README says it is left for later.
Trace trace({
  required List<String> criteria,
  required List<String> rules,
  required List<Block> blocks,
  required Map<String, Set<String>> tests,
  required List<ManualCheck> manual,
  Map<String, Set<String>> groups = const {},
  Map<String, Map<String, Set<String>>> byFunction = const {},
  bool Function(String path)? exists,
  Set<String> deferred = const {},
  bool strict = false,
}) {
  final files = {...tests.keys, ...groups.keys}.toList()..sort();
  final known = {...criteria, ...rules};
  String unknown(String source, String id) =>
      '$source names $id, which does not exist';
  final failures = [
    for (final file in files)
      for (final id in {...?tests[file], ...?groups[file]}.difference(known))
        unknown(file, id),
    for (final id in {for (final row in manual) row.id}.difference(known))
      unknown(_checklist, id),
    ..._rowProblems(manual, known, blocks),
    for (final block in blocks)
      for (final id in block.criteria.difference(known))
        unknown('the block "${block.name}" of the plan', id),
    if (exists != null)
      for (final block in blocks.where((block) => block.closed))
        for (final place in block.places)
          if (!exists(place.path)) _absent(block, place),
  ];
  final sections = <String>[];
  var assignments = 0;
  var tested = 0;
  var byHand = 0;
  var pending = 0;
  var missing = 0;
  for (final id in criteria) {
    final covering = blocks.where((block) => block.criteria.contains(id));
    final naming = [
      for (final file in files)
        if (tests[file]?.contains(id) ?? false) file,
    ];
    final evidence = <String>{};
    final entries = <String>[];
    for (final block in covering) {
      final own = naming.where(
        (file) => block.places.any(
          (place) =>
              _holds(place, file) &&
              (place.only == null ||
                  (byFunction[place.only]?[file]?.contains(id) ?? false)),
        ),
      );
      final checks = [
        for (final row
            in manual
                .where((row) => row.id == id && _covers(block, row))
                .take(1))
          if (row.done)
            'verificado a mano'
          else if (row.postponed)
            'pospuesto'
          else
            'pendiente de verificación manual',
      ];
      final String state;
      if (own.isNotEmpty) {
        state = ['con test', ...checks].join(' y ');
        tested++;
      } else if (checks.isNotEmpty) {
        state = checks.single;
        byHand++;
      } else if (!block.closed) {
        state = 'pendiente';
        pending++;
      } else {
        state = 'falta';
        missing++;
        failures.add(_missing(id, block, naming));
      }
      assignments++;
      evidence.addAll(own);
      entries.add(_entry('**${block.name}**: $state', own));
    }
    if (covering.isEmpty) {
      failures.add('$id is in no block of the plan');
      entries.add('- Ningún bloque del plan lo cubre.');
    }
    final extra = naming.where((file) => !evidence.contains(file));
    if (extra.isNotEmpty) {
      entries.add(
        _entry('También lo nombran, desde fuera de sus bloques:', extra),
      );
    }
    sections.add('### $id\n\n${entries.join('\n\n')}\n');
  }
  final postponed = manual.where((row) => row.postponed);
  failures.addAll(
    postponed.where((row) => !deferred.contains(row.id)).map(_undeclared),
  );
  final awaiting = manual.where((row) => !row.done && !row.postponed);
  if (strict) {
    failures.addAll(awaiting.map(_awaits));
  }
  return (
    failures: failures,
    summary:
        '${criteria.length} criteria in $assignments blocks: '
        '$tested with a test, $byHand by hand only, $pending pending, '
        '$missing missing. Manual checks: '
        '${manual.where((row) => row.done).length} done, '
        '${postponed.isEmpty ? '' : '${postponed.length} postponed, '}'
        '${awaiting.length} pending'
        '${awaiting.isEmpty ? '' : ': '}'
        '${awaiting.map((row) => '${row.id} (block ${row.block})').join(', ')}',
    matrix: '''
# Matriz de trazabilidad

Generada por `tool/traceability.dart`. No se edita a mano: `tool/check.sh` la regenera y falla si quedó desactualizada.

Cruza cada [criterio de aceptación](../specs/01-acceptance.md) con los bloques del [plan](../specs/03-plan.md) que lo cubren. Para un bloque, la evidencia de un criterio es un test que lo nombra en su descripción (G-T2) y que vive donde el plan dice que viven los tests de ese bloque, o una fila en la [lista de verificación manual](manual-checklist.md). Un bloque se cierra cuando cada uno de sus criterios tiene una de las dos (AC-H5). Un test que nombra el criterio desde otro lugar se lista aparte y no es evidencia de sus bloques. Una fila manual cuenta desde que existe, pero mientras nadie haya hecho la comprobación el criterio sale como pendiente de verificación manual, tenga test o no. Una fila pospuesta es una comprobación que se dejó para después, y solo vale mientras los pendientes del [README](../README.md) nombran su criterio.

No lleva totales ni listas que crucen criterios: cambiarían con cada rama y dos ramas no podrían integrarse sin conflicto. Cada criterio tiene su sección, y una rama solo cambia las de los criterios que toca. Los totales los imprime `dart run tool/traceability.dart`.

${sections.join('\n')}''',
  );
}

/// A list item with [title] and, under it, a link to each of [files].
String _entry(String title, Iterable<String> files) =>
    ['- $title', for (final file in files) '  - [$file](../$file)'].join('\n');

/// Why the closed [block] cannot keep the criterion [id] without evidence.
///
/// [naming] are the tests that name the criterion from another place.
String _missing(String id, Block block, List<String> naming) {
  final need = block.places.isEmpty
      ? '$id needs a row for its closed block "${block.name}" in '
            '$_checklist: the block declares no place for tests'
      : '$id needs a test under ${block.places.map(_show).join(' or ')}, '
            'the place of its closed block "${block.name}", or a row for '
            'that block in $_checklist';
  return naming.isEmpty
      ? need
      : '$need: named from another place by ${naming.join(', ')}';
}

/// What is wrong with the rows of [manual]: a second row for a criterion
/// and a block, or a row for a block that does not have the criterion.
List<String> _rowProblems(
  List<ManualCheck> manual,
  Set<String> known,
  List<Block> blocks,
) {
  final seen = <(String, String)>{};
  String about(ManualCheck row, String problem) =>
      '$_checklist has $problem ${row.id} in block ${row.block}';
  return [
    for (final row in manual)
      if (!seen.add((row.id, row.block)))
        about(row, 'two rows for')
      else if (known.contains(row.id) &&
          !blocks.any((block) => _covers(block, row)))
        '${about(row, 'a row for')}, which does not have that criterion',
  ];
}

String _awaits(ManualCheck row) =>
    '${row.id} awaits its manual check for block ${row.block} in $_checklist';

String _undeclared(ManualCheck row) =>
    '${row.id} is postponed for block ${row.block} in $_checklist, but the '
    'pending items of README.md do not name it';

/// Whether [row] is a manual check for the criterion and the [block].
bool _covers(Block block, ManualCheck row) =>
    block.criteria.contains(row.id) && block.name.startsWith('${row.block}. ');

String _absent(Block block, Place place) =>
    'the closed block "${block.name}" of the plan names ${place.path}, '
    'which does not exist';

String _show(Place place) =>
    place.only == null ? place.path : '${place.path} (only ${place.only})';

/// Crosses the specification, the plan and the tests of the repository at
/// [root].
Trace traceRepository(Directory root, {bool strict = false}) {
  String read(String path) => File('${root.path}/$path').readAsStringSync();
  final sources = _testSources(root, loadYaml(read('pubspec.yaml')) as YamlMap);
  return trace(
    criteria: definedIn(read('specs/01-acceptance.md')),
    rules: definedIn(read('specs/02-guardrails.md')),
    blocks: blocksIn(read('specs/03-plan.md')),
    manual: manualIn(read('docs/manual-checklist.md')),
    deferred: File('${root.path}/README.md').existsSync()
        ? pendingItemsIn(read('README.md'))
        : const {},
    tests: sources.map((file, source) => MapEntry(file, citedIn(source))),
    groups: sources.map((file, source) => MapEntry(file, groupedIn(source))),
    byFunction: {
      for (final function in testFunctions)
        function: sources.map(
          (file, source) => MapEntry(file, citedBy(function, source)),
        ),
    },
    exists: (path) =>
        FileSystemEntity.typeSync('${root.path}/$path') !=
        FileSystemEntityType.notFound,
    strict: strict,
  );
}

/// What [arguments] ask for: the strict mode, and to check the matrix
/// instead of writing it.
///
/// Any other option is an error: a typo before a release must not pass for
/// a check that was run.
({bool strict, bool check}) optionsOf(List<String> arguments) {
  const known = {'--strict', '--check'};
  if (arguments.toSet().difference(known).isNotEmpty) {
    throw ArgumentError.value(
      arguments.join(' '),
      'arguments',
      'usage: dart run tool/traceability.dart [--strict] [--check]',
    );
  }
  return (
    strict: arguments.contains('--strict'),
    check: arguments.contains('--check'),
  );
}

/// Crosses the repository at [root] as [arguments] ask, reports on [output]
/// and returns the exit code.
///
/// It writes the matrix, unless the arguments ask to check it: then it only
/// compares the file with what it would write, so that a verification leaves
/// the repository as it found it.
int execute(Directory root, List<String> arguments, StringSink output) {
  final options = optionsOf(arguments);
  final Trace result;
  try {
    result = traceRepository(root, strict: options.strict);
  } on FormatException catch (error) {
    // A row of the plan or of the checklist that cannot be read: the message
    // says what it needs, and the source is the row or the entry.
    output.writeln('  FAIL ${error.message}: ${error.source}');
    return 1;
  }
  final matrix = File('${root.path}/docs/traceability.md');
  final stale =
      options.check &&
      !(matrix.existsSync() && matrix.readAsStringSync() == result.matrix);
  final failures = [...result.failures, if (stale) _outOfDate];
  if (!options.check) matrix.writeAsStringSync(result.matrix);
  output.writeln(result.summary);
  for (final failure in failures) {
    output.writeln('  FAIL $failure');
  }
  return failures.isEmpty ? 0 : 1;
}

/// The source of each test file, by its path from [root].
///
/// The test files are the `*_test.dart` under `test/` and
/// `integration_test/` of the app and of every package of its workspace.
Map<String, String> _testSources(Directory root, YamlMap pubspec) {
  final packages = (pubspec['workspace'] as YamlList?)?.cast<String>();
  return {
    for (final package in ['', ...?packages?.map((package) => '$package/')])
      for (final tests in ['${package}test', '${package}integration_test'])
        if (Directory('${root.path}/$tests') case final directory
            when directory.existsSync())
          for (final file in directory.listSync(recursive: true))
            if (file is File && file.path.endsWith('_test.dart'))
              file.path.substring(root.path.length + 1): file
                  .readAsStringSync(),
  };
}

void main(List<String> arguments) {
  exitCode = execute(Directory.current, arguments, stdout);
}
