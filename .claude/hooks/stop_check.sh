#!/usr/bin/env bash
# Stop hook (AC-H3): runs the quick verification, format and analysis, when
# the agent ends a turn. If it fails, exit code 2 hands the output back to
# the agent, once: when the agent stops again Claude Code sets
# stop_hook_active, and this hook lets it stop with the failure in sight.
# It never runs tests: a red test is expected in the middle of a test-first
# cycle.

set -euo pipefail

input=$(cat)
[[ "$(jq -r '.stop_hook_active' <<<"$input")" != true ]] || exit 0

# The repository where the agent works, which may be a worktree.
root=$(git -C "$(jq -r '.cwd' <<<"$input")" rev-parse --show-toplevel \
  2>/dev/null) || exit 0
[[ -x "$root/tool/check.sh" ]] || exit 0

if ! output=$("$root/tool/check.sh" --quick 2>&1); then
  {
    echo 'tool/check.sh --quick failed. Fix it before you stop:'
    tail -n 100 <<<"$output"
  } >&2
  exit 2
fi
