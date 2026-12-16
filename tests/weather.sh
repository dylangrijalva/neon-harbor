#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/check documentation/screenshots
log="$PWD/.build/check"
export NH_WEATHER_PORT="${NH_WEATHER_PORT:-9879}"
# Accelerate only the calendar. Networking, tick processing and animation run at normal speed.
PORT="$NH_WEATHER_PORT" DB_PATH=:memory: CALENDAR_RATE=40 bash tools/server.sh >"$log/weather-server.log" 2>&1 &
srv=$!
trap 'kill "$srv" 2>/dev/null || true' EXIT
sleep .5
kill -0 "$srv"
bash tools/play.sh "--server=127.0.0.1:$NH_WEATHER_PORT" --probe=Skywatch >"$log/weather.log" 2>&1
grep '^SKY' "$log/weather.log"
for sky in rain heavy storm fog drizzle overcast clear wind snow;do grep -q "^SKY $sky [0-9]* 2 " "$log/weather.log";done
for q in 0 1;do grep -q "^SKY [a-z]* [0-9]* $q " "$log/weather.log";done
grep -q '^SKY DONE' "$log/weather.log"
if grep -Ei '^Protocol error|^ERROR|^WebSocket connection closed' "$log/weather.log";then exit 1;fi
while IFS= read -r shot;do cp "$shot" documentation/screenshots/;done < <(sed -n 's/^SHOT //p' "$log/weather.log")
