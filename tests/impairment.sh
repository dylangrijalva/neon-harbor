#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
cargo build --locked --release --manifest-path server-rs/Cargo.toml
exec node tests/impairment.mjs --test
