#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
port="${NH_RELAY_PORT:-9878}"
DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/relay-server.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .5
kill -0 "$srv"
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Sol >"$log/Sol.log" 2>&1 &
a=$!
sleep .3
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Bea >"$log/Bea.log" 2>&1 &
b=$!
wait "$a"
wait "$b"
for who in Sol Bea; do
  file="$log/$who.log"
  grep -E '^(WELCOME|PLACE|NOTICE|DUET|BACK|TIMEOUT|ERROR|Protocol error)' "$file"
  grep -q '^PLACE 6 6' "$file"
  grep -q '^DUET 27 1' "$file"
  grep -q '^BACK IN STREET' "$file"
  while IFS= read -r shot; do cp "$shot" documentation/screenshots/; done < <(sed -n 's/^SHOT //p' "$file")
done
