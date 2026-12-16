#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check
stage=$(mktemp -d "$PWD/.build/smoke.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
unzip -q dist/NeonHarbor-Mac-Development.zip -d "$stage"
kit="$stage/Neon Harbor/Neon Harbor.app"
cmp dist/NeonHarbor.vm.zip "$kit/Contents/Resources/NeonHarbor.vm.zip"
cmp server-rs/target/release/harbor-server "$kit/Contents/Resources/harbor-server"
codesign --verify --strict --deep "$kit"
test -x "$kit/Contents/MacOS/NeonHarbor"
env -i HOME="$HOME" USER="$USER" TMPDIR="${TMPDIR:-/tmp}" PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
  GM_RUNTIME="${GM_RUNTIME:-/Users/Shared/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.1.1.30}" \
  APP_PATH="$kit" NH_LAUNCH_PORT=9881 bash tests/launcher.sh "$@"
echo 'Extracted native app passed'
