# D435i Kalibr local workflow

Project root:

```bash
cd ~/d435i_engcang_kalibr
```

AprilGrid A4 currently used:

```yaml
target_type: 'aprilgrid'
tagCols: 6
tagRows: 6
tagSize: 0.022
tagSpacing: 0.3
```

Before recording:

```bash
./scripts/build_d435i_recorder_image.sh
./scripts/debug_realsense_device.sh
./scripts/preflight_before_kalibr.sh
```

Terminal 1, start camera:

```bash
./scripts/start_d435i_for_kalibr_record.sh
```

If Y8/Y8I profile error appears, try:

```bash
INFRA_WIDTH=424 INFRA_HEIGHT=240 INFRA_FPS=30 ACCEL_FPS=100 ./scripts/start_d435i_for_kalibr_record.sh
INFRA_WIDTH=640 INFRA_HEIGHT=480 INFRA_FPS=15 ACCEL_FPS=100 ./scripts/start_d435i_for_kalibr_record.sh
```

Terminal 2, check and record manually:

```bash
./scripts/check_d435i_kalibr_topics.sh
./scripts/disable_d435i_emitter_runtime.sh
./scripts/record_d435i_kalibr_bag_manual.sh
```

Required bag topics:

```text
/camera/infra1/image_rect_raw
/camera/infra2/image_rect_raw
/camera/imu
```

Kalibr commands are only references in:

```bash
docs/kalibr_commands_reference.md
```

## Librealsense control_transfer warning

If launch prints repeated lines like:

```text
control_transfer returned error, index: 300, error: Success, number: 0
```

and this appears while stopping with Ctrl+C, it is usually a librealsense USB control warning during shutdown/reset. First check whether the required ROS topics are alive from another terminal:

```bash
./scripts/check_d435i_kalibr_topics.sh
```

If topics are missing or launch keeps spamming before streams become usable, clean runtime containers and try without initial reset:

```bash
./scripts/clean_runtime_containers.sh
INITIAL_RESET=false ./scripts/start_d435i_for_kalibr_record.sh
```

If it still fails, try lower IR profiles:

```bash
INITIAL_RESET=false INFRA_WIDTH=424 INFRA_HEIGHT=240 INFRA_FPS=30 ACCEL_FPS=100 ./scripts/start_d435i_for_kalibr_record.sh
INITIAL_RESET=false INFRA_WIDTH=640 INFRA_HEIGHT=480 INFRA_FPS=15 ACCEL_FPS=100 ./scripts/start_d435i_for_kalibr_record.sh
```
