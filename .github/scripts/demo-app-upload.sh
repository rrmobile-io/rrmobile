#!/usr/bin/env bash
# Uploads a built example app to Appetize, as a new build of an app that is there already, so its
# public key, and with it the website's settings, stay the same.
#
#   .github/scripts/demo-app-upload.sh ios|android <zip or apk>
#
# In the environment:
#   APPETIZE_API_TOKEN    the Appetize API token
#   APPETIZE_PUBLIC_KEY   the public key of the app to update
#   NOTE                  what Appetize shows beside the build, such as the commit
#
# It prints nothing of Appetize's answer but the build's number: the answer describes the account,
# and the log of a run is public.

set -euo pipefail

fail() {
  echo "error: $*" >&2
  exit 1
}

[ $# -eq 2 ] || fail "usage: $0 ios|android <zip or apk>"
PLATFORM=$1
FILE=$2
case "$PLATFORM" in ios | android) ;; *) fail "the platform is ios or android, not $PLATFORM" ;; esac
[ -f "$FILE" ] || fail "$FILE is not here"
[ -n "${APPETIZE_API_TOKEN:-}" ] || fail "APPETIZE_API_TOKEN is not set"
[[ ${APPETIZE_PUBLIC_KEY:-} =~ ^[A-Za-z0-9_]+$ ]] || fail "APPETIZE_PUBLIC_KEY is not set, or is not a public key"

answer=$(mktemp)
trap 'rm -f "$answer"' EXIT

# The token goes to curl on its standard input, so it is not in the list of processes.
status=$(printf 'X-API-KEY: %s\n' "$APPETIZE_API_TOKEN" | curl --silent --show-error \
  --max-time 900 --output "$answer" --write-out '%{http_code}' \
  -X POST "https://api.appetize.io/v1/apps/$APPETIZE_PUBLIC_KEY" -H @- \
  -F "file=@$FILE" \
  --form-string "platform=$PLATFORM" \
  --form-string timeout=30 \
  --form-string "note=${NOTE:-}") || fail "the upload did not reach Appetize"
[ "$status" = 200 ] || fail "Appetize refused the upload, with HTTP status $status"

build=$(python3 -c 'import json, sys; print(int(json.load(sys.stdin)["versionCode"]))' <"$answer" 2>/dev/null) || build='?'
echo "Uploaded, as build $build"
