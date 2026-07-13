#!/usr/bin/env bash
set -euo pipefail

CONTAINER_NAME="d435i_engcang"
EMITTER_JSON="/config/d435i_emitter_off.json"

info() { echo "[INFO] $*"; }
pass() { echo "[PASS] $*"; }
fail() { echo "[FAIL] $*" >&2; exit 1; }

docker_cmd() {
  if docker ps >/dev/null 2>&1; then
    docker "$@"
  else
    sudo docker "$@"
  fi
}

info "Checking container is running: $CONTAINER_NAME"
docker_cmd ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME" || fail "Container is not running. Run ./scripts/01_run_container.sh first"
pass "Container is running"

info "Running container preflight"
docker_cmd exec "$CONTAINER_NAME" bash -lc "
set -eo pipefail
set +u
source /opt/ros/noetic/setup.bash
source /root/catkin_ws/devel/setup.bash
set -u

echo '[INFO] Checking RealSense device'
rs-enumerate-devices | tee /tmp/rs-enumerate-devices.txt
if grep -qiE 'Intel RealSense D435I|D435I|D435i' /tmp/rs-enumerate-devices.txt; then
  echo '[PASS] Intel RealSense D435I detected'
else
  echo '[FAIL] Intel RealSense D435I not detected' >&2
  exit 1
fi

echo '[INFO] Checking realsense2_camera package'
rospack find realsense2_camera

echo '[INFO] Checking image viewer package'
if rospack find rqt_image_view >/dev/null 2>&1; then
  rospack find rqt_image_view
  echo '[PASS] rqt_image_view available'
elif rospack find image_view >/dev/null 2>&1; then
  rospack find image_view
  echo '[PASS] image_view available'
else
  echo '[WARN] No rqt_image_view or image_view package found'
fi

echo '[INFO] Checking emitter JSON: $EMITTER_JSON'
[ -f '$EMITTER_JSON' ]
grep -E '\"controls-laserpower\"[[:space:]]*:[[:space:]]\"?0\"?' '$EMITTER_JSON'
grep -E '\"controls-laserstate\"[[:space:]]*:[[:space:]]\"off\"' '$EMITTER_JSON'
echo '[PASS] Container preflight finished'
"
