#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
docker run --rm --net=host --privileged \
  -v /dev:/dev \
  -v /run/udev:/run/udev:ro \
  -v "$PROJECT_ROOT:/data" \
  d435i_ros1_recorder bash -lc '
source /opt/ros/noetic/setup.bash
source /root/catkin_ws/devel/setup.bash 2>/dev/null || true
echo "===== USB devices ====="
lsusb | grep -iE "intel|realsense|8086" || true
echo "===== RealSense device summary ====="
rs-enumerate-devices | grep -iE "Name|Serial|Firmware|Recommended|USB|Product" || true
echo "===== RealSense stream profiles containing Infrared/Motion ====="
rs-enumerate-devices | grep -iE "Infrared|Gyro|Accel|Format|FPS|Width|Height|Y8|Y8I" || true
'
