#!/usr/bin/env bash
# Smoke test for a deployed web build: the isolation headers, the CSP and the wasm MIME type.
#
#   tool/check_web_headers.sh <site-url>      e.g. https://d111111abcdef8.cloudfront.net/staging
#
# CloudFront needs a moment to apply an invalidation, so each check retries.
set -euo pipefail

base="${1:?site url}"
base="${base%/}"

header() { # header <url> <name> -> value of the response header, lowercased name match
  curl -fsSIL --max-time 20 "$1" | tr -d '\r' | awk -v n="$(printf '%s' "$2" | tr 'A-Z' 'a-z')" \
    'BEGIN{FS=": "} tolower($1)==n {sub(/^[^:]*: /,""); v=$0} END{print v}'
}

expect() { # expect <label> <url> <header> <substring>
  local label="$1" url="$2" name="$3" want="$4" got=''
  for attempt in 1 2 3 4 5 6; do
    got="$(header "$url" "$name" || true)"
    if [[ "$got" == *"$want"* ]]; then echo "ok   ${label}"; return 0; fi
    sleep 10
  done
  echo "FAIL ${label}: ${name} was '${got}', expected to contain '${want}'" >&2
  return 1
}

failed=0
expect 'COOP'            "${base}/index.html" 'Cross-Origin-Opener-Policy'   'same-origin'    || failed=1
expect 'COEP'            "${base}/index.html" 'Cross-Origin-Embedder-Policy' 'credentialless' || failed=1
expect 'CSP wasm'        "${base}/index.html" 'Content-Security-Policy'       "wasm-unsafe-eval" || failed=1
expect 'index no-cache'  "${base}/index.html" 'Cache-Control'                 'no-cache'       || failed=1
expect 'wasm MIME'       "${base}/sqlite3.wasm" 'Content-Type'                'application/wasm' || failed=1
# A deep link has no object: the SPA fallback must answer with the shell, not a 403.
expect 'SPA fallback'    "${base}/astral"     'Content-Type'                 'text/html'      || failed=1
exit "$failed"
