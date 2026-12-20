#!/usr/bin/env bash
# Mutation testing of the domain, the data package and the Cubits (AC-E8,
# decision 0007). Each mutant is one change to the code; the tests of its
# target must fail on it. A whole run takes about twenty minutes, so it runs
# before a release, not in CI.
#
#   tool/mutation.sh
#
# Each target has its configuration, with its minimum score, in
# tool/mutation/<target>.xml, and mutation_test fails below it. The HTML
# report of each one lands in build/mutation/<target>/.
#
# With FVM: fvm exec tool/mutation.sh

set -euo pipefail
cd "$(dirname "$0")/.."

fail() { printf 'FAILED: %s\n' "$1" >&2; exit 1; }

targets=(domain data cubits)

# A target without its configuration would go untested: say so before
# spending minutes on the others.
for target in "${targets[@]}"; do
  [[ -f "tool/mutation/$target.xml" ]] ||
    fail "$target has no configuration: write tool/mutation/$target.xml"
done

for target in "${targets[@]}"; do
  printf '\n==> Mutation testing: %s\n' "$target"
  # The builtin rules stay, with the ones of rules.xml added. Strings without
  # interpolation are not mutated: a URL or a message changed is noise.
  dart run mutation_test --rules tool/mutation/rules.xml --builtin \
    --exclude-strings --output "build/mutation/$target" \
    "tool/mutation/$target.xml" ||
    fail "$target is under its minimum score, or mutation_test failed:
  see build/mutation/$target"
done

printf '\nEvery target reached its minimum score.\n'
