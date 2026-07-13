#!/usr/bin/env bash
set -euo pipefail

CONTAINER_NAME="d435i_engcang"

docker_cmd() {
  if docker ps >/dev/null 2>&1; then
    docker "$@"
  else
    sudo docker "$@"
  fi
}

echo "[INFO] This launches camera test only. It does NOT record bag."
docker_cmd ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME" || { echo "[FAIL] Container is not running. Run ./scripts/01_run_container.sh first" >&2; exit 1; }

docker_cmd exec -it "$CONTAINER_NAME" bash -lc '
set -eo pipefail
set +u
source /opt/ros/noetic/setup.bash
source /root/catkin_ws/devel/setup.bash
set -u

if ! pgrep -f "roscore|rosmaster" >/dev/null 2>&1; then
  echo "[INFO] Starting roscore in background"
  roscore >/tmp/roscore_d435i.log 2>&1 &
  sleep 3
else
  echo "[INFO] roscore already running"
fi

echo "[INFO] Launching RealSense camera test. Press Ctrl+C to stop."
roslaunch realsense2_camera rs_camera.launch \
  enable_depth:=false \
  enable_color:=false \
  enable_infra1:=true \
  enable_infra2:=true \
  infra_width:=640 \
  infra_height:=480 \
  infra_fps:=30 \
  enable_gyro:=true \
  enable_accel:=true \
  gyro_fps:=400 \
  accel_fps:=250 \
  unite_imu_method:=linear_interpolation \
  initial_reset:=true \
  json_file_path:=/config/d435i_emitter_off.json
'
