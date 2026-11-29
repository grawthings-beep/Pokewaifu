#!/usr/bin/env bash
set -euo pipefail
is_comfyui() {
  [[ -f "$1/main.py" && -f "$1/folder_paths.py" && -f "$1/comfy/model_management.py" ]]
}
if [[ -z "${COMFYUI_DIR:-}" ]] || ! is_comfyui "$COMFYUI_DIR"; then
  COMFYUI_DIR=/opt/pokewaifu/ComfyUI
fi
is_comfyui "$COMFYUI_DIR" || { echo "ERROR: incomplete ComfyUI installation: $COMFYUI_DIR" >&2; exit 2; }
export COMFYUI_DIR
echo "Using ComfyUI: $COMFYUI_DIR"
export WORKSPACE_DIR="${WORKSPACE_DIR:-/workspace/comfyui}"
export COMFYUI_USER_DIR="${COMFYUI_USER_DIR:-$WORKSPACE_DIR/pokewaifu-user}"
export COMFYUI_WORKFLOW_DIR="${COMFYUI_WORKFLOW_DIR:-$COMFYUI_USER_DIR/default/workflows}"

# An old template or volume must not re-enable the upstream manifests or workflow installers.
unset MODEL_MANIFEST_JSON MODEL_MANIFEST_URL EXTRA_MODEL_MANIFEST_JSON EXTRA_MODEL_MANIFEST_URL
export MODEL_MANIFEST=/opt/pokewaifu/config/models.json EXTRA_MODEL_MANIFEST=/dev/null
[[ -s "$MODEL_MANIFEST" ]] || { echo "Missing Pokewaifu manifest" >&2; exit 2; }
export INSTALL_ANIMA_NODE=0 INSTALL_ANIMA_APPS=0 INSTALL_ANIMA_REGIONAL_GRAPH=0
export INSTALL_CONTROLNET_AUX=0 INSTALL_OPENPOSE_EDITOR=0 INSTALL_EASY_USE=0 INSTALL_RGTHREE=0
export RUN_DEP_CHECK=0
/opt/pokewaifu/install.sh "$COMFYUI_DIR" "$COMFYUI_WORKFLOW_DIR"
exec /opt/runpod-anima-image/scripts/base-start.sh
