#!/bin/bash
# Pair through two actual instances of the native Swift launcher. LAN is opt-in.
set -euo pipefail
cd "$(dirname "$0")/.."
log=.build/check
mkdir -p "$log"
app="${APP_PATH:-dist/Neon Harbor.app}/Contents/MacOS/NeonHarbor"
export PORT="${NH_LAUNCH_PORT:-9888}"
address=127.0.0.1:$PORT
if [[ "${1:-}" = "--lan" ]];then
  "$app" --smoke --smoke-lan --probe=Sol >"$log/app-host.log" 2>&1 &
else
  "$app" --smoke --probe=Sol >"$log/app-host.log" 2>&1 &
fi
a=$!
trap 'kill "$a" 2>/dev/null || true' EXIT
for ((i=0;i<100;i++)); do
  if grep -q '^Neon Harbor listening' "$log/app-host.log";then break;fi
  sleep .1
done
kill -0 "$a"
if [[ "${1:-}" = "--lan" ]];then
  address="$(awk '/^LAN /{print $2;exit}' "$log/app-host.log")"
  test -n "$address" && [[ "$address" != 127.* ]] || exit 1
fi
"$app" --smoke "--connect=$address" --probe=Bea >"$log/app-join.log" 2>&1 &
b=$!
wait "$b";wait "$a"
trap - EXIT
for f in "$log/app-host.log" "$log/app-join.log";do
  grep -E '^(WELCOME|PLACE|DUET|BACK|TIMEOUT|ERROR)' "$f"
  grep -q '^DUET 27 1' "$f"
done
if curl --noproxy '*' -fs "http://127.0.0.1:$PORT/health" >/dev/null;then exit 1;fi
echo 'Mac launcher host, join, shared objective and shutdown passed'
