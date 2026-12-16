#!/bin/bash
# Local GameMaker development build. No packaging or distribution credentials required.
set -euo pipefail
export DOTNET_TieredCompilation=0 DOTNET_ReadyToRun=0
cd "$(dirname "$0")/.."
base="/Users/Shared/GameMakerStudio2-LTS2026"
rt="${GM_RUNTIME:-$base/Cache/runtimes/runtime-2026.1.1.30}"
uf="${GM_USER:-$HOME/Library/Application Support/GameMakerStudio2-LTS2026/unknownUser_unknownUserID}"
ig="$rt/bin/igor/osx/arm64/Igor"
pt="${GM_PROJECT_TOOL:-$HOME/gmpm-lts/GMTools/gm-tools/project-tool-osx-arm64/Contents/MacOS/ProjectTool}"
cached="$PWD/.gmcache/project-tool/lib/node_modules/@gm-tools/project-tool-osx-arm64/Contents/MacOS/ProjectTool"
if [[ ! -x "$pt" && -z "${GM_PROJECT_TOOL:-}" && -x "$cached" ]]; then pt="$cached"; fi
if [[ ! -x "$ig" ]]; then echo "Set GM_RUNTIME to an installed macOS LTS 2026 arm64 runtime folder" >&2; exit 1; fi
if [[ ! -x "$pt" ]]; then echo "Set GM_PROJECT_TOOL to the full path to the GameMaker ProjectTool executable" >&2; exit 1; fi
mkdir -p .build/cache .build/tmp dist
mode="${1:-Compile}"
"$ig" -j=6 --pt="$pt" --pf="${GM_PREFABS:-$base/Prefabs}" --rp="$rt" --user="$uf" \
  --project="$PWD/Eastward-Multiplayer.yyp" --cache="$PWD/.build/cache" \
  --temp="$PWD/.build/tmp" --of="$PWD/.build/tmp/Game" --tf="$PWD/dist/NeonHarbor.zip" -- Mac "$mode"
if [[ "$mode" == Compile ]]; then
  cp .build/tmp/game.zip dist/NeonHarbor.vm.zip
fi
