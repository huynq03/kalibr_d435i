#!/usr/bin/env bash
set -euo pipefail
CONTAINER_NAME="d435i_recorder"
log_error(){ echo "[ERROR] $*" >&2; }
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  log_error "Container '$CONTAINER_NAME' is not running. Start it first."
  exit 1
fi
docker exec -it "$CONTAINER_NAME" bash -lc '
set -u
source /opt/ros/noetic/setup.bash
source /root/catkin_ws/devel/setup.bash 2>/dev/null || true
echo "===== dynamic_reconfigure nodes ====="
rosrun dynamic_reconfigure dynparam list || true
echo "===== emitter/laser config before ====="
config="$(rosrun dynamic_reconfigure dynparam get /camera/realsense2_camera 2>/dev/null || true)"
printf "%s\n" "$config" | grep -iE "emitter|laser" || true
if ! printf "%s\n" "$config" | grep -qiE "emitter|laser"; then
  echo "[WARN] No emitter/laser dynamic_reconfigure key found. Use realsense-viewer and export a valid JSON if needed." >&2
fi
rosrun dynamic_reconfigure dynparam set /camera/realsense2_camera emitter_enabled 0 || true
rosrun dynamic_reconfigure dynparam set /camera/realsense2_camera laser_power 0 || true
rosrun dynamic_reconfigure dynparam set /camera/realsense2_camera stereo_module/emitter_enabled 0 || true
rosrun dynamic_reconfigure dynparam set /camera/realsense2_camera stereo_module/laser_power 0 || true
echo "===== emitter/laser config after ====="
rosrun dynamic_reconfigure dynparam get /camera/realsense2_camera | grep -iE "emitter|laser" || true
'
