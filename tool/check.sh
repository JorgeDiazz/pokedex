#!/usr/bin/env bash
# The single verification command of the project (G-P1, AC-E3).
# People, agents and CI all run this same file.
#
#   tool/check.sh               everything
#   tool/check.sh --quick       only format and analysis
#   tool/check.sh --goldens         only the golden tests, which need macOS
#   tool/check.sh --update-goldens  writes the golden images again, on macOS
#   tool/check.sh --no-goldens      everything but the golden tests, as on Linux
#   tool/check.sh --e2e             only the end-to-end flow, on Chrome
#   tool/check.sh --e2e <device> [--profile]
#                                   only the end-to-end flow, on a booted
#                                   simulator or emulator
#
# With FVM: fvm exec tool/check.sh

set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf '\n==> %s\n' "$1"; }
# A step that failed without stopping the ones after it.
later=''
fail() { printf 'FAILED: %s\n' "$1" >&2; exit 1; }

mode=${1:-}
case "$mode" in
  '' | --quick | --goldens | --update-goldens | --no-goldens | --e2e) ;;
  *) fail "unknown option $mode. Options: --quick, --goldens,
  --update-goldens, --no-goldens, --e2e" ;;
esac

# G-T3: the golden images are generated on macOS, and only macOS compares
# them. Everywhere else the check runs without them.
goldens=true
[[ "$(uname)" == Darwin && "$mode" != --no-goldens ]] || goldens=false

# Runs the tests tagged golden of every Flutter package, and nothing else,
# with the options given, like --update-goldens. Every package runs, so that
# one run shows every image that changed. They are not part of the coverage:
# a golden test shows that something looks the same, not that it behaves.
golden_tests() {
  local package code ran=false failed=''
  for package in . packages/*/; do
    code=0
    (
      cd "$package"
      # Only Flutter draws, and the test runner ends with 79 when nothing
      # has the tag: a package without golden tests is not a failure.
      [[ -d test ]] && grep -q 'sdk: flutter' pubspec.yaml || exit 79
      flutter test --tags golden --reporter failures-only "$@"
    ) || code=$?
    case "$code" in
      0) ran=true ;;
      79) ;;
      *) failed+=" ${package%/}" ;;
    esac
  done
  [[ -z "$failed" ]] || fail "golden tests of$failed"
  [[ "$ran" == true ]] || fail 'no golden test ran'
}

# The Chrome that runs the tests of the code only for the web: the one in
# CHROME_EXECUTABLE, which Flutter reads too, or the first one installed.
chrome_path() {
  if [[ -n "${CHROME_EXECUTABLE:-}" ]]; then
    [[ -x "$CHROME_EXECUTABLE" ]] && echo "$CHROME_EXECUTABLE"
    return
  fi
  local name mac='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
  for name in google-chrome google-chrome-stable chromium chromium-browser; do
    command -v "$name" && return
  done
  [[ -x "$mac" ]] && echo "$mac"
}

# G-P2: the project is pinned to one Flutter version.
pinned=$(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)
[[ "$(flutter --version)" == *"Flutter $pinned "* ]] ||
  fail "Flutter $pinned is required, see .fvmrc"

# G-P3: generated code is versioned, so regenerating it must change nothing.
# The snapshot is taken before anything else runs: `flutter pub get` already
# regenerates the translations. The test databases of drift count too: they
# are written from the exported schemas, and they are what the schema test
# compares the tables with (G-D4).
generated() {
  find lib packages -type f \
    \( -name '*.g.dart' -o -name '*.steps.dart' -o -path 'lib/l10n/gen/*' \
    -o -path 'packages/*/test/drift/*/generated/*' \) \
    -print0 | sort -z | xargs -0 shasum
}

if [[ "$mode" == --goldens || "$mode" == --update-goldens ]]; then
  [[ "$goldens" == true ]] ||
    fail 'the golden images are written and compared only on macOS (G-T3)'

  step 'Dependencies'
  flutter pub get --enforce-lockfile

  if [[ "$mode" == --update-goldens ]]; then
    # Both variants: the one of CI, which is versioned, and the one with
    # the fonts of the design, to look at.
    step 'Golden images'
    golden_tests --update-goldens
    printf '\nThe golden images were written. Look at each one that changed.\n'
  else
    step 'Golden tests'
    golden_tests
    printf '\nThe golden tests passed.\n'
  fi
  exit 0
fi

if [[ "$mode" == --e2e ]]; then
  # AC-E10: the end-to-end flow, against the fake API of integration_test/.
  flow=(--driver test_driver/integration_test.dart
    --target integration_test/app_test.dart)
  device=${2:-}
  if [[ -n "$device" ]]; then
    # A profile build is the smaller and the faster on an Android emulator;
    # an iOS simulator runs only debug builds.
    case "${3:-}" in
      '' | --profile) ;;
      *) fail "unknown option $3 of the flow on a device. Options: --profile" ;;
    esac

    step 'Dependencies'
    flutter pub get --enforce-lockfile

    step "End-to-end flow on $device"
    flutter drive "${flow[@]}" -d "$device" ${3:+"$3"} ||
      fail "the end-to-end flow on $device"

    printf '\nThe end-to-end flow passed.\n'
    exit 0
  fi

  # flutter drive reaches Chrome through chromedriver, which comes with
  # Chrome for Testing and must be the version of the Chrome it drives.
  command -v chromedriver >/dev/null ||
    fail 'the end-to-end flow on Chrome needs chromedriver: put the one of
  your Chrome, from Chrome for Testing, on the PATH'
  chrome=$(chrome_path) ||
    fail 'the end-to-end flow needs Chrome: install it, or set
  CHROME_EXECUTABLE to its executable'

  step 'Dependencies'
  flutter pub get --enforce-lockfile

  step 'End-to-end flow on Chrome'
  driver_log=$(mktemp)
  chromedriver --port=4444 >"$driver_log" 2>&1 &
  driver=$!
  trap 'kill "$driver" 2>/dev/null || true; rm -f "$driver_log"' EXIT
  # flutter drive does not wait for chromedriver: wait until it listens.
  until grep -q 'started successfully' "$driver_log"; do
    if ! kill -0 "$driver" 2>/dev/null; then
      grep -q 'started successfully' "$driver_log" && break
      fail "chromedriver did not start: $(cat "$driver_log")"
    fi
    sleep 0.1
  done
  CHROME_EXECUTABLE=$chrome flutter drive "${flow[@]}" -d web-server \
    --browser-name chrome || fail 'the end-to-end flow on Chrome'

  printf '\nThe end-to-end flow passed.\n'
  exit 0
fi

if [[ "$mode" != --quick ]]; then
  before=$(generated)

  step 'Dependencies'
  flutter pub get --enforce-lockfile
fi

step 'Format'
dart format --output=none --set-exit-if-changed .

step 'Analysis'
flutter analyze

[[ "$mode" == --quick ]] && exit 0

step 'Configuration files and scripts'
# G-P12: no compiler reads the workflows, the Hosting configuration or the
# scripts.
dart run tool/config_files.dart || fail 'configuration files'
for script in tool/*.sh; do
  bash -n "$script" || fail "$script does not parse"
done
# Nor the JavaScript of the web: Flutter copies the bootstrap into the build
# without reading it, and a broken one leaves the site blank. Its
# placeholders, like {{flutter_js}}, parse as blocks.
command -v node >/dev/null ||
  fail 'the JavaScript of the web is parsed with Node.js: install it'
for script in web/flutter_bootstrap.js tool/service_worker.js; do
  node --check "$script" || fail "$script does not parse"
done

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
# G-D4: the exported schema of the current version is the one that the
# tables give, and the test databases are the ones that the exported schemas
# give. The first command fails when the export differs, without writing
# over it; the second only reads the SQL of each schema, so it alone would
# not see every edit by hand.
for schemas in packages/*/drift_schemas/*/; do
  [[ -d "$schemas" ]] || continue
  database=$(basename "$schemas")
  (
    cd "${schemas%drift_schemas/*}"
    dart run drift_dev make-migrations ||
      fail "the exported schema of $database is not the one its tables give"
    dart run drift_dev schema generate --data-classes --companions \
      "drift_schemas/$database" "test/drift/$database/generated"
  )
done
flutter gen-l10n
[[ "$before" == "$(generated)" ]] ||
  fail 'generated code was out of date. It is regenerated now: commit it.'

step 'Tests'
# The coverage is measured here, always without the golden tests, so that it
# is the same on every system (G-T3).
test_args=(--test-randomize-ordering-seed random --reporter failures-only)
test_args+=(--exclude-tags golden)
# G-T9: every run also writes a report, where the skipped tests show.
reports=$PWD/build/test_reports
rm -rf "$reports"
mkdir -p "$reports"
for package in . packages/*/; do
  (
    cd "$package"
    # A package that only declares has nothing to run; the coverage gate
    # fails it as soon as it gets a file with code and no test.
    [[ -d test ]] || exit 0
    report=json:$reports/$(basename "$(pwd)").json
    if grep -q 'sdk: flutter' pubspec.yaml; then
      flutter test --coverage "${test_args[@]}" --file-reporter "$report"
    else
      dart test --coverage-path=coverage/lcov.info "${test_args[@]}" \
        --file-reporter "$report"
    fi
  )
done

step 'Tests on Chrome'
# The code that compiles only for the web, lib/**/*_web.dart, is tested on
# Chrome by the tests named after it, test/**/*_web_test.dart, whatever
# platform their @TestOn names. The run on the VM skips them, and Chrome
# measures no coverage: the gate asks each of those files for a browser test
# that imports it instead (AC-E11).
web_code=$(find lib -name '*_web.dart' | sort)
browser_tests=$(find test -name '*_web_test.dart' | sort)
if [[ -z "$web_code" ]]; then
  echo 'No code only for the web: nothing to run on Chrome.'
elif [[ -z "$browser_tests" ]]; then
  fail 'there is no test of the code only for the web to run on Chrome:
  name it test/**/*_web_test.dart'
else
  chrome=$(chrome_path) ||
    fail 'the tests of the code only for the web need Chrome: install it,
  or set CHROME_EXECUTABLE to its executable'
  # One path per word: test files have no spaces in their names.
  # shellcheck disable=SC2086
  CHROME_EXECUTABLE=$chrome flutter test --platform chrome "${test_args[@]}" \
    --file-reporter "json:$reports/chrome.json" $browser_tests
fi

step 'Skipped tests'
# G-T9: a skipped test passes without testing anything, on the VM and on
# Chrome alike.
dart run tool/skipped_tests.dart "$reports"/*.json || fail 'skipped tests'

if [[ "$goldens" == true ]]; then
  step 'Golden tests'
  golden_tests
fi

step 'Coverage'
dart run tool/coverage_gate.dart

step 'Traceability'
# AC-H5: every closed block has evidence of each of its criteria, and the
# versioned matrix is the one that the script would write. The step writes
# nothing, and when it fails the steps after it still run: a matrix that is
# regenerated in the last commit of a branch must not hide what follows.
dart run tool/traceability.dart --check || later='traceability'

step 'Agent instructions'
# G-H1: AGENTS.md stays short, and CLAUDE.md only imports it, so that every
# agent starts from the same text (AC-H1).
dart run tool/agent_instructions.dart || fail 'agent instructions'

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

[[ -z "$later" ]] || fail "$later"

printf '\nAll checks passed.\n'
