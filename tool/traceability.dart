// Traceability between the acceptance criteria and the tests (AC-H5, G-T2).
//
// Crosses the criteria of `specs/01-acceptance.md` with the tests that name
// them, with `docs/manual-checklist.md` and with the blocks of
// `specs/03-plan.md`, and writes the matrix to `docs/traceability.md`.
// `tool/check.sh` runs it after the tests:
//
//     dart run tool/traceability.dart
//
// It fails when a test, a group, the checklist or the plan names an ID that
// does not exist, when no block covers a criterion, or when a criterion has
// neither a test nor an entry in the checklist once every block that covers
// it is closed. A block is closed when the plan has its real time. Until the
// last block of a criterion closes, the criterion is pending.
//
// An entry of the checklist is evidence even before somebody does the check:
// some checks can only be done later. The matrix always shows those entries
// as pending manual verification, next to the test if there is one. Before a
// version is tagged, the strict mode fails while any of them is pending:
//
//     dart run tool/traceability.dart --strict

import 'dart:io';

import 'package:yaml/yaml.dart';

/// A block of the plan: the criteria it covers and whether it is closed.
typedef Block = ({String name, Set<String> criteria, bool closed});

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
List<Block> blocksIn(String plan) => [
  for (final match in _blockRow.allMatches(plan))
    if (match.group(0)!.split('|').map((cell) => cell.trim()).toList() case [
      '',
      final name,
      _,
      _,
      final criteria,
      final real,
      '',
    ])
      (name: name, criteria: _criteriaOf(criteria), closed: real.isNotEmpty)
    else
      throw FormatException(
        'a block of the plan needs five columns: block, branch, content, '
        'criteria and real time',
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

/// Crosses the [criteria] with their evidence.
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
  final rows = <String>[];
  var tested = 0;
  var pending = 0;
  var missing = 0;
  for (final id in criteria) {
    final covering = blocks.where((block) => block.criteria.contains(id));
    final open = covering.any((block) => !block.closed);
    final naming = files.where((file) => tests[file]?.contains(id) ?? false);
    final evidence = [
      if (naming.isNotEmpty) 'con test',
      if (manual[id] ?? false) 'verificado a mano',
      if (manual[id] == false) 'pendiente de verificación manual',
    ].join(' y ');
    final String state;
    if (evidence.isNotEmpty) {
      state = evidence[0].toUpperCase() + evidence.substring(1);
    } else if (open || covering.isEmpty) {
      state = 'Pendiente';
      pending++;
    } else {
      state = 'Falta';
      missing++;
      failures.add(
        '$id has neither a test nor an entry in docs/manual-checklist.md, '
        'and its last block, "${covering.last.name}", is closed',
      );
    }
    if (covering.isEmpty) failures.add('$id is in no block of the plan');
    if (naming.isNotEmpty) tested++;
    rows.add(
      _row([
        id,
        covering.map((block) => block.name).join('<br>'),
        state,
        naming.map((file) => '[$file](../$file)').join('<br>'),
      ]),
    );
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
        '${criteria.length} criteria: $tested with a test, '
        '$checked checked by hand, '
        '${awaiting.length} awaiting a manual check, $pending pending',
    matrix:
        '''
# Matriz de trazabilidad

Generada por `tool/traceability.dart`. No se edita a mano: `tool/check.sh` la regenera y falla si quedó desactualizada.

Cruza cada [criterio de aceptación](../specs/01-acceptance.md) con los tests que lo nombran en su descripción (G-T2), con la [lista de verificación manual](manual-checklist.md) y con los bloques del [plan](../specs/03-plan.md). Un criterio necesita un test o una fila en la lista manual cuando se cierra el último bloque que lo cubre; hasta entonces sale como pendiente (AC-H5). Una fila de la lista manual cuenta como evidencia desde que existe, porque algunas comprobaciones solo se pueden hacer más adelante, pero mientras nadie la haya hecho el criterio sale como pendiente de verificación manual, tenga test o no.

De ${criteria.length} criterios, $tested tienen test y $checked están verificados a mano. ${_sentence(awaiting)} $pending siguen pendientes, porque les queda algún bloque abierto, y a $missing les falta evidencia.

${_row(['Criterio', 'Bloque', 'Estado', 'Tests'])}
|---|---|---|---|
${rows.join('\n')}
''',
  );
}

/// How many criteria wait for their manual check, and which ones.
String _sentence(List<String> awaiting) => switch (awaiting) {
  [] => 'Ninguno espera su verificación manual.',
  [final only] => '1 espera su verificación manual: $only.',
  [...final first, final last] =>
    '${awaiting.length} esperan su verificación manual: '
        '${first.join(', ')} y $last.',
};

String _row(List<String> cells) =>
    '|${cells.map((cell) => cell.isEmpty ? ' ' : ' $cell ').join('|')}|';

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
