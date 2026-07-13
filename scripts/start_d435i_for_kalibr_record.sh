#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
USE_EMITTER_JSON="${USE_EMITTER_JSON:-0}"
INFRA_WIDTH="${INFRA_WIDTH:-640}"
INFRA_HEIGHT="${INFRA_HEIGHT:-480}"
INFRA_FPS="${INFRA_FPS:-30}"
GYRO_FPS="${GYRO_FPS:-400}"
ACCEL_FPS="${ACCEL_FPS:-100}"
INITIAL_RESET="${INITIAL_RESET:-true}"
CONTAINER_NAME="d435i_recorder"
EMITTER_JSON_HOST="$PROJECT_ROOT/config/realsense/d435i_disable_emitter.json"
EMITTER_JSON_CONTAINER="/data/config/realsense/d435i_disable_emitter.json"
log_info(){ echo "[INFO] $*"; }
log_error(){ echo "[ERROR] $*" >&2; }
if docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  log_info "Stopping existing container: $CONTAINER_NAME"
  docker stop "$CONTAINER_NAME" >/dev/null
fi
if docker ps -a --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  log_info "Removing existing container: $CONTAINER_NAME"
  docker rm "$CONTAINER_NAME" >/dev/null
fi
if [ "$USE_EMITTER_JSON" = "1" ]; then
  if [ ! -f "$EMITTER_JSON_HOST" ] || grep -q "SAMPLE_ONLY_EXPORT_A_REAL_JSON_WITH_REALSENSE_VIEWER_BEFORE_USE" "$EMITTER_JSON_HOST"; then
    log_error "USE_EMITTER_JSON=1 but JSON is still sample/invalid. Export a real JSON from realsense-viewer or use USE_EMITTER_JSON=0."
    exit 1
  fi
fi
launch_args=(
  roslaunch realsense2_camera rs_camera.launch
  enable_color:=false
  enable_depth:=false
  enable_infra1:=true
  enable_infra2:=true
  infra_width:="$INFRA_WIDTH"
  infra_height:="$INFRA_HEIGHT"
  infra_fps:="$INFRA_FPS"
  enable_gyro:=true
  enable_accel:=true
  gyro_fps:="$GYRO_FPS"
  accel_fps:="$ACCEL_FPS"
  unite_imu_method:=linear_interpolation
  initial_reset:="$INITIAL_RESET"
)
if [ "$USE_EMITTER_JSON" = "1" ]; then
  launch_args+=(json_file_path:="$EMITTER_JSON_CONTAINER")
fi
cat <<CONFIG
D435i Kalibr record launch config:
- USE_EMITTER_JSON=$USE_EMITTER_JSON
- INFRA_WIDTH=$INFRA_WIDTH
- INFRA_HEIGHT=$INFRA_HEIGHT
- INFRA_FPS=$INFRA_FPS
- GYRO_FPS=$GYRO_FPS
- ACCEL_FPS=$ACCEL_FPS
- INITIAL_RESET=$INITIAL_RESET
- Topics expected:
  /camera/infra1/image_rect_raw
  /camera/infra2/image_rect_raw
  /camera/imu
CONFIG
log_info "Starting '$CONTAINER_NAME' in foreground. Keep this terminal open while recording."
docker run -it --rm \
  --name "$CONTAINER_NAME" \
  --net=host \
  --privileged \
  -v /dev:/dev \
  -v /run/udev:/run/udev:ro \
  -v "$PROJECT_ROOT:/data" \
  d435i_ros1_recorder \
  bash -lc "source /opt/ros/noetic/setup.bash && source /root/catkin_ws/devel/setup.bash 2>/dev/null || true; ${launch_args[*]}"
