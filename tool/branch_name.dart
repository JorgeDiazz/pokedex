// Branch name standard of the project (G-P10).
//
// A branch is `type/short_description`: one of the commit types and a
// snake_case description of three words at most. `tool/check.sh` checks the
// current branch against the default one:
//
//     dart run tool/branch_name.dart chore/ai_harness main

import 'dart:io';

import 'commit_messages.dart';

/// The most words a description may have.
const maxWords = 3;

final _name = RegExp(
  '^(?:${commitTypes.join('|')})/'
  '[a-z][a-z0-9]*(?:_[a-z0-9]+){0,${maxWords - 1}}\$',
);

/// Why [branch] breaks the standard, or `null` when it follows it.
///
/// The [defaultBranch] is exempt, and so is a detached HEAD, which has no
/// name: that is what CI checks out for a pull request.
String? problemOf(String branch, {required String defaultBranch}) =>
    branch.isEmpty || branch == defaultBranch || _name.hasMatch(branch)
    ? null
    : '"$branch" is not "type/short_description", with one of the types '
          '${commitTypes.join(', ')} and a snake_case description of '
          '$maxWords words at most';

void main(List<String> arguments) {
  final [branch, defaultBranch] = arguments;
  final problem = problemOf(branch, defaultBranch: defaultBranch);
  if (problem == null) return;
  stdout.writeln(problem);
  exitCode = 1;
}
