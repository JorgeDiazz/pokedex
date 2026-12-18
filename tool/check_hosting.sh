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

set -euo pipefail

base=${1:?usage: tool/check_hosting.sh <base URL>}
base=${base%/}
failures=0

# The origin isolation the database needs to keep its data in the private file
# system of the browser. One response without it opens the other, empty store.
isolation=(
  'cross-origin-opener-policy: same-origin'
  'cross-origin-embedder-policy: require-corp'
)

# expect <path> <header>...: the path answers with each of those headers.
# A header is a pattern for a whole line, in lowercase.
expect() {
  local path=$1 headers header
  shift
  headers=$(curl --silent --show-error --fail --head "$base/$path" |
    tr -d '\r' | tr '[:upper:]' '[:lower:]') || {
    printf 'FAILED: /%s does not answer\n' "$path" >&2
    failures=$((failures + 1))
    return
  }
  for header in "$@"; do
    grep --quiet --line-regexp -- "$header" <<<"$headers" && continue
    printf 'FAILED: /%s is served without "%s"\n' "$path" "$header" >&2
    failures=$((failures + 1))
  done
}

# A deep link is answered with the app, so reloading a detail URL works, and
# the app is revalidated on every load, so a deploy shows up at once.
expect pokemon/25 \
  'content-type: text/html.*' 'cache-control: no-cache' "${isolation[@]}"

# The build lists its own files and says which names carry a content hash.
# Only those may be cached forever; the graphics engine, for one, has none.
files=$(curl --silent --show-error --fail "$base/precache_manifest.json" |
  jq --raw-output '.entries[] | "\(.urlHashed) \(.url)"')
while read -r hashed file; do
  cache='no-cache'
  [[ "$hashed" == true ]] && cache='public, max-age=31536000, immutable'
  expect "$file" "cache-control: $cache" "${isolation[@]}"
done <<<"$files"

((failures == 0)) || {
  printf '%s: %d checks failed against what firebase.json sets.\n' \
    "$base" "$failures" >&2
  exit 1
}
printf '%s serves the deep link and its %d files as configured.\n' \
  "$base" "$(wc -l <<<"$files")"
