#!/usr/bin/env bash
# Offline test of deploy_web.sh: a fake `aws` records every call, and the cache and content
# type decision for each file is checked.  Run: bash tool/test_deploy_web.sh
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/web/assets" "$work/bin"
for f in index.html flutter_bootstrap.js flutter.js version.json flutter_service_worker.js \
  main.dart.wasm main.dart.mjs sqlite3.wasm assets/NOTICES main.dart.abcdef12.js; do
  echo x > "$work/web/$f"
done
printf '#!/usr/bin/env bash\necho "$*" >> "%s/aws.log"\n' "$work" > "$work/bin/aws"
chmod +x "$work/bin/aws"

run() { PATH="$work/bin:$PATH" bash "$here/deploy_web.sh" "$work/web" mybucket "$1" > /dev/null; }

fail=0
expect() { # expect <description> <grep -E pattern>
  if grep -Eq -- "$2" "$work/aws.log"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi
}

run staging
expect 'wasm gets application/wasm'    'cp .*sqlite3\.wasm s3://mybucket/staging/sqlite3\.wasm .*--content-type application/wasm'
expect 'mjs gets text/javascript'      'main\.dart\.mjs .*--content-type text/javascript'
expect 'hashed file is immutable'      'main\.dart\.abcdef12\.js .*max-age=31536000, immutable'
expect 'plain js revalidates'          'cp .*main\.dart\.wasm .*--cache-control no-cache'
expect 'index.html is no-cache'        'cp .*index\.html .*--cache-control no-cache'
expect 'sync deletes under the prefix' 'sync .* s3://mybucket/staging/ --delete'
if [ "$(grep -c 'cp ' "$work/aws.log")" -ne 10 ]; then echo 'FAIL expected 10 uploads'; fail=1; fi
if [ "$(grep 'cp ' "$work/aws.log" | tail -n1 | grep -c 'index\.html')" -ne 1 ]; then echo 'FAIL index.html must be uploaded last'; fail=1; fi

rm "$work/aws.log"
run ''
expect 'production sync protects staging/' "sync .* --exclude staging/\*"
expect 'production uploads to the root'    'cp .*index\.html s3://mybucket/index\.html'

exit "$fail"
