#!/usr/bin/env bash
set -euo pipefail
CONTAINER_NAME="d435i_recorder"
required_topics=(/camera/infra1/image_rect_raw /camera/infra2/image_rect_raw /camera/imu)
log_error(){ echo "[ERROR] $*" >&2; }
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  log_error "Container '$CONTAINER_NAME' is not running. Start it with ./scripts/start_d435i_for_kalibr_record.sh"
  exit 1
fi
docker exec "$CONTAINER_NAME" bash -lc '
set -u
source /opt/ros/noetic/setup.bash
source /root/catkin_ws/devel/setup.bash 2>/dev/null || true
failures=0
required_topics=(/camera/infra1/image_rect_raw /camera/infra2/image_rect_raw /camera/imu)
echo "[INFO] Topics related to infra/imu/gyro/accel:"
rostopic list | grep -E "infra1|infra2|imu|gyro|accel" || true
for topic in "${required_topics[@]}"; do
  if rostopic list | grep -qx "$topic"; then
    echo "[INFO] Found required topic: $topic"
  else
    echo "[ERROR] Missing required topic: $topic" >&2
    failures=$((failures + 1))
  fi
done
for topic in "${required_topics[@]}"; do
  echo "[INFO] Checking short hz sample for: $topic"
  output="$(timeout 8s rostopic hz "$topic" 2>&1 || true)"
  printf "%s\n" "$output"
  if printf "%s\n" "$output" | grep -qi "average rate"; then
    echo "[INFO] Topic has messages: $topic"
  else
    echo "[WARN] No average rate output for $topic. Check stream before recording." >&2
  fi
done
if [ "$failures" -gt 0 ]; then exit 1; fi
'
