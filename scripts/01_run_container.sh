#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="/home/huynq03/d435i_engcang_kalibr"
DATA_DIR="$PROJECT_ROOT/data"
CONFIG_DIR="$PROJECT_ROOT/config"
IMAGE_NAME="d435i-engcang-ros1"
CONTAINER_NAME="d435i_engcang"
DISPLAY_VALUE="${DISPLAY:-:0}"

info() { echo "[INFO] $*"; }
pass() { echo "[PASS] $*"; }
warn() { echo "[WARN] $*"; }

docker_cmd() {
  if docker ps >/dev/null 2>&1; then
    docker "$@"
  else
    sudo docker "$@"
  fi
}

info "Preparing clean container: $CONTAINER_NAME"
if docker_cmd ps -a --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  warn "Removing existing container: $CONTAINER_NAME"
  docker_cmd rm -f "$CONTAINER_NAME" >/dev/null
fi

if command -v xhost >/dev/null 2>&1; then
  info "Allowing local Docker X11 access with xhost +local:docker"
  xhost +local:docker >/dev/null 2>&1 || warn "xhost failed; GUI viewers may not open"
else
  warn "xhost not found; GUI viewers may not open"
fi

info "Starting container in background"
docker_cmd run -it -d \
  --name "$CONTAINER_NAME" \
  --net=host \
  --privileged \
  -e DISPLAY="$DISPLAY_VALUE" \
  -e QT_X11_NO_MITSHM=1 \
  -e LIBGL_ALWAYS_SOFTWARE=1 \
  -e MESA_GL_VERSION_OVERRIDE=3.3 \
  -v /tmp/.X11-unix:/tmp/.X11-unix \
  -v /dev:/dev \
  -v /run/udev:/run/udev:ro \
  -v "$DATA_DIR:/data" \
  -v "$CONFIG_DIR:/config" \
  "$IMAGE_NAME" \
  bash -lc 'tail -f /dev/null' >/dev/null

pass "Container is running: $CONTAINER_NAME"
info "Next: ./scripts/02_container_preflight.sh"
