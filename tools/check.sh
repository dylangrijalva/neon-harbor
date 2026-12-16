#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/check
npm test
npm run test:load
bash tests/impairment.sh
bash tools/build.sh >.build/check/compile.log 2>&1 || { grep -Ei "error|warning" .build/check/compile.log || tail -30 .build/check/compile.log; exit 1; }
bash tests/handshake.sh
bash tests/mac.sh
bash tests/contacts.sh
bash tests/shuffle.sh
bash tests/friends.sh
bash tests/relay.sh
bash tests/doors.sh
bash tests/tour.sh
bash tests/weather.sh
bash tests/impaired-mac.sh
bash tests/profile.sh
.venv/bin/python tests/pixels.py
for f in Pen Pal ShuffleA ShuffleB Iris Wren Maple Juniper Sol Bea doors tour weather profile loss-Iris loss-Wren;do
  if grep -E '^ERROR|^TIMEOUT|^Protocol error|TextureLoadManager::' ".build/check/$f.log";then exit 1;fi
done
echo 'Mac and Rust verification passed'
