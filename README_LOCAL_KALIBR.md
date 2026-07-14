# Kalibr cho Intel RealSense D435i

Tài liệu này mô tả workflow đầy đủ trong repository: build môi trường ROS1, kiểm tra D435i, chạy camera, ghi ROS1 bag, hiệu chuẩn stereo bằng Kalibr, hiệu chuẩn camera–IMU và đưa kết quả vào VINS-Fusion.

## 1. Kalibr hoạt động như thế nào?

Luồng dữ liệu:

    Intel RealSense D435i
      ├── infra1 -> /camera/infra1/image_rect_raw
      ├── infra2 -> /camera/infra2/image_rect_raw
      └── IMU    -> /camera/imu
                         |
                         v
                    ROS1 bag
                    /       \
       Kalibr camera      Kalibr camera-IMU
       calibration        calibration
                         |
                         v
                    VINS-Fusion

Kalibr phải chạy theo hai bước, đúng thứ tự:

1. Hiệu chuẩn hai camera IR để lấy intrinsics, distortion và baseline stereo.
2. Dùng camchain của bước 1 để hiệu chuẩn extrinsic camera-IMU và time offset.

Quy ước bắt buộc:

- Kalibr camera model: pinhole-radtan.
- VINS-Fusion camera model: PINHOLE.
- Dùng unite_imu_method:=linear_interpolation.
- Hai ảnh IR và IMU phải nằm trong cùng một bag.
- Chỉ dùng ba topic: /camera/infra1/image_rect_raw, /camera/infra2/image_rect_raw và /camera/imu.

## 2. Cấu trúc thư mục

    config/april_6x6.yaml
        Mô tả AprilGrid dùng khi calibrate.
    config/imu-params.yaml
        Noise model đầu vào cho Kalibr.
    config/realsense/d435i_disable_emitter.json
        JSON cấu hình emitter mẫu.
    scripts/build_d435i_recorder_image.sh
        Build image ROS1 + librealsense.
    scripts/start_d435i_for_kalibr_record.sh
        Chạy camera để ghi bag.
    scripts/check_d435i_kalibr_topics.sh
        Kiểm tra topic và có message.
    scripts/record_d435i_kalibr_bag_manual.sh
        Ghi bag thủ công.
    scripts/disable_d435i_emitter_runtime.sh
        Thử tắt emitter bằng dynamic_reconfigure.
    scripts/preflight_before_kalibr.sh
        Kiểm tra file, thư mục, image và bag.
    data/bag/
        Chỉ chứa các ROS1 bag ghi từ D435i.
    data/result/
        Kết quả Kalibr: YAML, TXT và PDF.
    vins_fusion_config/kalibr_config/kalibr_d435i/
        Archive kết quả Kalibr dùng cho VINS-Fusion.
    vins_fusion_config/config/realsense_d435i_kalibr_183222/
        Cấu hình VINS-Fusion đã chuyển đổi.
    docs/kalibr_commands_reference.md
        Các command Kalibr tối thiểu.
    Dockerfile.d435i_ros1
        Image ROS Noetic + librealsense + realsense2_camera.
    third_party/kalibr/
        Source Kalibr lưu trong repository.

data/bag/d435i_kalibr_latest.bag là symbolic link đến bag mới nhất do script ghi tự động tạo.

## 3. Yêu cầu

- Linux có Docker và quyền truy cập Docker.
- Intel RealSense D435i cắm qua USB3.
- X11 nếu muốn mở rqt_image_view hoặc image_view.
- AprilGrid A4 6x6 in đúng kích thước.

Kiểm tra camera trên host:

    lsusb | grep -iE 'intel|realsense|8086'

Tất cả lệnh chạy từ root repository:

    cd ~/d345i_kalibr

## 4. AprilGrid và IMU model

File config/april_6x6.yaml hiện tại:

    target_type: 'aprilgrid'
    tagCols: 6
    tagRows: 6
    tagSize: 0.022
    tagSpacing: 0.3

tagSize là cạnh tag, tính bằng mét. tagSpacing là khoảng cách giữa các tag theo tỉ lệ cạnh tag. Không thay đổi nếu target in không thay đổi.

config/imu-params.yaml mô tả IMU 400 Hz:

    rostopic: /camera/imu
    update_rate: 400.0
    accelerometer_noise_density: 0.001865
    accelerometer_random_walk: 0.0002
    gyroscope_noise_density: 0.0018685
    gyroscope_random_walk: 4.0e-06

## 5. Build image recorder

Image chính của workflow ghi bag là d435i_ros1_recorder, build từ Dockerfile.d435i_ros1. Image chứa ROS Noetic, librealsense dùng RSUSB backend và package realsense2_camera.

    ./scripts/build_d435i_recorder_image.sh

Script cũng kiểm tra rs-enumerate-devices và realsense-viewer trong image.

Kiểm tra file/image trước khi chạy:

    ./scripts/preflight_before_kalibr.sh

Lần đầu có thể cảnh báo vì chưa có bag hoặc image kalibr; cần xử lý các mục blocking trước khi calibrate.

## 6. Chạy camera và kiểm tra topic

Terminal 1:

    ./scripts/start_d435i_for_kalibr_record.sh

Mặc định:

    infra1/infra2: 640x480 @ 30 Hz
    gyro:          400 Hz
    accel:         100 Hz
    unite IMU:     linear_interpolation
    initial_reset: true
    depth/color:   disabled

Mặc định script không truyền JSON emitter vì file config/realsense/d435i_disable_emitter.json chỉ là cấu hình mẫu. Có thể thử tắt runtime ở terminal 2:

    ./scripts/disable_d435i_emitter_runtime.sh

Hoặc chỉ dùng JSON đã export hợp lệ từ realsense-viewer:

    USE_EMITTER_JSON=1 ./scripts/start_d435i_for_kalibr_record.sh

Kiểm tra topic ở terminal 2:

    ./scripts/check_d435i_kalibr_topics.sh

Ba topic bắt buộc:

    /camera/infra1/image_rect_raw
    /camera/infra2/image_rect_raw
    /camera/imu

Xem hình:

    ./scripts/05_view_camera.sh infra1
    ./scripts/05_view_camera.sh infra2

Nếu profile 640x480@30 gây lỗi Y8/Y8I, thử:

    INFRA_WIDTH=424 INFRA_HEIGHT=240 INFRA_FPS=30 ACCEL_FPS=100 ./scripts/start_d435i_for_kalibr_record.sh

    INFRA_WIDTH=640 INFRA_HEIGHT=480 INFRA_FPS=15 ACCEL_FPS=100 ./scripts/start_d435i_for_kalibr_record.sh

Nếu control_transfer returned error chỉ xuất hiện lúc Ctrl+C, đó thường là cảnh báo USB khi shutdown. Nếu topic vẫn chạy thì có thể bỏ qua. Nếu camera không lên topic:

    ./scripts/clean_runtime_containers.sh
    INITIAL_RESET=false ./scripts/start_d435i_for_kalibr_record.sh

## 7. Ghi bag

Chỉ ghi sau khi ba topic bắt buộc có message và tốc độ gần đúng. Giữ terminal camera đang chạy, mở terminal khác:

    ./scripts/record_d435i_kalibr_bag_manual.sh

Script sẽ:

1. Kiểm tra container d435i_recorder và các topic.
2. Chờ xác nhận bằng Enter.
3. Ghi đúng ba topic bằng rosbag record.
4. Lưu vào data/bag/d435i_kalibr_<timestamp>.bag.
5. Tạo/cập nhật data/bag/d435i_kalibr_latest.bag.
6. Chạy rosbag info.

Khi ghi:

- Đặt AprilGrid phẳng, cố định và để cả hai camera nhìn thấy.
- Di chuyển chậm trong khoảng 2-3 phút: gần/xa, trái/phải, trên/dưới, roll/pitch/yaw.
- Tránh rung và motion blur.
- Cần nhiều góc nhìn và khoảng cách, không chỉ giữ target đứng yên giữa ảnh.
- Nhấn Ctrl+C để dừng.

Kiểm tra bag:

    docker exec -it d435i_recorder bash -lc 'source /opt/ros/noetic/setup.bash; rosbag info /data/data/bag/d435i_kalibr_latest.bag'

Không xóa bag gốc sau khi calibration thành công.

## 8. Chạy Kalibr

Tạo thư mục output:

    mkdir -p data/result

Kalibr chạy trong Docker image tên kalibr, mount repository vào /data.

### 8.1. Hiệu chuẩn stereo

    docker run -it --rm \
      --name kalibr_d435i_stereo \
      --net=host \
      -v "$PWD:/data" \
      kalibr bash -lc '
    source /catkin_ws/devel/setup.bash
    cd /data/data/result
    rosrun kalibr kalibr_calibrate_cameras \
      --bag /data/data/bag/d435i_kalibr_latest.bag \
      --target /data/config/april_6x6.yaml \
      --models pinhole-radtan pinhole-radtan \
      --topics /camera/infra1/image_rect_raw /camera/infra2/image_rect_raw \
      --show-extraction
    '

Kết quả được lưu trong data/result/: camchain-*.yaml, results-cam-*.txt và report-cam-*.pdf.

### 8.2. Hiệu chuẩn camera-IMU

Thay <camchain-stereo.yaml> bằng camchain vừa sinh:

    docker run -it --rm \
      --name kalibr_d435i_imu \
      --net=host \
      -v "$PWD:/data" \
      kalibr bash -lc '
    source /catkin_ws/devel/setup.bash
    cd /data/data/result
    rosrun kalibr kalibr_calibrate_imu_camera \
      --bag /data/data/bag/d435i_kalibr_latest.bag \
      --cam /data/data/result/<camchain-stereo.yaml> \
      --imu /data/config/imu-params.yaml \
      --target /data/config/april_6x6.yaml \
      --show-extraction
    '

Kết quả được lưu trong data/result/: camchain-imucam-*.yaml, imu-*.yaml, results-imucam-*.txt và report-imucam-*.pdf.

Kiểm tra reprojection error, baseline, residual IMU và time offset trong results-imucam-*.txt. Không chỉ dựa vào việc command kết thúc không lỗi.

## 9. Bộ kết quả mẫu

Bộ kết quả d435i_kalibr_20260712_183222 trong data/result, tương ứng với bag cùng timestamp trong data/bag, đã được chạy thành công. Tóm tắt:

- Resolution: 640x480.
- Baseline stereo: khoảng 0.0500026 m.
- Reprojection error camera: khoảng 0.08 px mean.
- Time offset: khoảng 0.00237 s, theo t_imu = t_cam + shift.
- Camera model Kalibr: pinhole + radtan.

Archive tương ứng nằm trong vins_fusion_config/kalibr_config/kalibr_d435i/. Luôn giữ bag và timestamp trong tên file để tránh nhầm calibration.

## 10. Dùng kết quả cho VINS-Fusion

Các file runtime nằm tại:

    vins_fusion_config/config/realsense_d435i_kalibr_183222/
      left.yaml
      right.yaml
      realsense_stereo_imu_config.yaml

left.yaml và right.yaml đã chuyển intrinsics sang format VINS-Fusion. Vì input là image_rect_raw, distortion trong hai file này bằng 0. Không dùng camchain-imucam.yaml trực tiếp làm file camera VINS.

Các giá trị topic quan trọng:

    imu_topic: /camera/imu
    image0_topic: /camera/infra1/image_rect_raw
    image1_topic: /camera/infra2/image_rect_raw
    estimate_extrinsic: 0
    estimate_td: 1

body_T_cam0 và body_T_cam1 là phép biến đổi đã đổi sang quy ước VINS-Fusion từ Kalibr. Khi thay bộ calibration phải cập nhật đồng bộ intrinsics, extrinsics, time offset và kích thước ảnh.

## 11. Bộ preflight legacy

scripts/00_host_preflight.sh đến scripts/05_view_camera.sh là bộ preflight cũ dùng container d435i_engcang và image d435i-engcang-ros1. Luồng ghi bag hiện tại dùng d435i_recorder và d435i_ros1_recorder.

Luồng chính:

    build_d435i_recorder_image.sh
      -> start_d435i_for_kalibr_record.sh
      -> check_d435i_kalibr_topics.sh
      -> record_d435i_kalibr_bag_manual.sh
      -> Kalibr

Có thể dùng bộ 00-05 để debug host/X11, nhưng không trộn hai tên container/image trong cùng một phiên. scripts/README_preflight.md mô tả bộ legacy.

## 12. Lỗi thường gặp

D435i không được nhận:

    lsusb | grep -iE 'intel|realsense|8086'
    ./scripts/clean_runtime_containers.sh

Thiếu /camera/imu: kiểm tra enable_gyro:=true, enable_accel:=true và unite_imu_method:=linear_interpolation. Không calibrate nếu chỉ có image topic.

Không mở được viewer:

    xhost +local:docker

Viewer chỉ để quan sát; nếu GUI lỗi, topic/hz vẫn đủ để ghi bag.

Kalibr không detect AprilGrid: kiểm tra đúng loại AprilGrid, đủ sáng, không phản chiếu, không blur; xác nhận tagSize, tagSpacing, số hàng/cột và hai topic ảnh. Dùng --show-extraction.

Không biết camchain nào là input cho bước IMU: luôn dùng camchain sinh từ bước stereo của chính bag đó, không dùng file cũ hoặc timestamp khác.

## 13. Checklist

- [ ] Camera được rs-enumerate-devices nhận diện.
- [ ] Hai IR có message và đúng resolution/fps.
- [ ] /camera/imu có message, tốc độ xấp xỉ 400 Hz.
- [ ] AprilGrid đúng 6x6, tagSize=0.022, tagSpacing=0.3.
- [ ] Bag chứa đúng ba topic bắt buộc.
- [ ] Stereo calibration chạy trước camera-IMU calibration.
- [ ] Đã lưu PDF, TXT, YAML cùng bag nguồn.
- [ ] VINS-Fusion dùng PINHOLE, đúng topic và đúng extrinsic.
- [ ] Đã kiểm tra reprojection error, baseline và time offset.
