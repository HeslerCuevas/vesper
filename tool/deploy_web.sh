#!/usr/bin/env bash
# Publishes a Flutter web build to the private web bucket with the right headers.
#
#   tool/deploy_web.sh <build-dir> <bucket> [key-prefix]
#
# Cache-Control rules (the CloudFront cache policy honors them):
#   * content-hashed files (name.<8+ hex>.ext)             public, max-age=31536000, immutable
#   * everything else                                       no-cache (revalidate with the ETag)
#   * entry points (index.html, flutter_bootstrap.js,
#     flutter.js, flutter_service_worker.js, version.json)  no-cache, uploaded last
# Flutter does not hash file names unless the build uses --web-content-hash, so today almost
# every object revalidates. Nothing here becomes unsafe if hashing is turned on later.
#
# Content types are set explicitly for .wasm, .mjs, .js, .json and .html. The CLI's guess comes
# from the runner's mime table, and a wrong type on .wasm breaks streaming compilation.
set -euo pipefail

dir="${1:?build dir}"
bucket="${2:?bucket}"
prefix="${3:-}"
prefix="${prefix#/}"
prefix="${prefix%/}"

dest="s3://${bucket}${prefix:+/${prefix}}"
immutable='public, max-age=31536000, immutable'
revalidate='no-cache'
hashed_re='\.[0-9a-f]{8,}\.[A-Za-z0-9]+$'
entry_re='^(index\.html|flutter_bootstrap\.js|flutter\.js|flutter_service_worker\.js|version\.json|precache_manifest\.json)$'

[ -f "${dir}/index.html" ] || { echo "no index.html in ${dir}" >&2; exit 1; }

content_type() {
  case "$1" in
    *.wasm) echo 'application/wasm' ;;
    *.mjs | *.js) echo 'text/javascript' ;;
    *.json) echo 'application/json' ;;
    *.html) echo 'text/html; charset=utf-8' ;;
    *) echo '' ;;
  esac
}

upload() {
  local rel="$1" cache="$2" type
  type="$(content_type "$rel")"
  local args=(--only-show-errors --cache-control "$cache")
  if [ -n "$type" ]; then args+=(--content-type "$type"); fi
  aws s3 cp "${dir}/${rel}" "${dest}/${rel}" "${args[@]}"
}

entries=()
count=0
while IFS= read -r rel; do
  base="${rel##*/}"
  if [[ "$rel" == "$base" && "$base" =~ $entry_re ]]; then
    entries+=("$rel")
  elif [[ "$base" =~ $hashed_re ]]; then
    upload "$rel" "$immutable"
    count=$((count + 1))
  else
    upload "$rel" "$revalidate"
    count=$((count + 1))
  fi
done < <(cd "$dir" && find . -type f -printf '%P\n' | LC_ALL=C sort)

# Entry points go last, so no page is live while the files it names are still missing.
# index.html is the very last object.
for rel in "${entries[@]}"; do
  [ "$rel" = 'index.html' ] && continue
  upload "$rel" "$revalidate"
  count=$((count + 1))
done
upload 'index.html' "$revalidate"
count=$((count + 1))
echo "Uploaded ${count} objects to ${dest}/"

# Remove objects the new build no longer contains. Everything is already uploaded with the same
# size, so this pass copies nothing. A production run must never touch the staging dry run.
sync_args=(--delete --size-only --only-show-errors)
if [ -z "$prefix" ]; then sync_args+=(--exclude 'staging/*'); fi
aws s3 sync "$dir" "${dest}/" "${sync_args[@]}"
