#!/usr/bin/env bash
set -euo pipefail
nodes="$1/custom_nodes"
mkdir -p "$nodes/PokewaifuQueue"
cp -a /opt/pokewaifu/batch/. "$nodes/PokewaifuQueue/"
# Only the batch app and its dependencies are staged in this source tree.
python3 /opt/runpod-anima-image/scripts/install_apps.py \
  --source /opt/pokewaifu --workflow-dir "$2" --custom-nodes-dir "$nodes"
