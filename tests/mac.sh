#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
port="${NH_TEST_PORT:-9876}"
DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/server.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .5
kill -0 "$srv"
for who in Iris Wren; do
  bash tools/play.sh "--server=127.0.0.1:$port" "--probe=$who" >"$log/$who.log" 2>&1 &
  if [[ "$who" = Iris ]]; then a=$!;else b=$!;fi
  sleep .26
done
wait "$a"
wait "$b"
for who in Iris Wren; do
  file="$log/$who.log"
  grep -E '^(RESULT|EMOTE|CHAT|MOTION|BUBBLE|PLACE|LOSS|RECOVER|COLLISION|WELCOME|Protocol error|WebSocket connection closed)' "$file"
  grep -q '^MOTION ' "$file"
  grep -q '^BUBBLE ' "$file"
  grep -q '^EMOTE ' "$file"
  grep -q '^RESULT phase=9 .*audio=1 shader=1' "$file"
  if grep -E 'Protocol error|ERROR|WebSocket connection closed, error code 1002' "$file";then exit 1;fi
  while IFS= read -r shot; do cp "$shot" documentation/screenshots/; done < <(sed -n 's/^SHOT //p' "$file")
done
grep -q '^PLACE 6 3' "$log/Iris.log"
grep -q '^PLACE 3 -1' "$log/Iris.log"
grep -q '^COLLISION 176' "$log/Iris.log"
test "$(sed -n 's/^LOSS //p' "$log/Iris.log")" = "$(sed -n 's/^RECOVER //p' "$log/Iris.log")"
