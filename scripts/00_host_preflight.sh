#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="/home/huynq03/d435i_engcang_kalibr"
DATA_DIR="$PROJECT_ROOT/data"
CONFIG_DIR="$PROJECT_ROOT/config"
EMITTER_JSON="$CONFIG_DIR/d435i_emitter_off.json"
IMAGE_NAME="d435i-engcang-ros1"
CONTAINER_NAME="d435i_engcang"

info() { echo "[INFO] $*"; }
pass() { echo "[PASS] $*"; }
warn() { echo "[WARN] $*"; }
fail() { echo "[FAIL] $*" >&2; exit 1; }

docker_cmd() {
  if docker ps >/dev/null 2>&1; then
    docker "$@"
  else
    sudo docker "$@"
  fi
}

info "Checking project folders"
[ -d "$PROJECT_ROOT" ] || fail "Missing project root: $PROJECT_ROOT"
[ -d "$DATA_DIR" ] || fail "Missing data dir: $DATA_DIR"
[ -d "$CONFIG_DIR" ] || fail "Missing config dir: $CONFIG_DIR"
pass "Project/data/config folders exist"

info "Checking emitter JSON: $EMITTER_JSON"
[ -f "$EMITTER_JSON" ] || fail "Missing emitter JSON: $EMITTER_JSON"
if grep -Eq '"controls-laserpower"[[:space:]]*:[[:space:]]"?0"?' "$EMITTER_JSON"; then
  pass "controls-laserpower = 0"
else
  fail "controls-laserpower is not 0 in $EMITTER_JSON"
fi
if grep -Eq '"controls-laserstate"[[:space:]]*:[[:space:]]"off"' "$EMITTER_JSON"; then
  pass "controls-laserstate = off"
else
  fail "controls-laserstate is not off in $EMITTER_JSON"
fi

info "Checking Docker image: $IMAGE_NAME"
if docker_cmd image inspect "$IMAGE_NAME" >/dev/null 2>&1; then
  pass "Docker image exists: $IMAGE_NAME"
else
  fail "Docker image not found: $IMAGE_NAME"
fi

info "Checking existing container: $CONTAINER_NAME"
if docker_cmd ps -a --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  warn "Container exists and will be removed before a clean preflight run: $CONTAINER_NAME"
  docker_cmd rm -f "$CONTAINER_NAME" >/dev/null
  pass "Removed old container: $CONTAINER_NAME"
else
  pass "No existing container conflict"
fi

info "Host preflight finished"
