#!/bin/bash
# After building both binaries, use a disposable host and the real client.
set -euo pipefail
cd "$(dirname "$0")/.."
log="$PWD/.build/check/bellwake"
mkdir -p "$log"
port="${NH_BELLWAKE_PORT:-9895}"
HOST=127.0.0.1 DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/host.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .5
kill -0 "$srv"
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Bellwake >"$log/client.log" 2>&1
grep -E '^(BOUT |BELLWAKE |TIMEOUT|ERROR|PLACE )' "$log/client.log"
grep -q '^BELLWAKE PASS return=1 wins=1 ' "$log/client.log"
grep -q '^ROOM rm_old_harbor_bellwake_bay' "$log/client.log"
for step in intro cue hit won miss lost; do grep -q "^BOUT $step " "$log/client.log"; done
if grep -E '^(TIMEOUT|ERROR|Invalid server response|Protocol error)' "$log/client.log"; then exit 1; fi
while IFS= read -r shot; do cp "$shot" "$log"; done < <(sed -n 's/^SHOT //p' "$log/client.log")
