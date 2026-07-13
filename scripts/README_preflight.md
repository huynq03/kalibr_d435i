# D435i Engcang Kalibr Preflight

Run from project root:

```bash
cd /home/huynq03/d435i_engcang_kalibr
```

## Order

1. Host checks, removes old container conflict if needed:

```bash
./scripts/00_host_preflight.sh
```

Expected PASS:

- project/data/config folders exist
- `/config/d435i_emitter_off.json` has `controls-laserpower = 0`
- `/config/d435i_emitter_off.json` has `controls-laserstate = off`
- Docker image `d435i-engcang-ros1` exists

2. Start container:

```bash
./scripts/01_run_container.sh
```

Expected PASS: container `d435i_engcang` is running.

3. Check inside container:

```bash
./scripts/02_container_preflight.sh
```

Expected PASS:

- `rs-enumerate-devices` sees Intel RealSense D435I
- `rospack find realsense2_camera` works
- `rqt_image_view` or `image_view` exists
- `/config/d435i_emitter_off.json` exists and has emitter off values

4. Launch camera test only, no bag recording:

```bash
./scripts/03_launch_camera_test.sh
```

Keep this terminal open.

5. In another terminal, check topics/hz:

```bash
cd /home/huynq03/d435i_engcang_kalibr
./scripts/04_check_topics_hz.sh
```

Expected PASS:

- `/camera/infra1/image_rect_raw` around 30 Hz
- `/camera/infra2/image_rect_raw` around 30 Hz
- `/camera/imu` around 400 Hz

6. Optional camera view before recording:

```bash
./scripts/05_view_camera.sh infra1
./scripts/05_view_camera.sh infra2
```

## Important

This preflight does not record bag, does not run Kalibr, does not rebuild Docker image, and does not modify `/data`.

Only record a real Kalibr bag after all preflight checks pass.

## Common Issues

### container name conflict

Run:

```bash
sudo docker rm -f d435i_engcang
./scripts/01_run_container.sh
```

### failed to set power state

Try another USB3 port/cable, unplug/replug D435i, then rerun:

```bash
./scripts/02_container_preflight.sh
./scripts/03_launch_camera_test.sh
```

### D435i not visible in rs-enumerate-devices

Check host USB:

```bash
lsusb | grep -iE 'intel|realsense|8086'
```

Then unplug/replug camera and rerun container preflight.

### no /camera/imu topic

Make sure launch includes:

```text
enable_gyro:=true
enable_accel:=true
unite_imu_method:=linear_interpolation
```

Then rerun launch and topic check.

### image_view GUI does not open

On host, allow local X11 and restart container:

```bash
xhost +local:docker
./scripts/01_run_container.sh
```

If GUI still fails, topic/hz checks are enough for preflight before recording.
