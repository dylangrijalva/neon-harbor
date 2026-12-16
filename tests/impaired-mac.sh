#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
log=.build/check
mkdir -p "$log"
DB_PATH=:memory: PORT=9891 bash tools/server.sh >"$log/loss-server.log" 2>&1 &
srv=$!
node tests/impairment.mjs --port 9892 --upstream ws://127.0.0.1:9891/ws >"$log/loss-proxy.log" 2>&1 &
proxy=$!
trap 'kill "$srv" "$proxy" 2>/dev/null || true' EXIT
sleep .5
bash tools/play.sh --server=127.0.0.1:9892 --probe=Iris >"$log/loss-Iris.log" 2>&1 &
a=$!
sleep .25
bash tools/play.sh --server=127.0.0.1:9892 --probe=Wren >"$log/loss-Wren.log" 2>&1 &
b=$!
wait "$a";wait "$b"
kill "$proxy";wait "$proxy" || true
cat "$log/loss-proxy.log"
for who in Iris Wren;do
 f="$log/loss-$who.log"
 grep -E '^SAMPLE 15 |^WELCOME |^RESULT |^BUBBLE |^EMOTE |^LOSS |^RECOVER |^PLACE |^MOTION ' "$f"
 grep -q '^RESULT phase=9' "$f";grep -q '^EMOTE ' "$f";grep -q '^MOTION ' "$f";grep -q '^BUBBLE ' "$f"
done
grep -q '^RECOVER ' "$log/loss-Iris.log"
test "$(sed -n 's/^RECOVER //p' "$log/loss-Iris.log")" = "$(sed -n 's/^LOSS //p' "$log/loss-Iris.log")"
