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
  });
}
