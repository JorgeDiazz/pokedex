#!/usr/bin/env bash
# PreToolUse hook of Edit and Write (AC-H3, G-P3): blocks the hand edit of a
# file that a command writes. tool/editable.sh decides and gives the reason;
# exit code 2 is what tells Claude Code to block the edit and show it.

set -euo pipefail

path=$(jq -r '.tool_input.file_path // empty')
[[ -n "$path" ]] || exit 0
"$(dirname "$0")/../../tool/editable.sh" "$path" || exit 2
