#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
port="${NH_CONTACTS_PORT:-9897}"
DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/contacts-server.log" 2>&1 &
srv=$!
cleanup() {
  kill "$srv" 2>/dev/null || true
  for child in "${pen:-}" "${pal:-}"; do
    if [[ -n "$child" ]]; then kill "$child" 2>/dev/null || true; fi
  done
}
trap cleanup EXIT
sleep .5
kill -0 "$srv"
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Pen >"$log/Pen.log" 2>&1 &
pen=$!
sleep .8
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Pal >"$log/Pal.log" 2>&1 &
pal=$!
wait "$pen"; pen=""
wait "$pal"; pal=""
for name in Pen Pal; do
  file="$log/$name.log"
  grep -E '^(WELCOME|PHONE|NOTICE|SHOT|TIMEOUT|ERROR)' "$file"
  if grep -E '^Protocol error|^ERROR|^TIMEOUT|^CHAT ' "$file"; then exit 1; fi
  grep -q '^PHONE PRIVATE 4' "$file"
  grep -q '^PHONE DONE' "$file"
  for shot in messages contacts; do
    grep -q "^SHOT .*nh-$name-$shot.png" "$file"
  done
  while IFS= read -r img; do
    cp "$img" documentation/screenshots/
  done < <(sed -n 's/^SHOT //p' "$file")
done
grep -q '^PHONE CHOOSE new' "$log/Pen.log"
grep -q '^PHONE CHOOSE incoming' "$log/Pal.log"
grep -q '^PHONE FRIEND unread=1' "$log/Pal.log"
grep -q '^SHOT .*nh-Pen-travelers.png' "$log/Pen.log"
grep -q '^SHOT .*nh-Pal-request.png' "$log/Pal.log"
