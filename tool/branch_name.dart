// Branch name standard of the project (G-P10).
//
// A branch is `type/short_description`: one of the commit types and a
// snake_case description of three words at most. `tool/check.sh` checks the
// current branch against the default one:
//
//     dart run tool/branch_name.dart chore/ai_harness main
//
// For a pull request CI checks out a detached HEAD, which has no name, and
// leaves the name of the branch in GITHUB_HEAD_REF. That one is checked.

import 'dart:io';

import 'commit_messages.dart';

/// The most words a description may have.
const maxWords = 3;

final _name = RegExp(
  '^(?:${commitTypes.join('|')})/'
  '[a-z][a-z0-9]*(?:_[a-z0-9]+){0,${maxWords - 1}}\$',
);

/// The branch to check: the one of the pull request that CI builds, which
/// it names in [headRef], or else the one that is [checkedOut].
String branchToCheck({required String checkedOut, required String? headRef}) =>
    headRef == null || headRef.isEmpty ? checkedOut : headRef;

/// Why [branch] breaks the standard, or `null` when it follows it.
///
/// The [defaultBranch] is exempt, and so are a detached HEAD, which has no
/// name, and the branches that Dependabot names.
String? problemOf(String branch, {required String defaultBranch}) =>
    branch.isEmpty ||
        branch == defaultBranch ||
        branch.startsWith('dependabot/') ||
        _name.hasMatch(branch)
    ? null
    : '"$branch" is not "type/short_description", with one of the types '
          '${commitTypes.join(', ')} and a snake_case description of '
          '$maxWords words at most';

void main(List<String> arguments) {
  final [checkedOut, defaultBranch] = arguments;
  final problem = problemOf(
    branchToCheck(
      checkedOut: checkedOut,
      headRef: Platform.environment['GITHUB_HEAD_REF'],
    ),
    defaultBranch: defaultBranch,
  );
  if (problem == null) return;
  stdout.writeln(problem);
  exitCode = 1;
}
