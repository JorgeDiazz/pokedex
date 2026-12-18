import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tool/review_copy.sh', () {
    String git(List<String> arguments, {String? at}) =>
        (Process.runSync('git', [
                  if (at != null) ...['-C', at],
                  ...arguments,
                ]).stdout
                as String)
            .trim();

    test('AC-H4 makes a copy that behaves like the repository and cannot '
        'write back to it', () {
      final before = git(['status', '--porcelain']);

      final result = Process.runSync('tool/review_copy.sh', []);
      final copy = (result.stdout as String).trim();

      // Checked before anything is deleted: the copy is the directory that
      // the script made, in a temporary one, and not this repository.
      expect(result.exitCode, equals(0), reason: '${result.stderr}');
      expect(copy, endsWith('/copy'));
      expect(copy, isNot(startsWith(Directory.current.path)));
      expect(File('$copy/tool/check.sh').existsSync(), isTrue);
      addTearDown(() => Directory(copy).parent.deleteSync(recursive: true));

      // The same commit and the same branch, so the branch check applies.
      expect(git(['rev-parse', 'HEAD'], at: copy), git(['rev-parse', 'HEAD']));
      expect(
        git(['branch', '--show-current'], at: copy),
        equals(git(['branch', '--show-current'])),
      );
      // The same default branch to compare the commits with.
      expect(
        git(['rev-parse', 'origin/HEAD'], at: copy),
        equals(git(['rev-parse', 'origin/main'])),
      );
      // A push from the copy goes nowhere.
      expect(
        git(['remote', 'get-url', '--push', 'origin'], at: copy),
        equals('disabled'),
      );
      expect(git(['status', '--porcelain']), equals(before));
    });

    test('AC-H4 copies a detached HEAD as detached, even on the tip of a '
        'branch', () {
      final source = Directory.systemTemp.createTempSync('review_copy_test');
      addTearDown(() => source.deleteSync(recursive: true));
      Directory('${source.path}/tool').createSync();
      File('tool/review_copy.sh').copySync('${source.path}/tool/copy.sh');
      for (final arguments in [
        ['init', '--quiet', '--initial-branch=main'],
        ['add', '.'],
        ['-c', 'user.name=Test', '-c', 'user.email=test@example.com'] +
            ['commit', '--quiet', '--message=test: add the script'],
        ['checkout', '--quiet', '--detach'],
      ]) {
        git(arguments, at: source.path);
      }

      final result = Process.runSync('${source.path}/tool/copy.sh', []);
      final copy = (result.stdout as String).trim();

      expect(result.exitCode, equals(0), reason: '${result.stderr}');
      expect(copy, endsWith('/copy'));
      addTearDown(() => Directory(copy).parent.deleteSync(recursive: true));
      expect(git(['branch', '--show-current'], at: copy), isEmpty);
      expect(
        git(['rev-parse', 'HEAD'], at: copy),
        equals(git(['rev-parse', 'HEAD'], at: source.path)),
      );
    });

    test('AC-H4 refuses a push from the copy to the path of its source', () {
      final source = Directory.systemTemp.createTempSync('review_copy_test');
      addTearDown(() => source.deleteSync(recursive: true));
      Directory('${source.path}/tool').createSync();
      File('tool/review_copy.sh').copySync('${source.path}/tool/copy.sh');
      for (final arguments in [
        ['init', '--quiet', '--initial-branch=main'],
        ['add', '.'],
        ['-c', 'user.name=Test', '-c', 'user.email=test@example.com'] +
            ['commit', '--quiet', '--message=test: add the script'],
      ]) {
        git(arguments, at: source.path);
      }
      // Without the templates of git, a clone has no directory of hooks.
      final result = Process.runSync(
        '${source.path}/tool/copy.sh',
        [],
        environment: {'GIT_TEMPLATE_DIR': '${source.path}/no_templates'},
      );
      final copy = (result.stdout as String).trim();
      expect(result.exitCode, equals(0), reason: '${result.stderr}');
      expect(copy, endsWith('/copy'));
      addTearDown(() => Directory(copy).parent.deleteSync(recursive: true));

      final push = Process.runSync('git', [
        ...['-C', copy, 'push', '--quiet', source.path],
        'HEAD:refs/heads/from_the_copy',
      ]);

      expect(push.exitCode, isNot(equals(0)));
      expect(push.stderr, contains('This copy never pushes'));
      expect(
        git(['branch', '--list', 'from_the_copy'], at: source.path),
        isEmpty,
      );
    });
  });
}
