#!/bin/bash
# Run from the finished game capture set. All paths are relative to the repo.
set -euo pipefail
cd "$(dirname "$0")/.."
for shot in Tour-line{0..7} Iris-street Doors-ramen Doors-arcade Doors-greenhouse Sol-relay Maple-upstairs; do
    cwebp -quiet -lossless -m 5 "documentation/screenshots/nh-$shot.png" \
        -o "marketing/public/assets/stills/$shot.webp"
done
ffmpeg -loglevel error -y -i audio/mu_title.ogg -codec:a libmp3lame -b:a 128k \
    -map_metadata -1 marketing/public/assets/theme.mp3
bash tools/dance-demo.sh
swift marketing/tools/make-teaser.swift
node marketing/cover.mjs
