#!/usr/bin/env bash
# Says whether the files given are written by hand (G-P3, G-T3). Generated
# code, the schemas and test databases that drift_dev exports, golden images
# and the traceability matrix are not: for those it prints the command that
# writes them and fails. The edit hook of the agents calls it (AC-H3), and so
# can a person:
#
#   tool/editable.sh lib/app/routes.g.dart
#
# A file has many spellings: with capitals where the disk ignores them, with
# "." or ".." in the path, through a symbolic link. Each path is resolved
# and compared in lower case, so all of them get the same answer.
#
# Keep the patterns in step with generated() in tool/check.sh.

set -euo pipefail

refuse() {
  printf '%s is not edited by hand. %s\n' "$path" "$1" >&2
  exit 1
}

# The absolute path $1 as written, without ".", ".." or doubled slashes.
lexical() {
  local part result=''
  local -a parts kept=()
  IFS=/ read -r -a parts <<<"$1"
  for part in ${parts[@]+"${parts[@]}"}; do
    case "$part" in
      '' | .) ;;
      ..) ((${#kept[@]} == 0)) || unset "kept[${#kept[@]}-1]" ;;
      *) kept[${#kept[@]}]=$part ;;
    esac
  done
  for part in ${kept[@]+"${kept[@]}"}; do result+=/$part; done
  printf '%s' "${result:-/}"
}

# The absolute path $1 with its symbolic links followed: the file itself
# when it is a link, and every directory that exists. What does not exist
# yet stays as written.
physical() {
  local path=$1 rest='' target hops=0
  while [[ -L "$path" && $((hops++)) -lt 40 ]]; do
    target=$(readlink "$path")
    [[ "$target" == /* ]] || target=$(dirname "$path")/$target
    path=$target
  done
  while [[ ! -d "$path" ]]; do
    rest=/$(basename "$path")$rest
    path=$(dirname "$path")
  done
  printf '%s%s' "$(cd -P "$path" && pwd)" "$rest"
}

for path in "$@"; do
  absolute=$path
  [[ "$absolute" == /* ]] || absolute=$PWD/$absolute
  for spelling in "$(lexical "$absolute")" \
    "$(lexical "$(physical "$absolute")")"; do
    case "$(tr '[:upper:]' '[:lower:]' <<<"$spelling")" in
      *.g.dart)
        refuse 'Change its source and run: dart run build_runner build --workspace'
        ;;
      *.steps.dart)
        refuse 'Change the tables and run in its package: dart run drift_dev make-migrations'
        ;;
      */drift_schemas/*.json)
        refuse 'Change the tables and run in its package: dart run drift_dev make-migrations'
        ;;
      */test/drift/*/generated/*.dart)
        refuse 'Run in its package: dart run drift_dev schema generate --data-classes --companions drift_schemas/pokedex test/drift/pokedex/generated'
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
done
