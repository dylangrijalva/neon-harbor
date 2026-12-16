#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
rt="${GM_RUNTIME:-/Users/Shared/GameMakerStudio2-LTS2026/Cache/runtimes/runtime-2026.1.1.30}"
[[ -s dist/NeonHarbor.vm.zip ]] || bash tools/build.sh
exec "$rt/mac/YoYo Runner.app/Contents/MacOS/Mac_Runner" -game "$PWD/dist/NeonHarbor.vm.zip" "$@"
