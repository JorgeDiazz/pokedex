import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/branch_name.dart';

void main() {
  group('problemOf', () {
    String? check(String branch) => problemOf(branch, defaultBranch: 'main');

    for (final branch in [
      'chore/ai_harness',
      'ci/delivery',
      'docs/visual_direction',
      'feat/app_ui',
      'feat/dark_mode_support',
      'test/e2e',
    ]) {
      test('G-P10 accepts $branch', () {
        expect(check(branch), isNull);
      });
    }

    for (final (branch, why) in [
      ('feat/web-offline', 'with hyphens'),
      ('feat/WebOffline', 'in camel case'),
      ('feat/Web_offline', 'with a capital'),
      ('feat/one_two_three_four', 'of four words'),
      ('feat/web__offline', 'with an empty word'),
      ('feat/_offline', 'that starts with an underscore'),
      ('feat/offline_', 'that ends with an underscore'),
      ('feat/3d_view', 'that starts with a digit'),
      ('feat/list/detail', 'with a second slash'),
      ('feat/', 'that is empty'),
    ]) {
      test('G-P10 rejects a description $why', () {
        expect(check(branch), contains('"$branch" is not'));
      });
    }

    for (final branch in ['feature/list', 'wip/list', 'Feat/list']) {
      test('G-P10 rejects the type of $branch', () {
        expect(check(branch), contains('"$branch" is not'));
      });
    }

    test('G-P10 rejects a branch without a type', () {
      expect(check('ai_harness'), isNotNull);
      expect(check('worktree-agent-ab89011c'), isNotNull);
    });

    test('G-P10 exempts the default branch', () {
      expect(check('main'), isNull);
      expect(problemOf('trunk', defaultBranch: 'trunk'), isNull);
      expect(problemOf('main', defaultBranch: 'trunk'), isNotNull);
    });

    test('G-P10 exempts a detached HEAD, which has no name', () {
      expect(check(''), isNull);
    });

    test('G-P10 exempts the branches that Dependabot names', () {
      expect(check('dependabot/pub/go_router-19.0.0'), isNull);
      expect(check('dependabot'), isNotNull);
    });
  });

  group('branchToCheck', () {
    test('G-P10 takes the branch of the pull request that CI builds', () {
      expect(
        branchToCheck(checkedOut: '', headRef: 'feat/Bad-Name'),
        equals('feat/Bad-Name'),
      );
    });

    test('G-P10 takes the checked out branch outside a pull request', () {
      expect(
        branchToCheck(checkedOut: 'chore/ai_harness', headRef: null),
        equals('chore/ai_harness'),
      );
      expect(branchToCheck(checkedOut: 'main', headRef: ''), equals('main'));
    });
  });

  group('tool/branch_name.dart', () {
    ProcessResult run({required String headRef}) => Process.runSync(
      'dart',
      ['run', 'tool/branch_name.dart', '', 'main'],
      environment: {'GITHUB_HEAD_REF': headRef},
    );

    test('G-P10 fails in CI on a pull request from a badly named branch', () {
      final result = run(headRef: 'feat/Bad-Name');

      expect(result.exitCode, equals(1));
      expect(result.stdout, contains('"feat/Bad-Name" is not'));
    });

    test('G-P10 passes in CI on a detached HEAD without a pull request', () {
      expect(run(headRef: '').exitCode, equals(0));
    });
  });
}
