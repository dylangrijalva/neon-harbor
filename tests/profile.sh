#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
export PORT="${NH_BENCH_PORT:-9885}"
DB_PATH=:memory: bash tools/server.sh >"$log/profile-server.log" 2>&1 &
server=$!
crowd='';game=''
cleanup(){ for pid in "$game" "$crowd" "$server";do if [[ -n "$pid" ]];then kill "$pid" 2>/dev/null || true;fi;done; }
trap cleanup EXIT
sleep .4
node tests/crowd.mjs >"$log/crowd.log" 2>&1 &
crowd=$!
for ((i=0;i<60;i++));do
  if grep -q '^Crowd ready' "$log/crowd.log";then break;fi
  sleep .1
done
grep -q '^Crowd ready' "$log/crowd.log"
f="$log/profile.log"
bash tools/play.sh "--server=127.0.0.1:$PORT" --probe=Benchmark >"$f" 2>&1 &
game=$!
: >"$log/memory.tsv"
while kill -0 "$game" 2>/dev/null;do
  scene=$(awk '/^BEGIN /{m=$2}/^PROFILE /{m=""}END{print m}' "$f")
  if [[ -n "$scene" ]];then
    echo "$scene $(ps -o rss= -p "$game") $(ps -o rss= -p "$server")" >>"$log/memory.tsv"
  fi
  sleep .25
done
wait "$game";game=''
grep -E '^SCALE|^PROFILE|^TIMEOUT|^ERROR' "$f"
awk '{n[$1]++;if($2>g[$1])g[$1]=$2;if($3>s[$1])s[$1]=$3} END{for(k in n) printf "%s samples=%d peakGameRSS=%.2fMiB peakServerRSS=%.2fMiB\n",k,n[k],g[k]/1024,s[k]/1024}' "$log/memory.tsv"
while IFS= read -r shot;do cp "$shot" documentation/screenshots/;done < <(sed -n 's/^SHOT //p' "$f")
grep -q '^PROFILE street .*players=16' "$f"
grep -q '^PROFILE interior .*players=1 ' "$f"
grep -q '^SCALE fullscreen .*fullscreen=1 surface=480x270 smooth=0' "$f"
grep -q '^SCALE restored .*fullscreen=0 surface=480x270 smooth=0' "$f"
