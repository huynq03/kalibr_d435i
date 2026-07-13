#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CONTAINER_NAME="d435i_recorder"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BAG_NAME="d435i_kalibr_${TIMESTAMP}.bag"
BAG_HOST_PATH="$PROJECT_ROOT/data/bag/$BAG_NAME"
BAG_CONTAINER_PATH="/data/data/bag/$BAG_NAME"
log_info(){ echo "[INFO] $*"; }
log_error(){ echo "[ERROR] $*" >&2; }
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  log_error "Container '$CONTAINER_NAME' is not running. Start it first."
  exit 1
fi
"$SCRIPT_DIR/check_d435i_kalibr_topics.sh"
mkdir -p "$PROJECT_ROOT/data/bag"
cat <<EOF2

BAT DAU RECORD BAG CHO KALIBR D435i

Truoc khi nhan Enter:
1. Dat AprilGrid A4 6x6 co dinh, phang.
2. Dam bao target la tagSize: 0.022 va tagSpacing: 0.3.
3. Neu co the, tat IR emitter/projector.
4. Khi record, ca 2 camera IR phai nhin thay AprilGrid.
5. Di chuyen camera 2-3 phut: gan/xa, trai/phai/tren/duoi, roll/pitch/yaw, tranh motion blur.
6. Nhan Ctrl+C de dung record.

Bag se duoc luu tai: $BAG_HOST_PATH

EOF2
read -r -p "Nhan Enter de bat dau record..."
set +e
docker exec -it "$CONTAINER_NAME" bash -lc "source /opt/ros/noetic/setup.bash && source /root/catkin_ws/devel/setup.bash 2>/dev/null || true; rosbag record -O '$BAG_CONTAINER_PATH' /camera/infra1/image_rect_raw /camera/infra2/image_rect_raw /camera/imu"
record_status=$?
set -e
if [ ! -f "$BAG_HOST_PATH" ]; then
  log_error "Bag file was not created: $BAG_HOST_PATH"
  exit 1
fi
bag_size="$(stat -c%s "$BAG_HOST_PATH")"
if [ "$bag_size" -lt 1048576 ]; then
  log_error "Bag file is too small (${bag_size} bytes): $BAG_HOST_PATH"
  exit 1
fi
ln -sfn "$BAG_NAME" "$PROJECT_ROOT/data/bag/d435i_kalibr_latest.bag"
log_info "Running rosbag info. This does not run Kalibr."
docker exec "$CONTAINER_NAME" bash -lc "source /opt/ros/noetic/setup.bash && source /root/catkin_ws/devel/setup.bash 2>/dev/null || true; rosbag info '$BAG_CONTAINER_PATH'"
if [ "$record_status" -ne 0 ] && [ "$record_status" -ne 130 ] && [ "$record_status" -ne 137 ]; then
  log_error "rosbag record exited with status $record_status"
  exit "$record_status"
fi
log_info "Finished manual bag recording. Kalibr calibration was not run."
