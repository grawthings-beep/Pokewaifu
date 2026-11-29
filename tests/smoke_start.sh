#!/usr/bin/env bash
set -euo pipefail
# A mounted workspace contains data, not necessarily the application's Python source.
export COMFYUI_DIR=/workspace/comfyui WORKSPACE_DIR=/workspace/comfyui
mkdir -p "$WORKSPACE_DIR/models"
export DOWNLOAD_MODELS=0 CUDA_PREFLIGHT=0 FIX_TORCHAUDIO_CUDA=0
export COMFYUI_ARGS=--cpu LISTEN=127.0.0.1 PORT=8188
/opt/runpod-anima-image/scripts/start.sh >/tmp/comfy-start.log 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true' EXIT
for ((i=0; i<180; i++)); do
  kill -0 "$server" 2>/dev/null || break
  if curl -fsS --max-time 3 "http://127.0.0.1:$PORT/object_info/AnimaPromptQueue" -o /tmp/node.json 2>/dev/null; then
    python3 -c 'import json; assert "AnimaPromptQueue" in json.load(open("/tmp/node.json"))'
    curl -fsS "http://127.0.0.1:$PORT/object_info/AnimaSaveQueueZip" | python3 -c 'import json,sys; assert "AnimaSaveQueueZip" in json.load(sys.stdin)'
    test "$(find "$WORKSPACE_DIR/pokewaifu-user/default/workflows" -name '*.app.json' | wc -l)" -eq 1
    echo "ComfyUI served both batch nodes with an empty workspace and no model downloads."
    exit 0
  fi
  sleep 1
done
cat /tmp/comfy-start.log >&2
exit 1
