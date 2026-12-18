import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // The script creates things in Google Cloud and in GitHub, so no test runs
  // it. Sourcing it only defines its functions, and the tests call the ones
  // that decide without touching anything. `gcloud` and `gh` are replaced by
  // programs that fail, in case one of them were ever reached.
  group('the functions of setup_deploy_identity.sh', () {
    const script = 'tool/setup_deploy_identity.sh';
    String onlyFrom(String workflow) =>
        "assertion.workflow_ref == 'JorgeDiazz/pokedex/.github/workflows/"
        "$workflow@refs/heads/main'";
    final condition = [
      "assertion.repository_id == '1501238350'",
      "assertion.ref == 'refs/heads/main'",
      '(${onlyFrom('deploy-live.yml')} || ${onlyFrom('deploy-preview.yml')})',
    ].join(' && ');
    late Directory stubs;

    setUp(() {
      stubs = Directory.systemTemp.createTempSync('setup_deploy_identity');
      for (final program in ['gcloud', 'gh']) {
        final stub = File('${stubs.path}/$program')
          ..writeAsStringSync(
            '#!/bin/sh\necho "$program was called" >&2\n'
            'exit 99\n',
          );
        Process.runSync('chmod', ['+x', stub.path]);
      }
    });

    tearDown(() => stubs.deleteSync(recursive: true));

    /// What [function] of the script prints for [arguments].
    String call(String function, List<String> arguments) {
      final result = Process.runSync(
        'bash',
        // The script is not `$0`: that is how it knows it is not being run.
        [
          '-c',
          r'source "$1"; shift; "$@"',
          'test',
          script,
          function,
          ...arguments,
        ],
        environment: {'PATH': '${stubs.path}:/usr/bin:/bin'},
        includeParentEnvironment: false,
      );
      expect(result.exitCode, equals(0), reason: '${result.stderr}');
      return (result.stdout as String).trim();
    }

    /// A provider as `gcloud` describes it.
    String provider({
      String? attributeCondition,
      String subject = 'assertion.sub',
      String issuerUri = 'https://token.actions.githubusercontent.com',
    }) => jsonEncode({
      'attributeCondition': attributeCondition ?? condition,
      'attributeMapping': {
        'google.subject': subject,
        'attribute.repository_id': 'assertion.repository_id',
      },
      'oidc': {'issuerUri': issuerUri},
      'state': 'ACTIVE',
    });

    group('provider_condition', () {
      test('AC-E12 admits only the two deploy workflows of the default '
          'branch of this repository', () {
        expect(call('provider_condition', ['1501238350']), equals(condition));
      });

      test('AC-E12 names only workflows that exist', () {
        final named = RegExp(r"/\.github/workflows/([^@']+)@")
            .allMatches(call('provider_condition', ['1']))
            .map((match) => match[1]);

        expect(named, hasLength(2));
        for (final workflow in named) {
          expect(File('.github/workflows/$workflow').existsSync(), isTrue);
        }
      });
    });

    group('branch_problem', () {
      test('AC-E12 trusts an unprotected default branch with one writer', () {
        expect(call('branch_problem', ['1', 'false', '0']), isEmpty);
      });

      test('AC-E12 refuses an unprotected default branch with two writers', () {
        final problem = call('branch_problem', ['2', 'false', '0']);

        expect(problem, startsWith('2 accounts can write'));
      });

      test('AC-E12 trusts a default branch that a protection rule guards', () {
        expect(call('branch_problem', ['2', 'true', '0']), isEmpty);
      });

      test('AC-E12 trusts a default branch that a ruleset guards', () {
        expect(call('branch_problem', ['2', 'false', '1']), isEmpty);
      });

      test('AC-E12 refuses when it cannot tell who can write', () {
        expect(call('branch_problem', ['0', 'false', '0']), isNotEmpty);
      });
    });

    group('provider_differences', () {
      test('AC-E12 finds none in a provider that is what the script sets', () {
        final differences = call('provider_differences', [
          provider(),
          condition,
        ]);

        expect(differences, isEmpty);
      });

      for (final (what, existing) in [
        ('condition', provider(attributeCondition: 'true')),
        ('mapping', provider(subject: 'assertion.actor')),
        ('issuer', provider(issuerUri: 'https://example.com')),
      ]) {
        test('AC-E12 shows a $what that is not the one the script sets', () {
          final differences = call('provider_differences', [
            existing,
            condition,
          ]);

          expect(differences, contains('$what now:'));
          expect(differences, contains('$what wanted:'));
        });
      }
    });
  });
}
