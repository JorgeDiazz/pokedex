#!/usr/bin/env bash
# Makes a throwaway copy of the repository to seed violations in (AC-H4):
# break something there on purpose and see that tool/check.sh goes red. The
# copy is a clone in a temporary directory with the same commit, branch and
# remote references, so every check behaves as it does here, and it refuses
# to push. Nothing done in the copy reaches this repository. Prints its path.
#
#   copy=$(tool/review_copy.sh)
#   (cd "$copy" && tool/check.sh)   # green before seeding anything

set -euo pipefail
cd "$(dirname "$0")/.."

[[ -z "$(git status --porcelain)" ]] ||
  echo 'warning: the uncommitted changes are not in the copy' >&2

source=$PWD
copy=$(mktemp -d)/copy
git clone --quiet "$source" "$copy"
cd "$copy"

# Cloning a detached HEAD that sits on the tip of a branch checks out that
# branch. The copy stays detached like its source, which is what CI has.
[[ -n "$(git -C "$source" branch --show-current)" ]] ||
  git checkout --quiet --detach

# A clone takes the branches of its source for remote ones. The checks need
# the real remote: they compare the branch with origin's default branch.
default=$(git -C "$source" symbolic-ref --quiet --short \
  refs/remotes/origin/HEAD || echo origin/main)
git fetch --quiet "$source" '+refs/remotes/origin/*:refs/remotes/origin/*'
git remote set-head origin "${default#origin/}"
git remote set-url --push origin disabled

# A push by path or by URL does not go through the remote, so a hook refuses
# every push. It stops a push by mistake: --no-verify still skips it.
mkdir -p .git/hooks
printf '%s\n' '#!/bin/sh' 'echo "This copy never pushes." >&2' 'exit 1' \
  >.git/hooks/pre-push
chmod +x .git/hooks/pre-push
git config core.hooksPath "$copy/.git/hooks"

echo "$copy"
