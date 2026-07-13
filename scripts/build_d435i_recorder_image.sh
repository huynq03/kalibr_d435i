#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="d435i_ros1_recorder"
log_info(){ echo "[INFO] $*"; }
log_error(){ echo "[ERROR] $*" >&2; }
cd "$PROJECT_ROOT"
log_info "Building Docker image '$IMAGE_NAME' from Dockerfile.d435i_ros1"
docker build -t "$IMAGE_NAME" -f Dockerfile.d435i_ros1 .
log_info "Checking RealSense tools inside image."
if ! docker run --rm "$IMAGE_NAME" bash -lc 'source /opt/ros/noetic/setup.bash; source /root/catkin_ws/devel/setup.bash 2>/dev/null || true; which rs-enumerate-devices; which realsense-viewer'; then
  log_error "Missing rs-enumerate-devices or realsense-viewer in $IMAGE_NAME. Check librealsense build/install."
  exit 1
fi
log_info "Image '$IMAGE_NAME' is ready."
