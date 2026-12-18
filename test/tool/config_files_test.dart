import 'package:flutter_test/flutter_test.dart';

import '../../tool/config_files.dart';

void main() {
  group('problemsOf', () {
    const commit = '3d3c42e5aac5ba805825da76410c181273ba90b1';

    /// A workflow with one job, which uses [action] and then runs [script].
    String workflow({
      String action = 'actions/checkout@$commit',
      String on = 'on: pull_request',
      String permissions = 'permissions: {}',
      String script = 'tool/check.sh',
    }) =>
        '''
$on
$permissions
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: $action # v7.0.1
      - run: $script
        env:
          TITLE: \${{ github.event.pull_request.title }}
''';

    /// An action of the repository, which uses [action] and runs [script].
    String composite({
      String action = 'actions/cache@$commit',
      String script = 'flutter pub get',
    }) =>
        '''
runs:
  using: composite
  steps:
    - uses: $action
    - run: $script
      shell: bash
''';

    List<String> problemsOfWorkflow(String source) =>
        problemsOf('.github/workflows/ci.yml', source);

    for (final file in ['firebase.json', '.firebaserc', '.fvmrc']) {
      test('G-P12 accepts a $file that parses', () {
        expect(
          problemsOf(file, '{"hosting": {"public": "build/web"}}'),
          isEmpty,
        );
      });

      test('G-P12 rejects a $file that does not parse', () {
        final problems = problemsOf(file, '{"hosting": {"public": }}');

        expect(problems, hasLength(1));
        expect(problems.single, startsWith('it is not valid JSON'));
      });
    }

    test('G-P12 accepts a YAML file that parses', () {
      expect(problemsOf('.github/dependabot.yml', 'version: 2'), isEmpty);
    });

    test('G-P12 rejects a YAML file that does not parse', () {
      final problems = problemsOf('.github/dependabot.yml', 'updates: [pub');

      expect(problems, hasLength(1));
      expect(problems.single, startsWith('it is not valid YAML'));
    });

    test('G-P12 rejects a workflow that does not parse', () {
      final problems = problemsOfWorkflow('jobs:\n  check:\n steps: [');

      expect(problems, hasLength(1));
      expect(problems.single, startsWith('it is not valid YAML'));
    });

    test('G-P12 accepts a workflow whose actions are pinned to a commit', () {
      expect(problemsOfWorkflow(workflow()), isEmpty);
    });

    test('G-P12 accepts an action that lives in the repository', () {
      final source = workflow(action: './.github/actions/build');

      expect(problemsOfWorkflow(source), isEmpty);
    });

    for (final action in [
      'actions/checkout@main',
      'actions/checkout@v7.0.1',
      'actions/checkout@3d3c42e',
      'actions/checkout',
    ]) {
      test('G-P12 rejects $action, which is not pinned to a commit', () {
        final problems = problemsOfWorkflow(workflow(action: action));

        expect(problems, equals(['$action is not pinned to a commit']));
      });
    }

    test(
      'G-P12 rejects a reusable workflow that is not pinned to a commit',
      () {
        const reusable = 'octo/workflows/.github/workflows/build.yml@main';
        const source =
            'on: push\npermissions: {}\njobs:\n  build:\n    uses: $reusable\n';

        expect(
          problemsOfWorkflow(source),
          equals(['$reusable is not pinned to a commit']),
        );
      },
    );

    for (final (shape, on) in [
      ('a name', 'on: pull_request_target'),
      ('a list', 'on: [push, pull_request_target]'),
      ('a map', 'on:\n  pull_request_target:\n    types: [opened]'),
    ]) {
      test('G-P12 rejects pull_request_target when "on" is $shape', () {
        final problems = problemsOfWorkflow(workflow(on: on));

        expect(problems, equals(['it runs on pull_request_target']));
      });
    }

    test('G-P12 rejects a workflow that gives itself every permission', () {
      final source = workflow(permissions: 'permissions: write-all');

      expect(
        problemsOfWorkflow(source),
        equals(['it gives itself write-all permissions']),
      );
    });

    test('G-P12 rejects a job that gives itself every permission', () {
      const source = '''
on: push
permissions: {}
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

    test('G-P12 rejects a workflow that does not set its permissions', () {
      final source = workflow(permissions: '');

      expect(
        problemsOfWorkflow(source),
        equals(['it does not set its permissions']),
      );
    });

    test('G-P12 rejects a workflow that sets permissions only in a job', () {
      const source = '''
on: push
jobs:
  check:
    permissions:
      contents: read
    runs-on: ubuntu-latest
''';

      expect(
        problemsOfWorkflow(source),
        equals(['it does not set its permissions']),
      );
    });

    for (final expression in [
      r'${{ github.event.pull_request.title }}',
      r'${{ github.event.workflow_run.head_branch }}',
      r'${{ github.head_ref }}',
      r'${{ steps.build.outputs.number }}',
    ]) {
      test('G-P12 rejects $expression inside a run script', () {
        final source = workflow(script: 'echo "$expression"');

        expect(
          problemsOfWorkflow(source),
          equals([
            'a run script interpolates $expression: pass it through env',
          ]),
        );
      });
    }

    test('G-P12 accepts an expression that reaches a script through env', () {
      expect(problemsOfWorkflow(workflow(script: r'echo "$TITLE"')), isEmpty);
    });

    group('of an action of the repository', () {
      const path = '.github/actions/build/action.yml';

      test('G-P12 accepts one whose actions are pinned to a commit', () {
        expect(problemsOf(path, composite()), isEmpty);
      });

      test('G-P12 rejects an action in it that is not pinned to a commit', () {
        final source = composite(action: 'actions/cache@v4');

        expect(
          problemsOf(path, source),
          equals(['actions/cache@v4 is not pinned to a commit']),
        );
      });

      test('G-P12 rejects an expression inside one of its run scripts', () {
        const input = r'${{ inputs.name }}';

        expect(
          problemsOf(path, composite(script: 'echo $input')),
          equals(['a run script interpolates $input: pass it through env']),
        );
      });
    });

    test('G-P12 applies the rules of GitHub only under .github/', () {
      const source = 'permissions: write-all\nuses: actions/checkout@main';

      expect(problemsOf('pubspec.yaml', source), isEmpty);
    });
  });
}
