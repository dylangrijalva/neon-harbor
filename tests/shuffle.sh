#!/bin/bash
# Run against a current native build. Keep demo frames outside the docs tree.
set -euo pipefail
cd "$(dirname "$0")/.."
log="$PWD/.build/check"
frames="$log/shuffle"
mkdir -p "$frames" documentation/screenshots
port="${NH_SHUFFLE_PORT:-9893}"
HOST=127.0.0.1 DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/shuffle-server.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .5
kill -0 "$srv"
bash tools/play.sh "--server=127.0.0.1:$port" --probe=ShuffleA >"$log/ShuffleA.log" 2>&1 &
a=$!
sleep .3
bash tools/play.sh "--server=127.0.0.1:$port" --probe=ShuffleB >"$log/ShuffleB.log" 2>&1 &
b=$!
wait "$a"
wait "$b"
for who in ShuffleA ShuffleB; do
    f="$log/$who.log"
    grep -E '^(SHUFFLE|WELCOME|ERROR|TIMEOUT|Protocol error)' "$f"
    if grep -Eq '^(Protocol error|ERROR|TIMEOUT)' "$f"; then exit 1; fi
    grep -q "^SHUFFLE PASS $who cancel=1" "$f"
    grep -q '^SHUFFLE DUET' "$f"
done
grep -q '^SHUFFLE SOLO local' "$log/ShuffleA.log"
grep -q '^SHUFFLE SOLO remote' "$log/ShuffleB.log"
grep -q '^SHUFFLE PHRASE .*frames=64' "$log/ShuffleA.log"
# Require each frame in the fresh capture log so old runs cannot hide a gap.
for ((n=0;n<64;n++)); do
    label=$(printf 'frame-%02d' "$n")
    shot=$(sed -n "/-ShuffleA-$label.png$/s/^SHOT //p" "$log/ShuffleA.log")
    test -s "$shot"
    cp "$shot" "$frames/$label.png"
done
for name in ShuffleA-wheel ShuffleB-dance; do
    shot=$(sed -n "/nh-$name.png$/s/^SHOT //p" "$log/${name%-*}.log")
    test -s "$shot"
    cp "$shot" documentation/screenshots/
done
echo "Shuffle passed. 64 frames at 16 fps in $frames/frame-%02d.png"
