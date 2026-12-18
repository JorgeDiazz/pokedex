import 'package:flutter_test/flutter_test.dart';

import '../../tool/config_files.dart';

void main() {
  group('problemsOf', () {
    const commit = '3d3c42e5aac5ba805825da76410c181273ba90b1';

    /// A workflow with one job, whose only step uses [action].
    String workflow({
      String action = 'actions/checkout@$commit',
      String on = 'on: pull_request',
      String permissions = 'permissions: {}',
    }) =>
        '''
$on
$permissions
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: $action # v7.0.1
''';

    List<String> problemsOfWorkflow(String source) =>
        problemsOf('.github/workflows/ci.yml', source);

    for (final file in ['firebase.json', '.firebaserc', '.fvmrc']) {
      test('G-P1 accepts a $file that parses', () {
        expect(
          problemsOf(file, '{"hosting": {"public": "build/web"}}'),
          isEmpty,
        );
      });

      test('G-P1 rejects a $file that does not parse', () {
        final problems = problemsOf(file, '{"hosting": {"public": }}');

        expect(problems, hasLength(1));
        expect(problems.single, startsWith('it is not valid JSON'));
      });
    }

    test('G-P1 accepts a YAML file that parses', () {
      expect(problemsOf('.github/dependabot.yml', 'version: 2'), isEmpty);
    });

    test('G-P1 rejects a YAML file that does not parse', () {
      final problems = problemsOf('.github/dependabot.yml', 'updates: [pub');

      expect(problems, hasLength(1));
      expect(problems.single, startsWith('it is not valid YAML'));
    });

    test('G-P1 rejects a workflow that does not parse', () {
      final problems = problemsOfWorkflow('jobs:\n  check:\n steps: [');

      expect(problems, hasLength(1));
      expect(problems.single, startsWith('it is not valid YAML'));
    });

    test('G-P1 accepts a workflow whose actions are pinned to a commit', () {
      expect(problemsOfWorkflow(workflow()), isEmpty);
    });

    test('G-P1 accepts an action that lives in the repository', () {
      final source = workflow(action: './.github/actions/build');

      expect(problemsOfWorkflow(source), isEmpty);
    });

    for (final action in [
      'actions/checkout@main',
      'actions/checkout@v7.0.1',
      'actions/checkout@3d3c42e',
      'actions/checkout',
    ]) {
      test('G-P1 rejects $action, which is not pinned to a commit', () {
        final problems = problemsOfWorkflow(workflow(action: action));

        expect(problems, equals(['$action is not pinned to a commit']));
      });
    }

    test('G-P1 rejects a reusable workflow that is not pinned to a commit', () {
      const reusable = 'octo/workflows/.github/workflows/build.yml@main';
      const source = 'on: push\njobs:\n  build:\n    uses: $reusable\n';

      expect(
        problemsOfWorkflow(source),
        equals(['$reusable is not pinned to a commit']),
      );
    });

    for (final (shape, on) in [
      ('a name', 'on: pull_request_target'),
      ('a list', 'on: [push, pull_request_target]'),
      ('a map', 'on:\n  pull_request_target:\n    types: [opened]'),
    ]) {
      test('G-P1 rejects pull_request_target when "on" is $shape', () {
        final problems = problemsOfWorkflow(workflow(on: on));

        expect(problems, equals(['it runs on pull_request_target']));
      });
    }

    test('G-P1 rejects a workflow that gives itself every permission', () {
      final source = workflow(permissions: 'permissions: write-all');

      expect(
        problemsOfWorkflow(source),
        equals(['it gives itself write-all permissions']),
      );
    });

    test('G-P1 rejects a job that gives itself every permission', () {
      const source = '''
on: push
jobs:
  check:
    permissions: write-all
    runs-on: ubuntu-latest
''';

      expect(
        problemsOfWorkflow(source),
        equals(['it gives itself write-all permissions']),
      );
    });

    test('G-P1 applies the rules of the workflows only to the workflows', () {
      const source = 'permissions: write-all\nuses: actions/checkout@main';

      expect(problemsOf('.github/dependabot.yml', source), isEmpty);
    });
  });
}
