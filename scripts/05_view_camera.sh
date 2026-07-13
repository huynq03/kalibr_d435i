#!/usr/bin/env bash
set -euo pipefail

CONTAINER_NAME="d435i_engcang"
CAMERA_TOPIC="${1:-infra1}"

docker_cmd() {
  if docker ps >/dev/null 2>&1; then
    docker "$@"
  else
    sudo docker "$@"
  fi
}

case "$CAMERA_TOPIC" in
  infra1) IMAGE_TOPIC="/camera/infra1/image_rect_raw" ;;
  infra2) IMAGE_TOPIC="/camera/infra2/image_rect_raw" ;;
  *) echo "Usage: $0 [infra1|infra2]" >&2; exit 1 ;;
esac

docker_cmd ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME" || { echo "[FAIL] Container is not running. Run ./scripts/01_run_container.sh first" >&2; exit 1; }

echo "[INFO] Opening viewer for $IMAGE_TOPIC"
docker_cmd exec -it "$CONTAINER_NAME" bash -lc "
set -eo pipefail
set +u
source /opt/ros/noetic/setup.bash
source /root/catkin_ws/devel/setup.bash
set -u
if rospack find rqt_image_view >/dev/null 2>&1; then
  echo '[INFO] Using rqt_image_view'
  rosrun rqt_image_view rqt_image_view $IMAGE_TOPIC
else
  echo '[INFO] Using image_view'
  rosrun image_view image_view image:=$IMAGE_TOPIC
fi
"
