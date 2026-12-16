#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
port="${NH_FRIENDS_PORT:-9884}"
DB_PATH=:memory: PORT="$port" bash tools/server.sh >"$log/friends-server.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .4
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Maple >"$log/Maple.log" 2>&1 &
a=$!
sleep 1.7
bash tools/play.sh "--server=127.0.0.1:$port" --probe=Juniper >"$log/Juniper.log" 2>&1 &
b=$!
wait "$a";wait "$b"
for who in Maple Juniper;do
  f="$log/$who.log"
  grep -E '^(ARRIVAL|CHAT|PARTNER|SPLIT|UPSTAIRS|REUNITED|MARKET|HARBOR|WELCOME|PLACE|TIMEOUT|ERROR)' "$f"
  while IFS= read -r shot;do cp "$shot" documentation/screenshots/;done < <(sed -n 's/^SHOT //p' "$f")
  grep -q '^PARTNER ' "$f"
  grep -q '^SPLIT [23] 1 2' "$f"
  grep -q '^UPSTAIRS 10 2' "$f"
  grep -q '^REUNITED ' "$f"
  grep -q '^MARKET 2' "$f";grep -q '^HARBOR 2' "$f"
  grep -q '^CHAT Maple ¿Café? Привет! \[nearby\]' "$f"
  grep -q '^CHAT Juniper Καλό ταξίδι! \[nearby\]' "$f"
  grep -q '^CHAT Maple Meet above the ramen shop \[session\]' "$f"
  grep -q '^CHAT Juniper Leaving the station \[session\]' "$f"
  test "$(grep -c '^CHAT .* Floor only' "$f")" -eq 1
  test "$(grep '^WELCOME' "$f" | sort -u | wc -l)" -eq 1
  if grep -E '^Protocol error|^ERROR|^TIMEOUT' "$f";then exit 1;fi
done
grep -Eq '^ARRIVAL [0-9]+ 1' "$log/Maple.log"
grep -Eq '^ARRIVAL [0-9]+ 2' "$log/Juniper.log"
