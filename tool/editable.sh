#!/usr/bin/env bash
# Says whether the files given are written by hand (G-P3, G-T3). Generated
# code, golden images and the traceability matrix are not: for those it
# prints the command that writes them and fails. The edit hook of the agents
# calls it (AC-H3), and so can a person:
#
#   tool/editable.sh lib/app/routes.g.dart
#
# Keep the patterns in step with generated() in tool/check.sh.

set -euo pipefail

refuse() {
  printf '%s is not edited by hand. %s\n' "$path" "$1" >&2
  exit 1
}

for path in "$@"; do
  case "/${path#/}" in
    *.g.dart)
      refuse 'Change its source and run: dart run build_runner build --workspace'
      ;;
    *.steps.dart)
      refuse 'Change the tables and run in its package: dart run drift_dev make-migrations'
      ;;
    */lib/l10n/gen/*)
      refuse 'Change lib/l10n/arb/ and run: flutter gen-l10n'
      ;;
    */goldens/*.png)
      refuse 'Change the widget and run in its package, on macOS: flutter test --update-goldens --tags golden'
      ;;
    */docs/traceability.md)
      refuse 'Run: dart run tool/traceability.dart'
      ;;
  esac
done
