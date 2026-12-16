#!/bin/bash
# Rebuild every game texture from code, data and the approved color table.
set -euo pipefail
cd "$(dirname "$0")/.."
python_bin="${NH_PYTHON:-.venv/bin/python}"
for master in palette streets streetside ground interface; do
  node "tools/$master.mjs"
done
for master in lofts terraces actors cast bellwake bellwake_cast details life resources; do
  "$python_bin" "tools/$master.py"
done
node --test tests/art.mjs
