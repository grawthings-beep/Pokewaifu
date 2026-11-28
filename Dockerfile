# syntax=docker/dockerfile:1
# Tested CUDA 12.8 / Anima frontend and runtime, without downloading any weights at build time.
FROM ghcr.io/grawthings-beep/anima-image-runpod@sha256:5bda1fdebcb929f5e5ce69e6b8c16ee04b1e57ec501462dda3e0dbec809e7b6c
WORKDIR /opt/pokewaifu
COPY config/ config/
COPY workflows/ workflows/
COPY batch/ batch/
COPY LICENSE .
RUN mv /opt/runpod-anima-image/scripts/start.sh /opt/runpod-anima-image/scripts/base-start.sh \
    && ln -s /opt/runpod-anima-image/custom_nodes custom_nodes \
    && mkdir vendor \
    && ln -s /opt/runpod-anima-image/vendor/ComfyUI-ppm vendor/ComfyUI-ppm
COPY --chmod=755 scripts/install.sh ./install.sh
COPY --chmod=755 scripts/start.sh /opt/runpod-anima-image/scripts/start.sh
# Exercise the actual installer with this parent image, without a token or GPU.
RUN d="$(mktemp -d)" && ./install.sh "$d/comfy" "$d/workflows" \
    && test "$(find "$d/workflows" -name '*.app.json' | wc -l)" -eq 1 \
    && PYTHONPATH="$d/comfy/custom_nodes" python3 -c "import PokewaifuQueue as q; assert {'AnimaPromptQueue','AnimaSaveQueueZip'} <= q.NODE_CLASS_MAPPINGS.keys()" \
    && rm -rf "$d"
CMD ["/opt/runpod-anima-image/scripts/start.sh"]
