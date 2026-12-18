#!/usr/bin/env bash
# PostToolUse hook of Edit and Write (AC-H3): formats the Dart file that was
# just edited. A file that does not parse yet is left as it is, in silence:
# the quick verification at the end of the turn reports it.

set -euo pipefail

path=$(jq -r '.tool_input.file_path // empty')
[[ "$path" == *.dart && -f "$path" ]] || exit 0
"$(dirname "$0")/../../tool/format.sh" "$path" >/dev/null 2>&1 || true
