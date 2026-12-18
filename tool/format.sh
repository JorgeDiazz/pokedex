#!/usr/bin/env bash
# Formats the Dart files given, or the whole repository without arguments.
# It is what fixes a red "Format" step of tool/check.sh, and what the edit
# hook of the agents runs on each file (AC-H3).
#
#   tool/format.sh
#   tool/format.sh lib/app/routes.dart

set -euo pipefail

if (($# == 0)); then
  cd "$(dirname "$0")/.."
  set -- .
fi
exec dart format "$@"
