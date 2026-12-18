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
| Block | Branch | What | Criteria | Real |
|---|---|---|---|---|
| 0. Preparation | `docs/specification` | The specification | | |
| 1. List | `feat/list` | The list | AC-L1 a AC-L2 | 1 h 10 min |
| 2. Detail | `feat/detail` | The detail | AC-D1, AC-L2 | |

| What | For which block |
|---|---|
| Permission to push | 0 onwards |
''';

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
    test('AC-H5 takes a manual check as done only with the exact state', () {
      const checklist = '''
| Criterion | How it is checked | State | Date and what was seen |
|---|---|---|---|
| AC-L1 | Read the list | Verificado a mano | 2026-12-18: 20 items |
| AC-L2 | Read each item | Pendiente | |
| AC-D1 | Open a detail | - | |
| AC-O1 | Force an error | TODO | |
| AC-O2 | Open it offline | verificado a mano | |
| AC-O3 | Watch an image | Verificado a mano, creo | |
| AC-O4 | Without a state |
''';

      expect(
        manualIn(checklist),
        equals({
          'AC-L1': true,
          'AC-L2': false,
          'AC-D1': false,
          'AC-O1': false,
          'AC-O2': false,
          'AC-O3': false,
          'AC-O4': false,
        }),
      );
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
      const row = '| 3. Harness | `chore/ai_harness` | It | AC-H1 a AC-H4 | |';

      expect(
        blocksIn(row).single.criteria,
        equals({'AC-H1', 'AC-H2', 'AC-H3', 'AC-H4'}),
      );
    });

    test('AC-H5 a block is closed when its real time is filled', () {
      final closed = {
        for (final block in blocksIn(_plan)) block.name: block.closed,
      };

      expect(
        closed,
        equals({'0. Preparation': false, '1. List': true, '2. Detail': false}),
      );
    });

    test('AC-H5 rejects a block row without its five columns', () {
      const row = '| 1. List | `feat/list` | AC-L1 | 1 h |';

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
      Map<String, bool> manual = const {},
      String plan = _plan,
      List<String> rules = const ['G-A1'],
      bool strict = false,
    }) => trace(
      strict: strict,
      criteria: definedIn(_acceptance),
      rules: rules,
      blocks: blocksIn(plan),
      tests: tests,
      groups: groups,
      manual: manual,
    );

    const covered = {
      'test/list_test.dart': {'AC-L1', 'AC-L2'},
    };

    test('AC-H5 passes when every criterion of a closed block has a test', () {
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
      final result = run(
        groups: {
          'test/list_test.dart': {'AC-L1', 'AC-L2'},
        },
      );

      expect(result.failures.single, startsWith('AC-L1 has neither a test'));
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
      final failures = run(
        tests: {
          'test/list_test.dart': {'AC-L2'},
        },
      ).failures;

      expect(
        failures.single,
        equals(
          'AC-L1 has neither a test nor an entry in '
          'docs/manual-checklist.md, and its last block, "1. List", is closed',
        ),
      );
    });

    test('AC-H5 a criterion of two blocks waits for the last one to close', () {
      final result = run(
        tests: {
          'test/list_test.dart': {'AC-L1'},
        },
      );

      expect(result.failures, isEmpty);
      expect(
        result.matrix,
        contains('| AC-L2 | 1. List<br>2. Detail | Pendiente | |'),
      );
    });

    test('AC-H5 fails a criterion of two blocks once the last one closes', () {
      final failures = run(
        tests: {
          'test/list_test.dart': {'AC-L1', 'AC-D1'},
        },
        plan: _plan.replaceFirst('AC-D1, AC-L2 | |', 'AC-D1, AC-L2 | 2 h |'),
      ).failures;

      expect(
        failures.single,
        equals(
          'AC-L2 has neither a test nor an entry in '
          'docs/manual-checklist.md, and its last block, "2. Detail", is closed',
        ),
      );
    });

    test('AC-H5 accepts a manual check that was done as evidence', () {
      final result = run(
        tests: {
          'test/list_test.dart': {'AC-L1'},
        },
        manual: {'AC-L2': true},
      );

      expect(result.failures, isEmpty);
      expect(
        result.matrix,
        contains('| AC-L2 | 1. List<br>2. Detail | Verificado a mano | |'),
      );
    });

    test('AC-H5 shows a manual check that is still pending as such', () {
      final result = run(
        tests: {
          'test/list_test.dart': {'AC-L2'},
        },
        manual: {'AC-L1': false},
      );

      expect(result.failures, isEmpty);
      expect(
        result.matrix,
        contains('| AC-L1 | 1. List | Pendiente de verificación manual | |'),
      );
      expect(
        result.summary,
        equals(
          '3 criteria: 1 with a test, 0 checked by hand, '
          '1 awaiting a manual check, 1 pending',
        ),
      );
    });

    test('AC-H5 shows both a test and a manual check that is pending', () {
      final result = run(tests: covered, manual: {'AC-L1': false});

      expect(
        result.matrix,
        contains(
          '| AC-L1 | 1. List | Con test y pendiente de verificación manual | '
          '[test/list_test.dart](../test/list_test.dart) |',
        ),
      );
      expect(
        result.summary,
        equals(
          '3 criteria: 2 with a test, 0 checked by hand, '
          '1 awaiting a manual check, 1 pending',
        ),
      );
    });

    test('AC-H5 shows both a test and a manual check that was done', () {
      final matrix = run(tests: covered, manual: {'AC-L1': true}).matrix;

      expect(
        matrix,
        contains(
          '| AC-L1 | 1. List | Con test y verificado a mano | '
          '[test/list_test.dart](../test/list_test.dart) |',
        ),
      );
    });

    test('AC-H5 the strict mode fails while a manual check is pending', () {
      final failures = run(
        tests: covered,
        manual: {'AC-L1': false, 'AC-L2': true, 'AC-D1': false},
        strict: true,
      ).failures;

      expect(
        failures,
        equals([
          'AC-L1 awaits its manual check in docs/manual-checklist.md',
          'AC-D1 awaits its manual check in docs/manual-checklist.md',
        ]),
      );
    });

    test('AC-H5 the strict mode passes once every manual check is done', () {
      final failures = run(
        tests: covered,
        manual: {'AC-L1': true, 'AC-D1': true},
        strict: true,
      ).failures;

      expect(failures, isEmpty);
    });

    test('AC-H5 lists the manual checks that are pending above the table', () {
      final matrix = run(
        tests: covered,
        manual: {'AC-L1': false, 'AC-L2': true, 'AC-D1': false},
      ).matrix;

      expect(
        matrix,
        contains('2 esperan su verificación manual: AC-L1 y AC-D1.'),
      );
    });

    test('AC-H5 reports the criteria of open blocks as pending', () {
      final result = run(tests: covered);

      expect(result.matrix, contains('| AC-D1 | 2. Detail | Pendiente | |'));
      expect(
        result.summary,
        equals(
          '3 criteria: 2 with a test, 0 checked by hand, '
          '0 awaiting a manual check, 1 pending',
        ),
      );
    });

    test('AC-H5 fails a manual entry for a criterion that does not exist', () {
      final failures = run(tests: covered, manual: {'AC-U9': true}).failures;

      expect(
        failures,
        equals(['docs/manual-checklist.md names AC-U9, which does not exist']),
      );
    });

    test('AC-H5 fails a block that names a criterion that does not exist', () {
      final failures = run(
        tests: covered,
        plan: '$_plan\n| 3. Extra | `feat/extra` | More | AC-M7 | |',
      ).failures;

      expect(
        failures,
        equals([
          'the block "3. Extra" of the plan names AC-M7, which does not exist',
        ]),
      );
    });

    test('AC-H5 fails a criterion that no block of the plan covers', () {
      final failures = run(
        tests: covered,
        plan: '| 1. List | `feat/list` | The list | AC-L1 a AC-L2 | 1 h |',
      ).failures;

      expect(failures, equals(['AC-D1 is in no block of the plan']));
    });

    test('AC-H5 links every test that names a criterion in the matrix', () {
      final matrix = run(
        tests: {
          ...covered,
          'packages/data/test/api_test.dart': {'AC-L1'},
        },
      ).matrix;

      expect(
        matrix,
        contains(
          '| AC-L1 | 1. List | Con test | '
          '[packages/data/test/api_test.dart]'
          '(../packages/data/test/api_test.dart)<br>'
          '[test/list_test.dart](../test/list_test.dart) |',
        ),
      );
    });
  });

  group('isStrict', () {
    test('AC-H5 is off without options and on with --strict', () {
      expect(isStrict([]), isFalse);
      expect(isStrict(['--strict']), isTrue);
    });

    test('AC-H5 rejects an option that it does not know', () {
      expect(() => isStrict(['--stict']), throwsArgumentError);
      expect(() => isStrict(['--strict', 'more']), throwsArgumentError);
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
      write('docs/manual-checklist.md', '| AC-D1 | By hand | Pendiente | |');
      write('test/list_test.dart', _declare('AC-L1 shows the list'));
      write('test/helpers.dart', _declare('AC-L99 is not a test file'));
      write(
        'integration_test/app_test.dart',
        _declare('AC-L2 walks the list', function: 'testWidgets'),
      );
      write(
        'packages/data/test/src/api_test.dart',
        _declare('AC-L1 and G-A1 ask for one page'),
      );

      final result = traceRepository(root);

      expect(result.failures, isEmpty);
      expect(
        traceRepository(root, strict: true).failures,
        equals(['AC-D1 awaits its manual check in docs/manual-checklist.md']),
      );
      expect(
        result.summary,
        equals(
          '3 criteria: 2 with a test, 0 checked by hand, '
          '1 awaiting a manual check, 0 pending',
        ),
      );
      expect(result.matrix, contains('packages/data/test/src/api_test.dart'));
    });

    test('AC-H5 fails an ID that does not exist in a group or in the second '
        'literal of a description', () {
      write('pubspec.yaml', 'name: app\n');
      write('specs/01-acceptance.md', _acceptance);
      write('specs/02-guardrails.md', '| G-A1 | A rule | 0001 | A test |');
      write('specs/03-plan.md', _plan);
      write('docs/manual-checklist.md', '');
      write(
        'test/list_test.dart',
        [
          _declare('AC-L98 the list', function: 'group'),
          _declare("AC-L1 shows the list ' 'and AC-L97 too"),
          _declare('AC-L2 shows each item'),
        ].join('\n'),
      );

      expect(
        traceRepository(root).failures,
        unorderedEquals([
          'test/list_test.dart names AC-L97, which does not exist',
          'test/list_test.dart names AC-L98, which does not exist',
        ]),
      );
    });
  });
}
