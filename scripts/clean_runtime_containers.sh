#!/usr/bin/env bash
set -euo pipefail
containers=(d435i_recorder kalibr_d435i_stereo kalibr_d435i_imu kalibr_create_target)
for c in "${containers[@]}"; do
  if docker ps -a --format '{{.Names}}' | grep -qx "$c"; then
    if docker ps --format '{{.Names}}' | grep -qx "$c"; then
      echo "[INFO] Stopping $c"
      docker stop "$c" >/dev/null
    fi
    echo "[INFO] Removing $c"
    docker rm "$c" >/dev/null
  else
    echo "[INFO] Container not found, skipping: $c"
  fi
done
echo "[INFO] Done. Images, data/bag, and data/result were not removed."
