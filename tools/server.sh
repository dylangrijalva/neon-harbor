#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -x dist/harbor-server && ! -d server-rs ]]; then exec dist/harbor-server; fi
if [[ ! -x server-rs/target/release/harbor-server ]]; then
  export PATH="$HOME/.cargo/bin:$PATH"
  cargo build --locked --release --manifest-path server-rs/Cargo.toml
fi
exec server-rs/target/release/harbor-server
