#!/bin/bash
# Reproducible list of source inputs, excluding run caches, local credentials and saves.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist .build
stage=$(mktemp -d "$PWD/.build/source.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
zip -q -1 -r "$stage/NeonHarbor-Source.zip" Eastward-Multiplayer.yyp Eastward-Multiplayer.resource_order \
  .gitignore .gitattributes .dockerignore .editorconfig .prettierrc.json .env.example *.md package*.json Dockerfile \
  marketing/*.mjs marketing/*.md marketing/*.sh marketing/tools marketing/public \
  'Play Neon Harbor.command' art audio data datafiles fonts objects options rooms scripts \
  server server-rs/Cargo.toml server-rs/Cargo.lock server-rs/src server-rs/examples shaders sounds sprites tilesets \
  tests tools documentation -x '*/.DS_Store' '*/__pycache__/*' '*.sqlite*'
unzip -tq "$stage/NeonHarbor-Source.zip"
mv "$stage/NeonHarbor-Source.zip" dist/
