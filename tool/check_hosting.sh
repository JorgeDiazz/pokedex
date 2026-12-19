#!/usr/bin/env bash
# Checks that a deployment of the web app is served the way firebase.json
# promises (0003, 0004, AC-E6). It only reads.
#
#   tool/check_hosting.sh https://pokedex-87220.web.app
#   tool/check_hosting.sh http://127.0.0.1:5002
#
# The deploy workflows run it against every deployment. The second line is the
# Hosting emulator, which serves build/web without publishing anything:
#
#   firebase emulators:start --only hosting
#
# Right after a deploy, the edge of Hosting may still answer a new file with
# the 404 of the build before it. The deploy workflows give it time:
# CHECK_HOSTING_ATTEMPTS checks in all (1 by default), CHECK_HOSTING_WAIT
# seconds apart. A site that is really broken fails every attempt.

set -euo pipefail

base=${1:?usage: tool/check_hosting.sh <base URL>}
base=${base%/}
attempts=${CHECK_HOSTING_ATTEMPTS:-1}
wait_seconds=${CHECK_HOSTING_WAIT:-10}
failures=0

ok='http/[0-9.]* 200.*'
not_found='http/[0-9.]* 404.*'

# The origin isolation the database needs to keep its data in the private file
# system of the browser. One response without it opens the other, empty store.
isolation=(
  'cross-origin-opener-policy: same-origin'
  'cross-origin-embedder-policy: require-corp'
)

# The status line and the headers of a path, in lowercase.
answer_of() {
  curl --silent --show-error --head --globoff "$base/$1" |
    tr -d '\r' | tr '[:upper:]' '[:lower:]'
}

# expect <path> <line>...: the answer of the path has each of those lines.
# A line is a pattern for the whole line.
expect() {
  local path=$1 answer line
  shift
  answer=$(answer_of "$path") || answer=''
  for line in "$@"; do
    grep --quiet --line-regexp -- "$line" <<<"$answer" && continue
    printf 'FAILED: /%s does not answer with "%s"\n' "$path" "$line" >&2
    failures=$((failures + 1))
  done
}

# check_once: runs every check once and counts the failures.
check_once() {
  failures=0
  # The root and a deep link are answered with the app, so reloading a detail
  # URL works, and the app is revalidated on every load, so the browser sees a
  # deploy on the next load. The service worker serves it once no tab runs the
  # build before it (0004).
  for page in '' pokemon/25; do
    expect "$page" "$ok" \
      'content-type: text/html.*' 'cache-control: no-cache' "${isolation[@]}"
  done

  # The service worker of the app keeps the build for offline use (0004), and
  # the browser asks for it again on every load to find a new build. A copy
  # that a cache on the way may keep for long would keep the old build in
  # place.
  expect service_worker.js "$ok" \
    'content-type: .*javascript.*' 'cache-control: no-cache' "${isolation[@]}"

  # The build lists its own files and says which names carry a content hash.
  # Only those may be cached forever; the graphics engine, for one, has none.
  files=$(curl --silent --show-error --fail --globoff \
    "$base/precache_manifest.json" |
    jq --raw-output '.entries[] | "\(.urlHashed) \(.url)"') || files=''
  if [[ -z "$files" ]]; then
    printf 'FAILED: /precache_manifest.json lists no file of the build\n' >&2
    failures=$((failures + 1))
    return
  fi
  while read -r hashed file; do
    cache='no-cache'
    [[ "$hashed" == true ]] && cache='public, max-age=31536000, immutable'
    expect "$file" "$ok" "cache-control: $cache" "${isolation[@]}"
  done <<<"$files"

  # A file that is gone is a 404 and not the app: under the name of a hashed
  # file, a browser would keep the app for a year in its place.
  missing=assets/missing.00000000.js
  expect "$missing" "$not_found"
  if grep --quiet 'cache-control: .*immutable' <<<"$(answer_of "$missing")"; then
    printf 'WARNING: the 404 of /%s is served as immutable.\n' "$missing" >&2
  fi
}

for ((attempt = 1; ; attempt++)); do
  check_once
  ((failures == 0 || attempt >= attempts)) && break
  printf 'Attempt %d of %d failed; trying again in %d seconds.\n' \
    "$attempt" "$attempts" "$wait_seconds" >&2
  sleep "$wait_seconds"
done

((failures == 0)) || {
  printf '%s: %d checks failed against what firebase.json sets.\n' \
    "$base" "$failures" >&2
  exit 1
}
printf '%s serves the app, its %d files and a 404 as configured.\n' \
  "$base" "$(wc -l <<<"$files")"
