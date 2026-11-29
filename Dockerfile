# syntax=docker/dockerfile:1
# Tested CUDA 12.8 / Anima frontend and runtime, without downloading any weights at build time.
FROM ghcr.io/grawthings-beep/anima-image-runpod@sha256:5bda1fdebcb929f5e5ce69e6b8c16ee04b1e57ec501462dda3e0dbec809e7b6c AS runtime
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
CMD ["/opt/runpod-anima-image/scripts/start.sh"]

FROM runtime AS smoke
RUN --network=none --mount=type=tmpfs,target=/workspace \
    --mount=type=bind,source=tests/smoke_start.sh,target=/tmp/smoke_start.sh \
    bash /tmp/smoke_start.sh && touch /tmp/startup-verified

FROM runtime
COPY --from=smoke /tmp/startup-verified /opt/pokewaifu/startup-verified
