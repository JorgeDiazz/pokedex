// Commit message standard of the project (G-P4, AC-E5).
//
// A message is a title, `type(scope): description`, a blank line and a list
// of bullets that start with a past-tense verb. Nothing else: no prose and
// no trailers. Of an update that Dependabot wrote only the title is checked.
// `tool/check.sh` checks the commits that are not on the default branch yet:
//
//     dart run tool/commit_messages.dart origin/main

import 'dart:io';

/// The types a title may start with.
const commitTypes = [
  'build',
  'chore',
  'ci',
  'docs',
  'feat',
  'fix',
  'perf',
  'refactor',
  'revert',
  'style',
  'test',
];

/// The verbs a bullet of the body may start with.
const bulletVerbs = [
  'Added',
  'Changed',
  'Deprecated',
  'Fixed',
  'Migrated',
  'Refactored',
  'Removed',
  'Updated',
];

/// The longest title, in characters.
const maxTitleLength = 72;

final _title = RegExp(
  '^(?:${commitTypes.join('|')})(?:\\([a-z][a-z0-9_]*\\))?: (.+)\$',
);
final _bullet = RegExp('^\\* (?:${bulletVerbs.join('|')}) \\S');
final _trailer = RegExp(r'^[A-Za-z][A-Za-z-]*: \S');
final _dependencyFile = RegExp(
  r'^(?:(?:.*/)?pubspec\.(?:yaml|lock)|\.github/workflows/[^/]+)$',
);

/// Whether a commit by [author] that touches [files] is an update that
/// Dependabot wrote.
///
/// Dependabot writes the body of its messages and nothing configures it, so
/// only the title of such a commit can follow the standard. The name of an
/// author proves nothing: that is why the commit may touch only what
/// Dependabot updates, the pubspec and lock files and the workflows.
bool isDependabotUpdate({
  required String author,
  required Iterable<String> files,
}) => author == 'dependabot[bot]' && files.every(_dependencyFile.hasMatch);

/// Why [message] breaks the standard, or nothing when it follows it.
///
/// With [titleOnly] the body is not looked at.
List<String> problemsOf(String message, {bool titleOnly = false}) {
  final [title, ...rest] = message.trimRight().split('\n');
  final body = rest.where((line) => line.trim().isNotEmpty);
  final description = _title.firstMatch(title)?.group(1);
  return [
    if (description == null)
      'the title is not "type(scope): description", with one of the types '
          '${commitTypes.join(', ')} and an optional snake_case scope'
    else if (!description.startsWith(RegExp('[a-z]')))
      'the description starts with a capital',
    if (title.length > maxTitleLength)
      'the title has ${title.length} characters, the limit is $maxTitleLength',
    if (title.endsWith('.')) 'the title ends with a period',
    if (!titleOnly) ...[
      if (body.isEmpty)
        'the body is missing'
      else if (rest.first.trim().isNotEmpty)
        'no blank line after the title',
      for (final line in body)
        if (_trailer.hasMatch(line))
          '"$line" is a trailer'
        else if (!line.startsWith('* '))
          '"$line" is not a bullet'
        else if (!_bullet.hasMatch(line))
          '"$line" does not start with an allowed verb',
    ],
  ];
}

String _git(List<String> arguments) =>
    (Process.runSync('git', arguments).stdout as String).trim();

/// Checks every commit between the reference in [arguments] and `HEAD`.
///
/// Merge commits are skipped: git and GitHub write their messages.
void main(List<String> arguments) {
  final commits = _git(['rev-list', '--no-merges', '${arguments.single}..HEAD'])
      .split('\n')
      .where((commit) => commit.isNotEmpty);
  for (final commit in commits) {
    final message = _git(['log', '-1', '--format=%B', commit]);
    final problems = problemsOf(
      message,
      titleOnly: isDependabotUpdate(
        author: _git(['log', '-1', '--format=%an', commit]),
        files: _git([
          'diff-tree',
          '--no-commit-id',
          '--name-only',
          '-r',
          commit,
        ]).split('\n'),
      ),
    );
    if (problems.isEmpty) continue;
    exitCode = 1;
    stdout
      ..writeln('${commit.substring(0, 7)} ${message.split('\n').first}')
      ..writeAll(problems.map((problem) => '  $problem\n'));
  }
  if (exitCode == 0) {
    stdout.writeln('${commits.length} commit messages follow the standard.');
  }
}
