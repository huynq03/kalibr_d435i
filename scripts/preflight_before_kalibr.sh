#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
failures=0
warn(){ echo "[WARN] $*"; }
info(){ echo "[INFO] $*"; }
err(){ echo "[ERROR] $*" >&2; failures=$((failures + 1)); }
require_file(){ [ -f "$1" ] && info "Found $2: $1" || err "Missing $2: $1"; }
require_dir(){ [ -d "$1" ] && info "Found $2: $1" || err "Missing $2: $1"; }
require_file "$PROJECT_ROOT/config/april_6x6.yaml" "root AprilGrid config"
require_file "$PROJECT_ROOT/src/vins-application/kalibr_d435i/april_6x6.yaml" "engcang AprilGrid config"
require_file "$PROJECT_ROOT/config/imu-params.yaml" "root IMU config"
require_file "$PROJECT_ROOT/src/vins-application/kalibr_d435i/imu-params.yaml" "engcang IMU config"
require_dir "$PROJECT_ROOT/data/bag" "bag directory"
require_dir "$PROJECT_ROOT/data/result" "result directory"
if [ -f "$PROJECT_ROOT/config/april_6x6.yaml" ]; then
  grep -qx "tagSize: 0.022" "$PROJECT_ROOT/config/april_6x6.yaml" || err "config/april_6x6.yaml tagSize is not 0.022"
  grep -qx "tagSpacing: 0.3" "$PROJECT_ROOT/config/april_6x6.yaml" || err "config/april_6x6.yaml tagSpacing is not 0.3"
fi
if [ -f "$PROJECT_ROOT/src/vins-application/kalibr_d435i/april_6x6.yaml" ]; then
  grep -qx "tagSize: 0.022" "$PROJECT_ROOT/src/vins-application/kalibr_d435i/april_6x6.yaml" || err "engcang april_6x6.yaml tagSize is not 0.022"
  grep -qx "tagSpacing: 0.3" "$PROJECT_ROOT/src/vins-application/kalibr_d435i/april_6x6.yaml" || err "engcang april_6x6.yaml tagSpacing is not 0.3"
fi
if docker image inspect d435i_ros1_recorder >/dev/null 2>&1; then
  info "Docker image exists: d435i_ros1_recorder"
else
  warn "Docker image d435i_ros1_recorder not found or Docker is not accessible. Run ./scripts/build_d435i_recorder_image.sh"
fi
if docker image inspect kalibr >/dev/null 2>&1; then
  info "Docker image exists: kalibr"
else
  warn "Docker image kalibr not found or Docker is not accessible. Build/prepare Kalibr before calibration."
fi
if [ -L "$PROJECT_ROOT/data/bag/d435i_kalibr_latest.bag" ] || [ -f "$PROJECT_ROOT/data/bag/d435i_kalibr_latest.bag" ]; then
  info "Found latest bag: $PROJECT_ROOT/data/bag/d435i_kalibr_latest.bag"
else
  warn "No data/bag/d435i_kalibr_latest.bag yet. Record a bag before running Kalibr."
fi
if [ "$failures" -gt 0 ]; then
  echo "[ERROR] Preflight failed with $failures blocking issue(s)." >&2
  exit 1
fi
info "Preflight completed. Warnings may still need action before recording/calibration."
