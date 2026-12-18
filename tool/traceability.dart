// Traceability between the acceptance criteria and the tests (AC-H5, G-T2).
//
// Crosses the criteria of `specs/01-acceptance.md` with the tests that name
// them, with `docs/manual-checklist.md` and with the blocks of
// `specs/03-plan.md`, and writes the matrix to `docs/traceability.md`.
// `tool/check.sh` runs it after the tests:
//
//     dart run tool/traceability.dart
//
// It fails when a test, the checklist or the plan names an ID that does not
// exist, when no block covers a criterion, or when a criterion has neither a
// test nor an entry in the checklist once every block that covers it is
// closed. A block is closed when the plan has its real time. Until the last
// block of a criterion closes, the criterion is pending. An entry of the
// checklist is evidence even before somebody does the check, but the matrix
// shows it apart: pending manual verification.

import 'dart:io';

import 'package:yaml/yaml.dart';

/// A block of the plan: the criteria it covers and whether it is closed.
typedef Block = ({String name, Set<String> criteria, bool closed});

/// What the cross found: why it fails, the matrix and a one-line summary.
typedef Trace = ({List<String> failures, String matrix, String summary});

const _tested = 'Con test';
const _checked = 'Verificado a mano';
const _awaiting = 'Pendiente de verificación manual';
const _pending = 'Pendiente';
const _missing = 'Falta';

const _id = r'(?:AC|G)-[A-Z]+\d+';
final _definition = RegExp('^\\| *($_id) *\\|', multiLine: true);
final _manualRow = RegExp('^\\| *($_id) *\\|(.*)\$', multiLine: true);
final _notChecked = RegExp(r'^(pendiente.*)?$', caseSensitive: false);
final _blockRow = RegExp(r'^\| *\d+\. .*$', multiLine: true);
final _range = RegExp(r'\b(AC-[A-Z]+)(\d+) a \1(\d+)\b');
final _cited = RegExp('\\b$_id\\b');
final _commentLine = RegExp(r'^\s*//.*$', multiLine: true);
// ponytail: reads the first string of each test call with a regular
// expression, so a skipped test still counts as evidence. The reviewer agent
// checks that by hand; parse with package:analyzer if it ever misleads.
final _description = RegExp(
  r'\b(?:test|testWidgets|goldenTest|blocTest(?:<[^(]*>)?)\(\s*r?'
  r'''(['"])((?:\\.|(?!\1).)*)\1''',
);

/// The IDs that open a table row of [markdown], in the order of the file.
///
/// That is how the criteria and the rules are declared. An ID in prose or
/// in another column defines nothing.
List<String> definedIn(String markdown) => [
  for (final match in _definition.allMatches(markdown)) match.group(1)!,
];

/// The criteria of the manual [checklist], and whether each was checked.
///
/// A row is `| ID | how to check it | last check |`. The check is done when
/// the last column says what was seen: not when it is empty, missing or
/// starts with "Pendiente".
Map<String, bool> manualIn(String checklist) => {
  for (final match in _manualRow.allMatches(checklist))
    match.group(1)!: switch (match.group(2)!.split('|')) {
      [_, ..., final last, _] => !_notChecked.hasMatch(last.trim()),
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
/// Only the description of a test counts: not the name of its group, not
/// its body and not a comment.
Set<String> citedIn(String source) => {
  for (final test in _description.allMatches(
    source.replaceAll(_commentLine, ''),
  ))
    for (final id in _cited.allMatches(test.group(2)!)) id.group(0)!,
};

/// Crosses the [criteria] with their evidence.
///
/// [tests] are the IDs that each test file names, by its path from the root,
/// and [manual] the criteria of the manual checklist, with whether each was
/// checked. [rules] are the other IDs that a test may name.
Trace trace({
  required List<String> criteria,
  required List<String> rules,
  required List<Block> blocks,
  required Map<String, Set<String>> tests,
  required Map<String, bool> manual,
}) {
  final files = tests.keys.toList()..sort();
  final known = {...criteria, ...rules};
  String unknown(String source, String id) =>
      '$source names $id, which does not exist';
  final failures = [
    for (final file in files)
      for (final id in tests[file]!.difference(known)) unknown(file, id),
    for (final id in manual.keys.toSet().difference(known))
      unknown('docs/manual-checklist.md', id),
    for (final block in blocks)
      for (final id in block.criteria.difference(known))
        unknown('the block "${block.name}" of the plan', id),
  ];
  final states = <String>[];
  final rows = <String>[];
  for (final id in criteria) {
    final covering = blocks.where((block) => block.criteria.contains(id));
    final open = covering.any((block) => !block.closed);
    final naming = files.where((file) => tests[file]!.contains(id));
    final state = naming.isNotEmpty
        ? _tested
        : manual[id] ?? false
        ? _checked
        : manual.containsKey(id)
        ? _awaiting
        : open || covering.isEmpty
        ? _pending
        : _missing;
    if (covering.isEmpty) {
      failures.add('$id is in no block of the plan');
    } else if (state == _missing) {
      failures.add(
        '$id has neither a test nor an entry in docs/manual-checklist.md, '
        'and its last block, "${covering.last.name}", is closed',
      );
    }
    states.add(state);
    rows.add(
      _row([
        id,
        covering.map((block) => block.name).join('<br>'),
        state,
        naming.map((file) => '[$file](../$file)').join('<br>'),
        switch (manual[id]) {
          true => 'Verificado',
          false => 'Pendiente',
          null => '',
        },
      ]),
    );
  }
  int count(String state) => states.where((it) => it == state).length;
  return (
    failures: failures,
    summary:
        '${criteria.length} criteria: ${count(_tested)} with a test, '
        '${count(_checked)} checked by hand, '
        '${count(_awaiting)} awaiting a manual check, '
        '${count(_pending)} pending',
    matrix:
        '''
# Matriz de trazabilidad

Generada por `tool/traceability.dart`. No se edita a mano: `tool/check.sh` la regenera y falla si quedó desactualizada.

Cruza cada [criterio de aceptación](../specs/01-acceptance.md) con los tests que lo nombran en su descripción (G-T2), con la [lista de verificación manual](manual-checklist.md) y con los bloques del [plan](../specs/03-plan.md). Un criterio necesita un test o una fila en la lista manual cuando se cierra el último bloque que lo cubre; hasta entonces sale como pendiente (AC-H5). Una fila de la lista manual cuenta como evidencia desde que existe, pero mientras nadie haya hecho la comprobación el criterio sale como pendiente de verificación manual, no como cubierto.

De ${criteria.length} criterios, ${count(_tested)} tienen test, ${count(_checked)} están verificados a mano, ${count(_awaiting)} están pendientes de verificación manual, ${count(_pending)} están pendientes y a ${count(_missing)} les falta evidencia.

${_row(['Criterio', 'Bloque', 'Estado', 'Tests', 'Manual'])}
|---|---|---|---|---|
${rows.join('\n')}
''',
  );
}

String _row(List<String> cells) =>
    '|${cells.map((cell) => cell.isEmpty ? ' ' : ' $cell ').join('|')}|';

/// Crosses the specification, the plan and the tests of the repository at
/// [root].
Trace traceRepository(Directory root) {
  String read(String path) => File('${root.path}/$path').readAsStringSync();
  return trace(
    criteria: definedIn(read('specs/01-acceptance.md')),
    rules: definedIn(read('specs/02-guardrails.md')),
    blocks: blocksIn(read('specs/03-plan.md')),
    manual: manualIn(read('docs/manual-checklist.md')),
    tests: _citedByFile(root, loadYaml(read('pubspec.yaml')) as YamlMap),
  );
}

/// The IDs that each test file names, by its path from [root].
///
/// The test files are the `*_test.dart` under `test/` and
/// `integration_test/` of the app and of every package of its workspace.
Map<String, Set<String>> _citedByFile(Directory root, YamlMap pubspec) {
  final packages = (pubspec['workspace'] as YamlList?)?.cast<String>();
  return {
    for (final package in ['', ...?packages?.map((package) => '$package/')])
      for (final tests in ['${package}test', '${package}integration_test'])
        if (Directory('${root.path}/$tests') case final directory
            when directory.existsSync())
          for (final file in directory.listSync(recursive: true))
            if (file is File && file.path.endsWith('_test.dart'))
              file.path.substring(root.path.length + 1): citedIn(
                file.readAsStringSync(),
              ),
  };
}

void main() {
  final result = traceRepository(Directory.current);
  File('docs/traceability.md').writeAsStringSync(result.matrix);
  stdout.writeln(result.summary);
  for (final failure in result.failures) {
    exitCode = 1;
    stdout.writeln('  FAIL $failure');
  }
}
