import 'package:flutter_test/flutter_test.dart';

import '../../tool/commit_messages.dart';

void main() {
  group('problemsOf', () {
    const title = 'feat(app_ui): add the light and dark themes';
    const body = '* Added AppTheme (AC-U1)\n* Changed the app to use it';

    test('G-P4 accepts a typed title and a body of bullets', () {
      expect(problemsOf('$title\n\n$body\n'), isEmpty);
    });

    test('G-P4 accepts a title without scope', () {
      expect(problemsOf('docs: add a README stub\n\n$body'), isEmpty);
    });

    test('G-P4 accepts a title of exactly 72 characters', () {
      final longest = 'fix: ${'a' * 67}';

      expect(longest, hasLength(72));
      expect(problemsOf('$longest\n\n$body'), isEmpty);
    });

    test('G-P4 rejects a title of more than 72 characters', () {
      final problems = problemsOf('fix: ${'a' * 68}\n\n$body');

      expect(
        problems,
        equals(['the title has 73 characters, the limit is 72']),
      );
    });

    test('G-P4 rejects a title that ends with a period', () {
      final problems = problemsOf('$title.\n\n$body');

      expect(problems, equals(['the title ends with a period']));
    });

    test('G-P4 rejects a type that is not in the list', () {
      final problems = problemsOf('wip: add the themes\n\n$body');

      expect(problems, hasLength(1));
      expect(problems.single, startsWith('the title is not'));
    });

    test('G-P4 rejects a scope that is not lowercase snake_case', () {
      final problems = problemsOf('feat(App-UI): add the themes\n\n$body');

      expect(problems, hasLength(1));
      expect(problems.single, startsWith('the title is not'));
    });

    test('G-P4 rejects a description that does not start in lowercase', () {
      final problems = problemsOf('feat: Add the themes\n\n$body');

      expect(problems, equals(['the description starts with a capital']));
    });

    test('G-P4 rejects a missing body', () {
      expect(problemsOf(title), equals(['the body is missing']));
      expect(problemsOf('$title\n\n'), equals(['the body is missing']));
    });

    test('G-P4 rejects a body that no blank line separates from the title', () {
      final problems = problemsOf('$title\n$body');

      expect(problems, equals(['no blank line after the title']));
    });

    test('G-P4 rejects a prose body', () {
      final problems = problemsOf('$title\n\nBoth come from one seed color.');

      expect(
        problems,
        equals(['"Both come from one seed color." is not a bullet']),
      );
    });

    test('G-P4 rejects prose after the bullets', () {
      final problems = problemsOf('$title\n\n$body\n\nCovers: AC-U1.');

      expect(problems, equals(['"Covers: AC-U1." is a trailer']));
    });

    test('G-P4 rejects a bullet whose verb is not in the list', () {
      final problems = problemsOf('$title\n\n* Add AppTheme\n* Implemented it');

      expect(
        problems,
        equals([
          '"* Add AppTheme" does not start with an allowed verb',
          '"* Implemented it" does not start with an allowed verb',
        ]),
      );
    });

    test('AC-E5 rejects a co-author trailer', () {
      const trailer = 'Co-Authored-By: Someone <someone@example.com>';

      expect(
        problemsOf('$title\n\n$body\n\n$trailer'),
        equals(['"$trailer" is a trailer']),
      );
    });

    test('AC-E5 rejects a sign-off trailer', () {
      const trailer = 'Signed-off-by: Someone <someone@example.com>';

      expect(
        problemsOf('$title\n\n$body\n$trailer'),
        equals(['"$trailer" is a trailer']),
      );
    });

    group('of an update by Dependabot', () {
      const bump = 'build: bump drift from 2.36.0 to 2.36.1';
      const written = '''
Bumps [drift](https://github.com/simolus3/drift) from 2.36.0 to 2.36.1.
- [Release notes](https://github.com/simolus3/drift/releases)

---
updated-dependencies:
- dependency-name: drift
...

Signed-off-by: dependabot[bot] <support@github.com>''';

      test('G-P4 rejects the body that Dependabot writes', () {
        expect(problemsOf('$bump\n\n$written'), isNotEmpty);
      });

      test('G-P4 checks only the title when asked to', () {
        expect(problemsOf('$bump\n\n$written', titleOnly: true), isEmpty);
      });

      test('G-P4 still rejects a title that breaks the standard', () {
        final problems = problemsOf(
          'Bump drift from 2.36.0 to 2.36.1\n\n$written',
          titleOnly: true,
        );

        expect(problems, hasLength(1));
        expect(problems.single, startsWith('the title is not'));
      });
    });
  });

  group('isDependabotUpdate', () {
    test('G-P4 accepts Dependabot when it touches pubspec and lock files', () {
      final update = isDependabotUpdate(
        author: 'dependabot[bot]',
        files: ['pubspec.yaml', 'pubspec.lock', 'packages/app_ui/pubspec.yaml'],
      );

      expect(update, isTrue);
    });

    test('G-P4 accepts Dependabot when it touches workflow files', () {
      final update = isDependabotUpdate(
        author: 'dependabot[bot]',
        files: ['.github/workflows/ci.yml', '.github/workflows/release.yml'],
      );

      expect(update, isTrue);
    });

    test('G-P4 rejects another author on the same files', () {
      final update = isDependabotUpdate(
        author: 'Someone',
        files: ['pubspec.yaml', 'pubspec.lock'],
      );

      expect(update, isFalse);
    });

    for (final file in [
      'lib/main.dart',
      'tool/check.sh',
      '.github/dependabot.yml',
      'docs/pubspec.yaml.md',
    ]) {
      test('G-P4 rejects Dependabot when it also touches $file', () {
        final update = isDependabotUpdate(
          author: 'dependabot[bot]',
          files: ['pubspec.lock', file],
        );

        expect(update, isFalse);
      });
    }
  });
}
