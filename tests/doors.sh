#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
port="${NH_DOORS_PORT:-9880}"
DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/doors-server.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .4
kill -0 "$srv"
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Doors >"$log/doors.log" 2>&1
grep -E '^(VISIT|DOORS|TIMEOUT|COUNTER)' "$log/doors.log"
for kind in station apartment cafe ramen shop laundry arcade hidden hotel greenhouse workshop library;do
  grep -q "^VISIT $kind " "$log/doors.log"
  grep -q "^COUNTER $kind" "$log/doors.log"
done
grep -q "^DOORS DONE" "$log/doors.log"
if grep -Ei '^Protocol error|^ERROR|^WebSocket connection closed' "$log/doors.log";then exit 1;fi
while IFS= read -r shot;do cp "$shot" documentation/screenshots/;done < <(sed -n 's/^SHOT //p' "$log/doors.log")
