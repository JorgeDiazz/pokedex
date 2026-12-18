#!/usr/bin/env bash
# The single verification command of the project (G-P1, AC-E3).
# People, agents and CI all run this same file.
#
#   tool/check.sh          everything
#   tool/check.sh --quick  only format and analysis
#
# With FVM: fvm exec tool/check.sh

set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf '\n==> %s\n' "$1"; }
fail() { printf 'FAILED: %s\n' "$1" >&2; exit 1; }

# G-P2: the project is pinned to one Flutter version.
pinned=$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)
[[ "$(flutter --version)" == *"Flutter $pinned "* ]] ||
  fail "Flutter $pinned is required, see .fvmrc"

# G-P3: generated code is versioned, so regenerating it must change nothing.
# The snapshot is taken before anything else runs: `flutter pub get` already
# regenerates the translations.
generated() {
  find lib packages -type f \
    \( -name '*.g.dart' -o -name '*.steps.dart' -o -path 'lib/l10n/gen/*' \) \
    -print0 | sort -z | xargs -0 shasum
}

if [[ "${1:-}" != --quick ]]; then
  before=$(generated)

  step 'Dependencies'
  flutter pub get --enforce-lockfile
fi

step 'Format'
dart format --output=none --set-exit-if-changed .

step 'Analysis'
flutter analyze

[[ "${1:-}" == --quick ]] && exit 0

step 'Bloc lint'
# bloc_lint skips every file whose absolute path goes through a hidden
# directory, and agent worktrees live in one. There it lints a copy.
lint_target=.
if [[ "$PWD" == */.* ]]; then
  lint_target=$(mktemp -d)
  trap 'rm -rf "$lint_target"' EXIT
  mkdir "$lint_target/.dart_tool"
  cp .dart_tool/package_config.json "$lint_target/.dart_tool/"
  cp -R analysis_options.yaml pubspec.lock lib test packages "$lint_target/"
fi
dart run bloc_tools:bloc lint "$lint_target"

step 'Generated code is up to date'
dart run build_runner build --workspace
flutter gen-l10n
[[ "$before" == "$(generated)" ]] ||
  fail 'generated code was out of date. It is regenerated now: commit it.'

step 'Tests'
test_args=(--test-randomize-ordering-seed random --reporter failures-only)
# G-T3: golden images are generated and compared only on macOS.
[[ "$(uname)" == Darwin ]] || test_args+=(--exclude-tags golden)
for package in . packages/*/; do
  (
    cd "$package"
    # A package that only declares has nothing to run; the coverage gate
    # fails it as soon as it gets a file with code and no test.
    [[ -d test ]] || exit 0
    if grep -q 'sdk: flutter' pubspec.yaml; then
      flutter test --coverage "${test_args[@]}"
    else
      dart test --coverage-path=coverage/lcov.info "${test_args[@]}"
    fi
  )
done

step 'Coverage'
dart run tool/coverage_gate.dart

step 'Traceability'
# AC-H5: every criterion of a closed block has a test or a manual entry, and
# the versioned matrix is the one that the script writes.
matrix=$(shasum docs/traceability.md 2>/dev/null || true)
dart run tool/traceability.dart || fail 'traceability'
[[ "$matrix" == "$(shasum docs/traceability.md)" ]] ||
  fail 'docs/traceability.md was out of date. It is regenerated now: commit it.'

step 'Agent instructions'
# G-H1: AGENTS.md stays short, and CLAUDE.md only imports it, so that every
# agent starts from the same text (AC-H1).
lines=$(($(wc -l <AGENTS.md)))
((lines <= 80)) || fail "AGENTS.md has $lines lines, the limit is 80"
[[ "$(<CLAUDE.md)" == '@AGENTS.md' ]] ||
  fail 'CLAUDE.md only imports AGENTS.md: write the instructions there'

step 'Commit messages'
# G-P4: the commits that are not on the default branch yet follow the commit
# standard: a typed title and a body of bullets, without trailers.
base=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD ||
  echo origin/main)
git rev-parse --verify --quiet "$base" >/dev/null ||
  fail "cannot find $base. Fetch it; CI needs the full history."
dart run tool/commit_messages.dart "$base" || fail 'commit messages'

step 'Branch name'
# G-P10: `type/short_description`. The default branch is exempt. For a pull
# request CI checks out a detached HEAD: the script takes the name of its
# branch from GITHUB_HEAD_REF.
dart run tool/branch_name.dart "$(git branch --show-current)" \
  "${base#origin/}" || fail 'branch name'

printf '\nAll checks passed.\n'
