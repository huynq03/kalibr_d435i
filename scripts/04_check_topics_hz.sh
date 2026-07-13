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

docker_cmd ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME" || {
  echo "[FAIL] Container is not running. Run ./scripts/01_run_container.sh first" >&2
  exit 1
}

docker_cmd exec -i "$CONTAINER_NAME" bash -s <<'CONTAINER_SCRIPT'
set -eo pipefail
set +u
source /opt/ros/noetic/setup.bash
source /root/catkin_ws/devel/setup.bash
set -u

check_topic_exists() {
  local topic="$1"
  if rostopic list | grep -qx "$topic"; then
    echo "[PASS] Topic exists: $topic"
  else
    echo "[FAIL] Missing topic: $topic" >&2
    return 1
  fi
}

parse_rate() {
  awk '/average rate/ {print $3; exit}'
}

check_hz() {
  local topic="$1"
  local expect="$2"
  local tolerance="$3"
  echo "[INFO] Checking hz: $topic, expected around $expect Hz"
  local output
  output="$(timeout 10 rostopic hz "$topic" 2>&1 || true)"
  printf "%s\n" "$output"
  local rate
  rate="$(printf "%s\n" "$output" | parse_rate || true)"
  if [ -z "$rate" ]; then
    echo "[WARN] Could not parse average rate for $topic. Read output above."
    return 0
  fi
  awk -v r="$rate" -v e="$expect" -v t="$tolerance" -v topic="$topic" '
    BEGIN {
      low=e-t; high=e+t;
      if (r >= low && r <= high) {
        printf("[PASS] %s average rate %.3f Hz is within %.3f..%.3f Hz\n", topic, r, low, high);
        exit 0;
      }
      printf("[WARN] %s average rate %.3f Hz is outside %.3f..%.3f Hz\n", topic, r, low, high);
      exit 0;
    }'
}

echo "[INFO] Camera topics:"
rostopic list | grep -E "/camera/(infra1|infra2|imu)" || true

check_topic_exists /camera/infra1/image_rect_raw
check_topic_exists /camera/infra2/image_rect_raw
check_topic_exists /camera/imu

check_hz /camera/infra1/image_rect_raw 30 5
check_hz /camera/infra2/image_rect_raw 30 5
check_hz /camera/imu 400 80

echo "[PASS] Topic/hz check completed. If warnings appear, inspect the printed rostopic hz output."
CONTAINER_SCRIPT
