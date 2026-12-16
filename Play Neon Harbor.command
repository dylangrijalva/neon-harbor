#!/bin/bash
# Local Mac fallback for the Swift launcher's "Play on this Mac".
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
if [[ ! -s dist/NeonHarbor.vm.zip ]]; then bash tools/build.sh; fi
mkdir -p .local
# Read only the two address keys. Never execute shell fragments in .env.
read_setting(){
  if [[ -r .env ]]; then
    awk -v k="$1" -F= '$1==k{gsub(/[^a-zA-Z0-9.:-]/,"",$2); print $2; exit}' .env
  fi
}
port="${PORT:-$(read_setting PORT)}";port="${port:-8787}"
host="${HOST:-$(read_setting HOST)}";host="${host:-127.0.0.1}"
if [[ "$host" = "0.0.0.0" ]]; then host=127.0.0.1; fi
ready(){ curl --noproxy '*' -fsS --max-time 1 "http://$host:$port/health" 2>/dev/null | grep -q '"ok":true'; }
if ! ready; then
  if [[ -d server-rs && ! -x server-rs/target/release/harbor-server ]];then
    cargo build --release --locked --manifest-path server-rs/Cargo.toml
  fi
  bash tools/server.sh >.local/server.log 2>&1 &
  srv=$!
  cleanup(){ kill "$srv" 2>/dev/null || true;wait "$srv" 2>/dev/null || true; }
  trap cleanup EXIT
  for ((i=0;i<50;i++));do
    if ready;then break;fi
    sleep .1
  done
  if ! ready || ! kill -0 "$srv";then cat .local/server.log;exit 1;fi
fi
echo "Neon Harbor is running on $host:$port. Keep this window open while playing."
bash tools/play.sh "--server=$host:$port" "$@" >.local/game.log 2>&1 || { tail -30 .local/game.log; exit 1; }
