import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/traceability.dart';

/// The source of a test declared with [function] and named [description].
///
/// The fixtures are built here so that this file does not contain, as text,
/// test descriptions that the script would read as real ones.
String _declare(String description, {String function = 'test'}) =>
    "$function('$description', () {});";

const _acceptance = '''
# Criteria

| ID | Criterion | Origin | Priority |
|---|---|---|---|
| AC-L1 | Shows the list, like AC-L9 says | B-1 | Required |
| AC-L2 | Shows each item | B-1.1 | Required |
| AC-D1 | Shows the detail | B-2 | Required |

Prose that mentions AC-X1 defines nothing.
''';

const _plan = '''
| Block | Branch | What | Criteria | Tests | Real |
|---|---|---|---|---|---|
| 0. Preparation | `docs/specification` | The specification | | | |
| 1. List | `feat/list` | The list | AC-L1 a AC-L2 | `test/list/` | 1 h 10 min |
| 2. Detail | `feat/detail` | The detail | AC-D1, AC-L2 | `test/detail/`, `packages/data/test/` | |

| What | For which block |
|---|---|
| Permission to push | 0 onwards |
''';

/// [_plan] with its second block closed too.
final String _closedPlan = _plan.replaceFirst(
  'data/test/` | |',
  'data/test/` | 2 h |',
);

const _listTest = 'test/list/list_test.dart';
const _detailTest = 'test/detail/detail_test.dart';
const _domainTest = 'packages/domain/test/rule_test.dart';

const _awaitsDetail =
    'AC-D1 awaits its manual check for block 2 in docs/manual-checklist.md';

/// A row of the manual checklist for the criterion [id] in a [block].
ManualCheck _manual(
  String id,
  String block, {
  required bool done,
  bool postponed = false,
}) => (id: id, block: block, done: done, postponed: postponed);

/// The lines of the matrix about the criterion [id].
String _section(Trace result, String id) => result.matrix
    .split('\n### ')
    .firstWhere((section) => section.startsWith('$id\n'));

void main() {
  group('definedIn', () {
    test('AC-H5 reads the IDs that open a table row', () {
      expect(definedIn(_acceptance), equals(['AC-L1', 'AC-L2', 'AC-D1']));
    });

    test('AC-H5 reads the rules like the criteria', () {
      const guardrails = '| G-A1 | The domain is pure Dart | 0001 | A test |';

      expect(definedIn(guardrails), equals(['G-A1']));
    });
  });

  group('manualIn', () {
    test('AC-H5 reads the block of each manual check, and takes it as done '
        'only with the exact state', () {
      const checklist = '''
| Criterion | Block | How it is checked | State | Date and what was seen |
|---|---|---|---|---|
| AC-L1 | 1 | Read the list | Verificado a mano | 2026-12-18: 20 items |
| AC-L2 | 1 | Read each item | Pendiente | |
| AC-L2 | 2 | Read each item again | Verificado a mano | |
| AC-D1 | 2 | Open a detail | - | |
| AC-O1 | 7 | Force an error | TODO | |
| AC-O2 | 7 | Open it offline | verificado a mano | |
| AC-O3 | 7 | Watch an image | Verificado a mano, creo | |
''';

      expect(
        manualIn(checklist),
        equals([
          _manual('AC-L1', '1', done: true),
          _manual('AC-L2', '1', done: false),
          _manual('AC-L2', '2', done: true),
          _manual('AC-D1', '2', done: false),
          _manual('AC-O1', '7', done: false),
          _manual('AC-O2', '7', done: false),
          _manual('AC-O3', '7', done: false),
        ]),
      );
    });

    test('AC-H5 reads a manual check that was postponed, only with the '
        'exact state', () {
      const checklist = '''
| AC-L1 | 1 | Read the list | Pospuesto | 2026-12-19: a pending item |
| AC-L2 | 1 | Read each item | pospuesto | |
''';

      expect(
        manualIn(checklist),
        equals([
          _manual('AC-L1', '1', done: false, postponed: true),
          _manual('AC-L2', '1', done: false),
        ]),
      );
    });

    test('AC-H5 rejects a manual check without its block or its state', () {
      const row = '| AC-L1 | Read the list | Verificado a mano |';

      expect(() => manualIn(row), throwsFormatException);
    });
  });

  group('pendingItemsIn', () {
    test('AC-H5 reads the IDs that the pending items of the README name', () {
      const readme = '''
### P-7. Testing

AC-L1 has its tests.

### P-9. Pendientes

1. **The detail on Safari** (AC-D1).
2. **The review, commenting** (AC-L2, G-A1).

## How it was built

AC-L9 comes after the pending items.
''';

      expect(pendingItemsIn(readme), equals({'AC-D1', 'AC-L2', 'G-A1'}));
    });

    test('AC-H5 reads no pending items from a README without them', () {
      expect(pendingItemsIn('# App\n\nAC-L1 is done.\n'), isEmpty);
    });
  });

  group('blocksIn', () {
    test('AC-H5 reads the criteria of each block and expands the ranges', () {
      final blocks = blocksIn(_plan);

      expect(blocks.map((block) => block.name), [
        '0. Preparation',
        '1. List',
        '2. Detail',
      ]);
      expect(blocks[0].criteria, isEmpty);
      expect(blocks[1].criteria, equals({'AC-L1', 'AC-L2'}));
      expect(blocks[2].criteria, equals({'AC-D1', 'AC-L2'}));
    });

    test('AC-H5 expands a range of more than two criteria', () {
      const row =
          '| 3. Harness | `chore/ai_harness` | It | AC-H1 a AC-H4 | | |';

      expect(
        blocksIn(row).single.criteria,
        equals({'AC-H1', 'AC-H2', 'AC-H3', 'AC-H4'}),
      );
    });

    test('AC-H5 reads where the tests of each block live', () {
      final places = [
        for (final block in blocksIn(_plan))
          [for (final place in block.places) place.path],
      ];

      expect(
        places,
        equals([
          <String>[],
          ['test/list/'],
          ['test/detail/', 'packages/data/test/'],
        ]),
      );
    });

    test('AC-H5 reads a place that is a file, and one for a kind of test', () {
      const row =
          '| 3. Golden | `test/goldens` | It | AC-L1 '
          '| `test/list/list_test.dart`, `test/detail/` (solo goldenTest) | |';

      expect(
        blocksIn(row).single.places,
        equals([
          (path: 'test/list/list_test.dart', only: null),
          (path: 'test/detail/', only: 'goldenTest'),
        ]),
      );
    });

    for (final (tests, what) in [
      ('1 h 10 min', 'a time, typed in the wrong column'),
      ('`1 h 10 min`', 'something between backticks that is not a path'),
      ('`/Users/me/test/`', 'a path from outside the repository'),
      ('`test/list/` y `test/detail/`', 'paths that no comma separates'),
      ('`test/list/` (solo golden)', 'a kind of test that does not exist'),
    ]) {
      test('AC-H5 rejects in the tests of a block $what', () {
        final row = '| 1. List | `feat/list` | It | AC-L1 | $tests | |';

        expect(() => blocksIn(row), throwsFormatException);
      });
    }

    test('AC-H5 a block is closed when its real time is filled', () {
      final closed = {
        for (final block in blocksIn(_plan)) block.name: block.closed,
      };

      expect(
        closed,
        equals({'0. Preparation': false, '1. List': true, '2. Detail': false}),
      );
    });

    test('AC-H5 rejects a block row without its six columns', () {
      const row = '| 1. List | `feat/list` | The list | AC-L1 | 1 h |';

      expect(() => blocksIn(row), throwsFormatException);
    });
  });

  group('citedIn', () {
    test('G-T2 reads the IDs in the description of every kind of test', () {
      final source = [
        _declare('AC-L1 shows the first page'),
        _declare('AC-L2 shows each item', function: 'testWidgets'),
        _declare('G-T3 matches the golden', function: 'goldenTest'),
        _declare(
          'AC-D1 emits the detail',
          function: 'blocTest<DetailCubit, Map<int, String>>',
        ),
        "test(\n  r'AC-L9 and G-D2 in a raw description',\n  () {},\n);",
        _declare('AC-O1 in double quotes').replaceAll("'", '"'),
      ].join('\n');

      expect(
        citedIn(source),
        equals({'AC-L1', 'AC-L2', 'G-T3', 'AC-D1', 'AC-L9', 'G-D2', 'AC-O1'}),
      );
    });

    test('G-T2 reads a description that is written in two literals', () {
      final source = _declare("shows the first page ' 'AC-L1 in one request");

      expect(citedIn(source), equals({'AC-L1'}));
    });

    test('G-T2 ignores the IDs outside a test description', () {
      final source = [
        "group('AC-L1 the list', () {",
        '  // ${_declare('AC-L2 a test that is commented out')}',
        "  ${_declare('shows the items')} // covers AC-D1",
        "  const body = '* Added the list (AC-L9)';",
        "  latest('AC-O1 is not a test function', () {});",
        '});',
      ].join('\n');

      expect(citedIn(source), isEmpty);
    });
  });

  group('groupedIn', () {
    test('AC-H5 reads the IDs that the name of a group mentions', () {
      final source = [
        _declare('AC-L1 the list', function: 'group'),
        _declare("the detail ' 'AC-D1 and G-A1", function: 'group'),
        _declare('AC-L2 is the description of a test'),
      ].join('\n');

      expect(groupedIn(source), equals({'AC-L1', 'AC-D1', 'G-A1'}));
    });
  });

  group('trace', () {
    Trace run({
      Map<String, Set<String>> tests = const {},
      Map<String, Set<String>> groups = const {},
      List<ManualCheck> manual = const [],
      Set<String> deferred = const {},
      Map<String, Map<String, Set<String>>> byFunction = const {},
      bool Function(String path)? exists,
      String plan = _plan,
      List<String> rules = const ['G-A1'],
      bool strict = false,
    }) => trace(
      strict: strict,
      deferred: deferred,
      byFunction: byFunction,
      exists: exists,
      criteria: definedIn(_acceptance),
      rules: rules,
      blocks: blocksIn(plan),
      tests: tests,
      groups: groups,
      manual: manual,
    );

    const covered = {
      _listTest: {'AC-L1', 'AC-L2'},
    };
    const needsList =
        'needs a test under test/list/, the place of its closed block '
        '"1. List", or a row for that block in docs/manual-checklist.md';

    test('AC-H5 passes when every criterion of a closed block has a test of '
        'that block', () {
      expect(run(tests: covered).failures, isEmpty);
    });

    test('AC-H5 fails a test that names a criterion that does not exist', () {
      final failures = run(
        tests: {
          ...covered,
          'test/a_test.dart': {'AC-L1', 'AC-L99'},
        },
      ).failures;

      expect(
        failures,
        equals(['test/a_test.dart names AC-L99, which does not exist']),
      );
    });

    test('AC-H5 fails a group that names a criterion that does not exist', () {
      final failures = run(
        tests: covered,
        groups: {
          'test/a_test.dart': {'AC-L1', 'AC-L98'},
        },
      ).failures;

      expect(
        failures,
        equals(['test/a_test.dart names AC-L98, which does not exist']),
      );
    });

    test('AC-H5 does not take the name of a group as evidence', () {
      final failures = run(groups: covered).failures;

      expect(failures, equals(['AC-L1 $needsList', 'AC-L2 $needsList']));
    });

    test('AC-H5 fails a test that names a rule that does not exist', () {
      final failures = run(
        tests: {
          ...covered,
          'test/a_test.dart': {'G-A1', 'G-Z9'},
        },
      ).failures;

      expect(
        failures,
        equals(['test/a_test.dart names G-Z9, which does not exist']),
      );
    });

    test('AC-H5 fails a criterion of a closed block without any evidence', () {
      final result = run(
        tests: {
          _listTest: {'AC-L2'},
        },
      );

      expect(result.failures, equals(['AC-L1 $needsList']));
      expect(_section(result, 'AC-L1'), contains('- **1. List**: falta'));
    });

    test('AC-H5 does not take a test from outside the block as evidence', () {
      final result = run(
        tests: {
          _listTest: {'AC-L2'},
          _domainTest: {'AC-L1'},
        },
      );

      expect(
        result.failures,
        equals(['AC-L1 $needsList: named from another place by $_domainTest']),
      );
      expect(
        _section(result, 'AC-L1'),
        allOf(
          contains('- **1. List**: falta'),
          contains(
            '- También lo nombran, desde fuera de sus bloques:\n'
            '  - [$_domainTest](../$_domainTest)',
          ),
        ),
      );
    });

    test('AC-H5 asks each block of a shared criterion for its own test', () {
      final result = run(
        tests: {
          _listTest: {'AC-L1'},
          _detailTest: {'AC-L2'},
        },
      );

      expect(
        result.failures,
        equals(['AC-L2 $needsList: named from another place by $_detailTest']),
      );
      expect(
        _section(result, 'AC-L2'),
        allOf(
          contains('- **1. List**: falta'),
          contains(
            '- **2. Detail**: con test\n'
            '  - [$_detailTest](../$_detailTest)',
          ),
          isNot(contains('También lo nombran')),
        ),
      );
    });

    test('AC-H5 leaves the criteria of an open block as pending', () {
      final result = run(tests: covered);

      expect(result.failures, isEmpty);
      expect(_section(result, 'AC-D1'), contains('- **2. Detail**: pendiente'));
      expect(
        _section(result, 'AC-L2'),
        allOf(
          contains('- **1. List**: con test\n  - [$_listTest](../$_listTest)'),
          contains('- **2. Detail**: pendiente'),
        ),
      );
    });

    test('AC-H5 fails those criteria when their block closes', () {
      final failures = run(tests: covered, plan: _closedPlan).failures;
      const needsDetail =
          'needs a test under test/detail/ or packages/data/test/, the place '
          'of its closed block "2. Detail", or a row for that block in '
          'docs/manual-checklist.md';

      expect(
        failures,
        equals([
          'AC-L2 $needsDetail: named from another place by $_listTest',
          'AC-D1 $needsDetail',
        ]),
      );
    });

    test('AC-H5 asks a closed block without a place for tests for a manual '
        'check', () {
      final failures = run(
        tests: covered,
        plan: '$_plan\n| 3. Delivery | `ci/delivery` | It | AC-D1 | | 1 h |',
      ).failures;

      expect(
        failures.single,
        equals(
          'AC-D1 needs a row for its closed block "3. Delivery" in '
          'docs/manual-checklist.md: the block declares no place for tests',
        ),
      );
    });

    test('AC-H5 matches a place by whole segments of the path', () {
      final failures = run(
        tests: covered,
        plan: _plan.replaceFirst('`test/list/`', '`test/li`'),
      ).failures;

      expect(failures, hasLength(2));
      expect(failures.first, startsWith('AC-L1 needs a test under test/li,'));
    });

    test('AC-H5 takes a file as the place of a block', () {
      final failures = run(
        tests: {
          ...covered,
          'test/list/other_test.dart': {'AC-L1', 'AC-L2'},
        },
        plan: _plan.replaceFirst('`test/list/`', '`test/list/a_test.dart`'),
      ).failures;

      expect(failures, hasLength(2));
      expect(
        failures.first,
        startsWith('AC-L1 needs a test under test/list/a_test.dart,'),
      );
    });

    group('with a place that only counts golden tests', () {
      final golden = _plan.replaceFirst(
        '`test/list/`',
        '`test/list/` (solo goldenTest)',
      );

      test('AC-H5 does not take another kind of test as evidence', () {
        final result = run(tests: covered, plan: golden);

        expect(
          result.failures.first,
          equals(
            'AC-L1 needs a test under test/list/ (only goldenTest), the '
            'place of its closed block "1. List", or a row for that block '
            'in docs/manual-checklist.md: named from another place by '
            '$_listTest',
          ),
        );
        expect(
          _section(result, 'AC-L1'),
          allOf(
            contains('- **1. List**: falta'),
            contains('- También lo nombran, desde fuera de sus bloques:'),
          ),
        );
      });

      test('AC-H5 takes a golden test as evidence', () {
        final result = run(
          tests: covered,
          byFunction: {'goldenTest': covered},
          plan: golden,
        );

        expect(result.failures, isEmpty);
        expect(_section(result, 'AC-L1'), contains('- **1. List**: con test'));
      });
    });

    test('AC-H5 fails a closed block that names a place that does not '
        'exist', () {
      final failures = run(
        tests: covered,
        exists: (path) => path != 'test/list/',
      ).failures;

      expect(
        failures.single,
        equals(
          'the closed block "1. List" of the plan names test/list/, which '
          'does not exist',
        ),
      );
    });

    test('AC-H5 lets an open block name a place that does not exist yet', () {
      final failures = run(
        tests: covered,
        exists: (path) => path == 'test/list/',
      ).failures;

      expect(failures, isEmpty);
    });

    test('AC-H5 accepts a test in any of the places of the block', () {
      final failures = run(
        tests: {
          ...covered,
          'packages/data/test/src/api_test.dart': {'AC-L2', 'AC-D1'},
        },
        plan: _closedPlan,
      ).failures;

      expect(failures, isEmpty);
    });

    test('AC-H5 takes a manual check as evidence of the block it names, and '
        'of no other', () {
      final result = run(
        tests: {
          _listTest: {'AC-L1'},
        },
        manual: [_manual('AC-L2', '1', done: true)],
      );

      expect(result.failures, isEmpty);
      expect(
        _section(result, 'AC-L2'),
        allOf(
          contains('- **1. List**: verificado a mano'),
          contains('- **2. Detail**: pendiente\n'),
        ),
      );
    });

    test('AC-H5 asks every closed block for a manual check of its own', () {
      final failures = run(
        tests: {
          _listTest: {'AC-L1'},
          _detailTest: {'AC-D1'},
        },
        manual: [_manual('AC-L2', '1', done: true)],
        plan: _closedPlan,
      ).failures;

      expect(failures, hasLength(1));
      expect(
        failures.single,
        startsWith('AC-L2 needs a test under test/detail/ or'),
      );
    });

    test('AC-H5 fails a manual check for a block that does not have the '
        'criterion', () {
      final failures = run(
        tests: covered,
        manual: [
          _manual('AC-L1', '2', done: true),
          _manual('AC-D1', '9', done: false),
        ],
      ).failures;

      const row = 'docs/manual-checklist.md has a row for';
      const stray = 'which does not have that criterion';
      expect(
        failures,
        equals([
          '$row AC-L1 in block 2, $stray',
          '$row AC-D1 in block 9, $stray',
        ]),
      );
    });

    test('AC-H5 fails two manual checks of a criterion for the same block', () {
      final failures = run(
        tests: covered,
        manual: [
          _manual('AC-L1', '1', done: true),
          _manual('AC-L1', '1', done: false),
        ],
      ).failures;

      expect(
        failures,
        equals(['docs/manual-checklist.md has two rows for AC-L1 in block 1']),
      );
    });

    test('AC-H5 shows a manual check that is still pending as such', () {
      final result = run(
        tests: {
          _listTest: {'AC-L2'},
        },
        manual: [_manual('AC-L1', '1', done: false)],
      );

      expect(result.failures, isEmpty);
      expect(
        _section(result, 'AC-L1'),
        contains('- **1. List**: pendiente de verificación manual'),
      );
    });

    test('AC-H5 shows both a test and a manual check that is pending', () {
      final result = run(
        tests: covered,
        manual: [_manual('AC-L1', '1', done: false)],
      );

      expect(
        _section(result, 'AC-L1'),
        contains(
          '- **1. List**: con test y pendiente de verificación manual\n'
          '  - [$_listTest](../$_listTest)',
        ),
      );
    });

    test('AC-H5 shows both a test and a manual check that was done', () {
      final result = run(
        tests: covered,
        manual: [_manual('AC-L1', '1', done: true)],
      );

      expect(
        _section(result, 'AC-L1'),
        contains('- **1. List**: con test y verificado a mano'),
      );
    });

    test('AC-H5 the strict mode fails while a manual check is pending', () {
      final failures = run(
        tests: covered,
        manual: [
          _manual('AC-L1', '1', done: false),
          _manual('AC-L2', '1', done: true),
          _manual('AC-D1', '2', done: false),
        ],
        strict: true,
      ).failures;

      const file = 'docs/manual-checklist.md';
      expect(
        failures,
        equals([
          'AC-L1 awaits its manual check for block 1 in $file',
          'AC-D1 awaits its manual check for block 2 in $file',
        ]),
      );
    });

    test('AC-H5 the strict mode passes once every manual check is done', () {
      final failures = run(
        tests: covered,
        manual: [
          _manual('AC-L1', '1', done: true),
          _manual('AC-D1', '2', done: true),
        ],
        strict: true,
      ).failures;

      expect(failures, isEmpty);
    });

    test('AC-H5 the strict mode passes a postponed check that the pending '
        'items of the README name', () {
      final failures = run(
        tests: covered,
        manual: [
          _manual('AC-L1', '1', done: true),
          _manual('AC-D1', '2', done: false, postponed: true),
        ],
        deferred: {'AC-D1'},
        strict: true,
      ).failures;

      expect(failures, isEmpty);
    });

    test('AC-H5 fails a postponed check that the pending items of the README '
        'do not name', () {
      final failures = run(
        tests: covered,
        manual: [_manual('AC-D1', '2', done: false, postponed: true)],
        deferred: {'AC-L1'},
      ).failures;

      const postponed =
          'AC-D1 is postponed for block 2 in docs/manual-checklist.md, but '
          'the pending items of README.md do not name it';
      expect(failures, equals([postponed]));
    });

    test('AC-H5 shows a postponed check in the matrix and the summary', () {
      final result = run(
        tests: covered,
        manual: [_manual('AC-D1', '2', done: false, postponed: true)],
        deferred: {'AC-D1'},
      );

      expect(_section(result, 'AC-D1'), contains('- **2. Detail**: pospuesto'));
      expect(
        result.summary,
        endsWith('Manual checks: 0 done, 1 postponed, 0 pending'),
      );
    });

    test('AC-H5 counts each criterion once for every block that has it', () {
      final result = run(
        tests: {
          ...covered,
          _domainTest: {'AC-D1'},
        },
        manual: [
          _manual('AC-L1', '1', done: false),
          _manual('AC-D1', '2', done: true),
        ],
      );

      expect(
        result.summary,
        equals(
          '3 criteria in 4 blocks: 2 with a test, 1 by hand only, '
          '1 pending, 0 missing. Manual checks: 1 done, 1 pending: AC-L1 '
          '(block 1)',
        ),
      );
    });

    test('AC-H5 fails a manual entry for a criterion that does not exist', () {
      final failures = run(
        tests: covered,
        manual: [_manual('AC-U9', '1', done: true)],
      ).failures;

      expect(
        failures,
        equals(['docs/manual-checklist.md names AC-U9, which does not exist']),
      );
    });

    test('AC-H5 fails a block that names a criterion that does not exist', () {
      final failures = run(
        tests: covered,
        plan: '$_plan\n| 3. Extra | `feat/extra` | More | AC-M7 | | |',
      ).failures;

      expect(
        failures,
        equals([
          'the block "3. Extra" of the plan names AC-M7, which does not exist',
        ]),
      );
    });

    test('AC-H5 fails a criterion that no block of the plan covers', () {
      final result = run(
        tests: covered,
        plan: '| 1. List | `feat/list` | It | AC-L1 a AC-L2 | `test/list/` | 1 h |',
      );

      expect(result.failures, equals(['AC-D1 is in no block of the plan']));
      expect(
        _section(result, 'AC-D1'),
        contains('- Ningún bloque del plan lo cubre.'),
      );
    });

    test('AC-H5 links every test of the block that names a criterion', () {
      final result = run(
        tests: {
          ...covered,
          'test/list/a_test.dart': {'AC-L1'},
        },
      );

      expect(
        _section(result, 'AC-L1'),
        contains(
          '- **1. List**: con test\n'
          '  - [test/list/a_test.dart](../test/list/a_test.dart)\n'
          '  - [$_listTest](../$_listTest)',
        ),
      );
    });
  });

  group('the matrices of two branches', () {
    late Directory temp;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('traceability_test');
      addTearDown(() => temp.deleteSync(recursive: true));
    });

    String matrix({
      Map<String, Set<String>> tests = const {},
      List<ManualCheck> manual = const [
        (id: 'AC-D1', block: '2', done: false, postponed: false),
      ],
    }) => trace(
      criteria: definedIn(_acceptance),
      rules: const [],
      blocks: blocksIn(_plan.replaceFirst('| 1 h 10 min |', '| |')),
      tests: tests,
      manual: manual,
    ).matrix;

    /// What git makes of the matrix of two branches that leave [base].
    ProcessResult merge(String base, String ours, String theirs) {
      String file(String name, String content) =>
          (File('${temp.path}/$name')..writeAsStringSync(content)).path;
      return Process.runSync('git', [
        ...['merge-file', '--stdout', file('ours', ours)],
        ...[file('base', base), file('theirs', theirs)],
      ]);
    }

    test('AC-H5 merge when each adds a test for a different criterion', () {
      const one = {
        'test/list/first_test.dart': {'AC-L1'},
      };
      const other = {
        'test/list/second_test.dart': {'AC-L2'},
      };

      final merged = merge(matrix(), matrix(tests: one), matrix(tests: other));

      expect(merged.exitCode, equals(0), reason: '${merged.stdout}');
      expect(merged.stdout, equals(matrix(tests: {...one, ...other})));
    });

    test('AC-H5 merge when each adds a test for the same criterion in a '
        'different block', () {
      const one = {
        _listTest: {'AC-L2'},
      };
      const other = {
        _detailTest: {'AC-L2'},
      };

      final merged = merge(matrix(), matrix(tests: one), matrix(tests: other));

      expect(merged.exitCode, equals(0), reason: '${merged.stdout}');
      expect(merged.stdout, equals(matrix(tests: {...one, ...other})));
    });

    test('AC-H5 merge when one adds a test and the other does a manual '
        'check', () {
      const one = {
        _listTest: {'AC-L1', 'AC-L2'},
      };
      const done = [(id: 'AC-D1', block: '2', done: true, postponed: false)];

      final merged = merge(matrix(), matrix(tests: one), matrix(manual: done));

      expect(merged.exitCode, equals(0), reason: '${merged.stdout}');
      expect(merged.stdout, equals(matrix(tests: one, manual: done)));
    });

    test('AC-H5 write nothing above the criteria that depends on them', () {
      String head(String matrix) => matrix.split('\n### ').first;
      const tests = {
        _listTest: {'AC-L1', 'AC-L2'},
      };

      expect(
        head(
          matrix(
            tests: tests,
            manual: const [
              (id: 'AC-L1', block: '1', done: true, postponed: false),
            ],
          ),
        ),
        equals(head(matrix())),
      );
    });
  });

  group('optionsOf', () {
    test('AC-H5 has both options off unless they are given', () {
      expect(optionsOf([]), equals((strict: false, check: false)));
      expect(optionsOf(['--strict']), equals((strict: true, check: false)));
      expect(optionsOf(['--check']), equals((strict: false, check: true)));
      expect(
        optionsOf(['--check', '--strict']),
        equals((strict: true, check: true)),
      );
    });

    test('AC-H5 rejects an option that it does not know', () {
      expect(() => optionsOf(['--stict']), throwsArgumentError);
      expect(() => optionsOf(['--strict', 'more']), throwsArgumentError);
    });
  });

  group('execute', () {
    late Directory root;
    late File matrix;
    late StringBuffer output;

    setUp(() {
      root = Directory.systemTemp.createTempSync('traceability_test');
      addTearDown(() => root.deleteSync(recursive: true));
      void write(String path, String content) {
        File('${root.path}/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync(content);
      }

      write('pubspec.yaml', 'name: app\n');
      write('specs/01-acceptance.md', _acceptance);
      write('specs/02-guardrails.md', '');
      write('specs/03-plan.md', _plan);
      write('docs/manual-checklist.md', '');
      write(_listTest, _declare('AC-L1 and AC-L2 show the list'));
      matrix = File('${root.path}/docs/traceability.md');
      output = StringBuffer();
    });

    test('AC-H5 writes the matrix', () {
      final code = execute(root, [], output);

      expect(code, equals(0));
      expect(matrix.readAsStringSync(), equals(traceRepository(root).matrix));
    });

    test('AC-H5 with --check passes on the matrix that it would write', () {
      execute(root, [], output);

      final code = execute(root, ['--check'], output);

      expect(code, equals(0));
      expect('$output', isNot(contains('FAIL')));
    });

    test('AC-H5 with --check fails on a matrix that is out of date, without '
        'writing it', () {
      matrix.writeAsStringSync('The matrix of another day.\n');

      final code = execute(root, ['--check'], output);

      expect(code, equals(1));
      expect(matrix.readAsStringSync(), equals('The matrix of another day.\n'));
      expect(
        '$output',
        contains(
          'FAIL docs/traceability.md is out of date. Regenerate it with '
          '"dart run tool/traceability.dart", in the last commit of the '
          'branch',
        ),
      );
    });

    test('AC-H5 with --check fails when there is no matrix, without writing '
        'one', () {
      final code = execute(root, ['--check'], output);

      expect(code, equals(1));
      expect(matrix.existsSync(), isFalse);
    });

    test('AC-H5 reports a tests column that it cannot read as a failure that '
        'names the block', () {
      File('${root.path}/specs/03-plan.md')
          .writeAsStringSync(_plan.replaceFirst('`test/list/`', '1 h 10 min'));

      final code = execute(root, ['--check'], output);

      expect(code, equals(1));
      expect(
        '$output',
        allOf(
          contains('  FAIL the tests of the block "1. List" are paths'),
          contains(': 1 h 10 min\n'),
        ),
      );
    });

    test('AC-H5 reports a row of the checklist that it cannot read as a '
        'failure with the row', () {
      const row = '| AC-L1 | Read the list | Verificado a mano |';
      File('${root.path}/docs/manual-checklist.md').writeAsStringSync(row);

      final code = execute(root, [], output);

      expect(code, equals(1));
      expect('$output', contains('  FAIL a row of the manual checklist needs'));
      expect('$output', contains(': $row\n'));
      expect(matrix.existsSync(), isFalse);
    });

    test('AC-H5 reports a failure of the cross with or without --check', () {
      File('${root.path}/$_listTest').deleteSync();

      expect(execute(root, [], output), equals(1));
      expect(execute(root, ['--check'], output), equals(1));
      expect('$output', contains('FAIL AC-L1 needs a test under test/list/'));
    });
  });

  group('traceRepository', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('traceability_test');
      addTearDown(() => root.deleteSync(recursive: true));
    });

    void write(String path, String content) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
    }

    test('AC-H5 reads the tests of the app and of every package', () {
      write('pubspec.yaml', 'name: app\nworkspace:\n  - packages/data\n');
      write('specs/01-acceptance.md', _acceptance);
      write('specs/02-guardrails.md', '| G-A1 | A rule | 0001 | A test |');
      write('specs/03-plan.md', _plan);
      write(
        'docs/manual-checklist.md',
        '| AC-D1 | 2 | By hand | Pendiente | |',
      );
      write(_listTest, _declare('AC-L1 and AC-L2 show the list'));
      write('test/helpers.dart', _declare('AC-L99 is not a test file'));
      write(
        'integration_test/app_test.dart',
        _declare('AC-L2 walks the list', function: 'testWidgets'),
      );
      write(
        'packages/data/test/src/api_test.dart',
        _declare('AC-L2 and G-A1 ask for one page'),
      );

      final result = traceRepository(root);

      expect(result.failures, isEmpty);
      expect(
        traceRepository(root, strict: true).failures,
        equals([_awaitsDetail]),
      );
      expect(
        result.summary,
        equals(
          '3 criteria in 4 blocks: 3 with a test, 1 by hand only, '
          '0 pending, 0 missing. Manual checks: 0 done, 1 pending: AC-D1 '
          '(block 2)',
        ),
      );
      expect(
        _section(result, 'AC-L2'),
        allOf(
          contains(
            '- **2. Detail**: con test\n'
            '  - [packages/data/test/src/api_test.dart]',
          ),
          contains(
            '- También lo nombran, desde fuera de sus bloques:\n'
            '  - [integration_test/app_test.dart]',
          ),
        ),
      );
    });

    test('AC-H5 takes the pending items from README.md', () {
      write('pubspec.yaml', 'name: app\n');
      write('specs/01-acceptance.md', _acceptance);
      write('specs/02-guardrails.md', '');
      write('specs/03-plan.md', _plan);
      write(
        'docs/manual-checklist.md',
        '| AC-D1 | 2 | By hand | Pospuesto | |',
      );
      write(_listTest, _declare('AC-L1 and AC-L2 show the list'));
      write('README.md', '### P-9. Pendientes\n\n1. **The detail** (AC-D1).\n');

      expect(traceRepository(root, strict: true).failures, isEmpty);
    });

    test('AC-H5 tells the golden tests of a file from its other tests', () {
      write('pubspec.yaml', 'name: app\n');
      write('specs/01-acceptance.md', _acceptance);
      write('specs/02-guardrails.md', '');
      write(
        'specs/03-plan.md',
        '| 1. Golden | `test/goldens` | It | AC-L1, AC-L2 '
            '| `test/list/` (solo goldenTest) | 1 h |\n'
            '| 2. Detail | `feat/detail` | It | AC-D1 | `test/detail/` | |',
      );
      write('docs/manual-checklist.md', '');
      write(
        _listTest,
        [
          _declare('AC-L1 matches the golden', function: 'goldenTest'),
          _declare('AC-L2 shows each item', function: 'testWidgets'),
        ].join('\n'),
      );

      final failures = traceRepository(root).failures;

      expect(failures, hasLength(1));
      expect(failures.single, startsWith('AC-L2 needs a test under'));
    });

    test('AC-H5 fails a closed block whose place is not in the repository', () {
      write('pubspec.yaml', 'name: app\n');
      write('specs/01-acceptance.md', _acceptance);
      write('specs/02-guardrails.md', '');
      write('specs/03-plan.md', _plan);
      write('docs/manual-checklist.md', '');
      write('test/lists/list_test.dart', _declare('AC-L1 and AC-L2 are shown'));

      expect(
        traceRepository(root).failures,
        contains(
          'the closed block "1. List" of the plan names test/list/, which '
          'does not exist',
        ),
      );
    });

    test('AC-H5 fails an ID that does not exist in a group or in the second '
        'literal of a description', () {
      write('pubspec.yaml', 'name: app\n');
      write('specs/01-acceptance.md', _acceptance);
      write('specs/02-guardrails.md', '| G-A1 | A rule | 0001 | A test |');
      write('specs/03-plan.md', _plan);
      write('docs/manual-checklist.md', '');
      write(
        _listTest,
        [
          _declare('AC-L98 the list', function: 'group'),
          _declare("AC-L1 shows the list ' 'and AC-L97 too"),
          _declare('AC-L2 shows each item'),
        ].join('\n'),
      );

      expect(
        traceRepository(root).failures,
        unorderedEquals([
          '$_listTest names AC-L97, which does not exist',
          '$_listTest names AC-L98, which does not exist',
        ]),
      );
    });
  });
}
