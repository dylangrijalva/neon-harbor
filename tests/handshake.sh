#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check
cargo build --manifest-path server-rs/Cargo.toml --release --example handshake
server-rs/target/release/examples/handshake >.build/check/rust-handshake.log 2>&1 &
pid_server=$!
sleep .3
bash tools/play.sh --server=127.0.0.1:9882 --probe=Wire >.build/check/gml-handshake.log 2>&1 &
pid_game=$!
trap 'kill "$pid_server" "$pid_game" 2>/dev/null || true' EXIT
for ((i=0;i<100;i++)); do
  grep -q '^NOTICE .*Rust' .build/check/gml-handshake.log && break
  sleep .12
done
cat .build/check/rust-handshake.log
grep -E '^HANDSHAKE|^NOTICE' .build/check/gml-handshake.log
grep -q "^NOTICE ${EXPECT:-GameMaker and Rust negotiated v1.}" .build/check/gml-handshake.log
