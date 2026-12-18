// Limits of the instructions for agents (G-H1, AC-H1).
//
// `AGENTS.md` stays short, and `CLAUDE.md` only imports it, so that every
// agent starts from the same text. `tool/check.sh` checks both files:
//
//     dart run tool/agent_instructions.dart

import 'dart:convert';
import 'dart:io';

/// The most lines `AGENTS.md` may have.
const maxLines = 80;

/// Why the instructions break the rule, or nothing when they follow it.
///
/// [agents] is the content of `AGENTS.md` and [claude] that of `CLAUDE.md`.
List<String> problemsOf({required String agents, required String claude}) {
  final lines = const LineSplitter().convert(agents).length;
  return [
    if (lines > maxLines) 'AGENTS.md has $lines lines, the limit is $maxLines',
    if (claude.trim() != '@AGENTS.md')
      'CLAUDE.md only imports AGENTS.md: write the rest there',
  ];
}

void main() {
  final problems = problemsOf(
    agents: File('AGENTS.md').readAsStringSync(),
    claude: File('CLAUDE.md').readAsStringSync(),
  );
  if (problems.isEmpty) return;
  problems.forEach(stdout.writeln);
  exitCode = 1;
}
