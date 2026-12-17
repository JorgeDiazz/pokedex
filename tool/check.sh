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

if [[ "${1:-}" != --quick ]]; then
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
# G-P3: generated code is versioned, so regenerating it must change nothing.
generated() {
  find lib packages -type f \
    \( -name '*.g.dart' -o -name '*.steps.dart' -o -path 'lib/l10n/gen/*' \) \
    -print0 | sort -z | xargs -0 shasum
}
before=$(generated)
dart run build_runner build --workspace --delete-conflicting-outputs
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
    if grep -q 'sdk: flutter' pubspec.yaml; then
      flutter test --coverage "${test_args[@]}"
    else
      dart test --coverage-path=coverage/lcov.info "${test_args[@]}"
    fi
  )
done

step 'Coverage'
dart run tool/coverage_gate.dart

# ----------------------------------------------------------------------------
# TRACEABILITY (block 3, AC-H5). The script that crosses the acceptance
# criteria with the tests that name them is called here:
#
#   step 'Traceability'
#   dart run tool/traceability.dart
# ----------------------------------------------------------------------------

step 'Commit messages'
# G-P4: the commits that are not on the default branch yet follow
# Conventional Commits and carry no co-author line.
base=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD ||
  echo origin/main)
git rev-parse --verify --quiet "$base" >/dev/null ||
  fail "cannot find $base. Fetch it; CI needs the full history."
types='build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test'
conventional="^($types)(\([a-z0-9_./-]+\))?!?: [^ ].*"
bad=0
for commit in $(git rev-list --no-merges "$base..HEAD"); do
  subject=$(git log -1 --format=%s "$commit")
  if ! [[ "$subject" =~ $conventional ]]; then
    echo "${commit:0:7} is not a Conventional Commit: $subject"
    bad=1
  fi
  if grep -qi '^co-authored-by:' <<<"$(git log -1 --format=%B "$commit")"; then
    echo "${commit:0:7} has a co-author line: $subject"
    bad=1
  fi
done
[[ $bad == 0 ]] || fail 'commit messages'

printf '\nAll checks passed.\n'
