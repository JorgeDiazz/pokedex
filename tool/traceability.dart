// Traceability between the acceptance criteria and the tests (AC-H5, G-T2).
//
// Crosses the criteria of `specs/01-acceptance.md` with the tests that name
// them, with `docs/manual-checklist.md` and with the blocks of
// `specs/03-plan.md`, and writes the matrix to `docs/traceability.md`.
// `tool/check.sh` runs it after the tests:
//
//     dart run tool/traceability.dart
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
// An entry of the checklist is evidence even before somebody does the check:
// some checks can only be done later. The matrix always shows those entries
// as pending manual verification, next to the test if there is one. Before a
// version is tagged, the strict mode fails while any of them is pending:
//
//     dart run tool/traceability.dart --strict

import 'dart:io';

import 'package:yaml/yaml.dart';

/// A block of the plan: the criteria it covers, the paths where its tests
/// live and whether it is closed.
typedef Block = ({
  String name,
  Set<String> criteria,
  List<String> places,
  bool closed,
});

/// What the cross found: why it fails, the matrix and a one-line summary.
typedef Trace = ({List<String> failures, String matrix, String summary});

/// The state that a row of the manual checklist has when its check was done.
/// Any other value, like "Pendiente", is a check that nobody has done yet.
const checkedByHand = 'Verificado a mano';

const _tests = 'test|testWidgets|goldenTest|blocTest(?:<[^(]*>)?';
const _id = r'(?:AC|G)-[A-Z]+\d+';
final _definition = RegExp('^\\| *($_id) *\\|', multiLine: true);
final _manualRow = RegExp('^\\| *($_id) *\\|(.*)\$', multiLine: true);
final _blockRow = RegExp(r'^\| *\d+\. .*$', multiLine: true);
final _place = RegExp('`([^`]+)`');
final _range = RegExp(r'\b(AC-[A-Z]+)(\d+) a \1(\d+)\b');
final _cited = RegExp('\\b$_id\\b');
final _commentLine = RegExp(r'^\s*//.*$', multiLine: true);
final _literal = RegExp(r'''\s*r?(['"])((?:\\.|(?!\1).)*)\1''');

/// The IDs that open a table row of [markdown], in the order of the file.
///
/// That is how the criteria and the rules are declared. An ID in prose or
/// in another column defines nothing.
List<String> definedIn(String markdown) => [
  for (final match in _definition.allMatches(markdown)) match.group(1)!,
];

/// The criteria of the manual [checklist], and whether each was checked.
///
/// A row is `| ID | how to check it | state | date and what was seen |`. The
/// check is done only when the state is exactly [checkedByHand].
Map<String, bool> manualIn(String checklist) => {
  for (final match in _manualRow.allMatches(checklist))
    match.group(1)!: switch (match.group(2)!.split('|')) {
      [_, final state, _, ...] => state.trim() == checkedByHand,
      _ => false,
    },
};

/// The blocks of [plan]: the table rows that start with a number.
///
/// The column of tests holds, between backticks, the directories or files
/// where the tests of the block live, from the root of the repository.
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
        places: [for (final place in _place.allMatches(tests)) place[1]!],
        closed: real.isNotEmpty,
      )
    else
      throw FormatException(
        'a block of the plan needs six columns: block, branch, content, '
        'criteria, tests and real time',
        match.group(0),
      ),
];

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
Set<String> citedIn(String source) => _namedBy(_tests, source);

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
  for (final call in RegExp('\\b(?:$functions)\\(').allMatches(code)) {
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
/// criteria of the manual checklist, with whether each was checked. [rules]
/// are the other IDs that a test may name.
///
/// With [strict], a manual check that nobody has done yet is a failure.
Trace trace({
  required List<String> criteria,
  required List<String> rules,
  required List<Block> blocks,
  required Map<String, Set<String>> tests,
  required Map<String, bool> manual,
  Map<String, Set<String>> groups = const {},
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
    for (final id in manual.keys.toSet().difference(known))
      unknown('docs/manual-checklist.md', id),
    for (final block in blocks)
      for (final id in block.criteria.difference(known))
        unknown('the block "${block.name}" of the plan', id),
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
    final checks = [
      if (manual[id] ?? false) 'verificado a mano',
      if (manual[id] == false) 'pendiente de verificación manual',
    ];
    final evidence = <String>{};
    final entries = <String>[];
    for (final block in covering) {
      final own = naming.where((file) => block.places.any(file.startsWith));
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
  final checked = criteria.where((id) => manual[id] ?? false).length;
  final awaiting = criteria.where((id) => manual[id] == false).toList();
  if (strict) {
    failures.addAll([
      for (final id in awaiting)
        '$id awaits its manual check in docs/manual-checklist.md',
    ]);
  }
  return (
    failures: failures,
    summary:
        '${criteria.length} criteria in $assignments blocks: '
        '$tested with a test, $byHand by hand only, $pending pending, '
        '$missing missing. Manual checks: $checked done, '
        '${awaiting.length} pending'
        '${awaiting.isEmpty ? '' : ': ${awaiting.join(', ')}'}',
    matrix:
        '''
# Matriz de trazabilidad

Generada por `tool/traceability.dart`. No se edita a mano: `tool/check.sh` la regenera y falla si quedó desactualizada.

Cruza cada [criterio de aceptación](../specs/01-acceptance.md) con los bloques del [plan](../specs/03-plan.md) que lo cubren. Para un bloque, la evidencia de un criterio es un test que lo nombra en su descripción (G-T2) y que vive donde el plan dice que viven los tests de ese bloque, o una fila en la [lista de verificación manual](manual-checklist.md). Un bloque se cierra cuando cada uno de sus criterios tiene una de las dos (AC-H5). Un test que nombra el criterio desde otro lugar se lista aparte y no es evidencia de sus bloques. Una fila manual cuenta desde que existe, pero mientras nadie haya hecho la comprobación el criterio sale como pendiente de verificación manual, tenga test o no.

De $assignments asignaciones de un criterio a un bloque, $tested tienen test, $byHand solo comprobación manual, $pending están pendientes y a $missing les falta evidencia. ${_sentence(awaiting)}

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
      ? '$id needs an entry in docs/manual-checklist.md: its closed block '
            '"${block.name}" declares no place for tests'
      : '$id needs a test under ${block.places.join(' or ')}, the place of '
            'its closed block "${block.name}", or an entry in '
            'docs/manual-checklist.md';
  return naming.isEmpty
      ? need
      : '$need: named from another place by ${naming.join(', ')}';
}

/// How many criteria wait for their manual check, and which ones.
String _sentence(List<String> awaiting) => switch (awaiting) {
  [] => 'Ninguno espera su verificación manual.',
  [final only] => '1 espera su verificación manual: $only.',
  [...final first, final last] =>
    '${awaiting.length} esperan su verificación manual: '
        '${first.join(', ')} y $last.',
};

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
    tests: sources.map((file, source) => MapEntry(file, citedIn(source))),
    groups: sources.map((file, source) => MapEntry(file, groupedIn(source))),
    strict: strict,
  );
}

/// Whether [arguments] ask for the strict mode.
///
/// Any other option is an error: a typo before a release must not pass for
/// a check that was run.
bool isStrict(List<String> arguments) => switch (arguments) {
  [] => false,
  ['--strict'] => true,
  _ => throw ArgumentError.value(
    arguments.join(' '),
    'arguments',
    'usage: dart run tool/traceability.dart [--strict]',
  ),
};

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
  final result = traceRepository(
    Directory.current,
    strict: isStrict(arguments),
  );
  File('docs/traceability.md').writeAsStringSync(result.matrix);
  stdout.writeln(result.summary);
  for (final failure in result.failures) {
    exitCode = 1;
    stdout.writeln('  FAIL $failure');
  }
}
