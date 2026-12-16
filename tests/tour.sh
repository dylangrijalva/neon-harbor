#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
port="${NH_TOUR_PORT:-9877}"
DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/tour-server.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .4
kill -0 "$srv"
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Tour >"$log/tour.log" 2>&1
grep -E '^(TOUR|CHAT|PRIVATE|PLACE|SHOT)' "$log/tour.log"
grep -Eq '^PRIVATE [0-9A-Z]{6} Mango 2' "$log/tour.log"
grep -q '^CHAT Mango Lanterns at eight' "$log/tour.log"
grep -q '^TOUR DONE' "$log/tour.log"
for n in {0..7};do grep -q "^PLACE $n -1" "$log/tour.log";done
if grep -Ei '^Protocol error|^ERROR|^WebSocket connection closed' "$log/tour.log";then exit 1;fi
while IFS= read -r shot;do cp "$shot" documentation/screenshots/;done < <(sed -n 's/^SHOT //p' "$log/tour.log")
