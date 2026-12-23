# Vision-Based Magnetic Robot Localization

> Position and Orientation Estimation of a Magnetic Robot Using a Single Camera

<img width="1440" height="1004" alt="image" src="https://github.com/user-attachments/assets/8e7f8274-b4d4-4f9d-8c72-b79ddb455157" />

![MATLAB](https://img.shields.io/badge/MATLAB-R2025a-orange)
![ROS2](https://img.shields.io/badge/ROS2-Humble-22314E)
![YOLO](https://img.shields.io/badge/Detection-Tiny%20YOLOv4-blue)
![AprilTag](https://img.shields.io/badge/Calibration-AprilTag-green)
![Award](https://img.shields.io/badge/Award-Excellence%20Award-gold)

| Category | Details |
|---|---|
| Period | 2026.04 – 2026.12 |
| Organization | Kwangwoon University, Magnetic Robotics Lab |
| Role | Research Intern |
| Development Environment | MATLAB R2025a, Ubuntu 22.04, ROS 2 Humble |
| Research Area | Magnetic Robotics, Computer Vision, Deep Learning |
| Award | 2026 연구실 인턴십 프로그램 성과발표회 우수상 |

### Project Timeline

- **2026.04 – 2026.10** — 자석 모델링, 합성 데이터 생성 및 영상 기반 상태 추정 알고리즘 개발
- **2026.11 – 2026.12** — C-Mag 시스템 구동 실험 및 ROS 2 기반 자기 센서 추정 결과와의 비교

---

## 1. Overview

자기 로봇은 외부 자기장을 이용하여 물리적인 연결 없이 구동할 수 있으며, 소형화가 가능하다는 특징이 있어 의료 및 비접촉 조작 분야에서 활용 가능성이 있습니다.

자기 로봇을 정밀하게 제어하기 위해서는 구동 공간 내에서 로봇의 위치와 방향을 파악하는 상태 추정 과정이 필요합니다.

본 프로젝트에서는 단일 카메라를 이용하여 원통형 자기 로봇의 평면 위치와 방향각을 추정하는 영상 기반 상태 추정 알고리즘을 구현하였습니다.

실제 촬영 데이터 확보 및 수작업 라벨링에 필요한 시간을 줄이기 위해 MATLAB에서 자석의 3D 형상을 모델링하고, 다양한 자세와 배경을 갖는 합성 학습 데이터를 생성하였습니다.

생성된 데이터를 이용하여 Tiny YOLOv4 객체 검출 모델을 학습하였으며, 색상 기반 영역 분할과 AprilTag 기반 평면 좌표 변환을 통해 자기 로봇의 위치 및 방향각을 추정하였습니다.

이후 실제 C-Mag 시스템에서 자기 로봇을 구동하고, ROS 2 기반 자기 센서 위치 추정 시스템에서 획득한 이동 궤적과 비교하였습니다.

### Objectives

- 3D 자석 모델링 기반 합성 학습 데이터 생성
- Bounding Box 자동 생성 및 라벨링
- Tiny YOLOv4 기반 자기 로봇 검출
- HSV 및 RGB 기반 N극과 S극 분리
- AprilTag 기반 영상 좌표계와 실제 평면 좌표계 간의 변환
- 자기 로봇의 XY 위치 및 방향각 추정
- 영상 기반 추정 궤적과 자기 센서 기반 추정 궤적 비교

---

## 2. My Contributions

본 프로젝트에서는 영상 기반 자기 로봇 상태 추정 알고리즘의 설계 및 구현을 담당하였습니다.

### 2.1 Vision Algorithm Development

- MATLAB 기반 원통형 영구자석 3D 모델링
- 회전행렬을 이용한 3차원 자세 변화 구현
- 합성 학습 이미지 생성 및 자동 라벨링
- 실제 촬영 이미지 라벨링
- Tiny YOLOv4 학습 및 검출 테스트
- 색상 기반 자석 영역 분할
- 자석 중심점 및 N극, S극 중심점 추출
- Homography 기반 실제 공간 좌표 변환
- 프레임별 위치 및 방향각 추정
- 이동 궤적 시각화 및 CSV 데이터 저장

### 2.2 Experimental Integration

- ROS 2 기반 C-Mag 시스템 구동 환경 구성 및 실행
- SCARA 로봇 및 전원공급기 통신 상태 확인
- 자기장 모델링을 위한 실험 데이터 수집
- 자기 센서 데이터 및 위치 추정 결과 모니터링
- 자기 로봇 경로 구동 실험
- MATLAB과 ROS 2 기반 위치 추정 결과 비교

---

## 3. System Architecture

본 프로젝트는 합성 데이터 기반 객체 검출 모델 학습과 학습된 모델을 이용한 영상 기반 상태 추정의 두 단계로 구성됩니다.

### 3.1 Training Pipeline

```mermaid
flowchart TD
    A[3D Magnet Modeling] --> B[Random Rotation]
    B --> C[Synthetic Image Generation]
    D[Background Generation] --> C
    C --> E[Automatic Bounding Box Labeling]
    E --> F[Training Dataset]
    G[Real Image Labeling] --> F
    F --> H[Tiny YOLOv4 Training]
    H --> I[Trained Magnet Detector]
```

### 3.2 Localization Pipeline

```mermaid
flowchart TD
    A[Camera Image] --> B[Magnet Detection]
    A --> C[AprilTag Detection]
    B --> D[Region of Interest]
    D --> E[HSV and RGB Segmentation]
    E --> F[Magnet Center]
    E --> G[N and S Pole Centers]
    C --> H[Homography]
    F --> I[World Coordinate Transformation]
    G --> I
    H --> I
    I --> J[XY Position]
    I --> K[Orientation Angle]
    J --> L[Trajectory Visualization]
    K --> L
    L --> M[CSV Export]
```

---

## 4. Experimental Setup

실제 자기 로봇 구동 환경에서 영상 기반 상태 추정 알고리즘을 확인하기 위해 연구실의 C-Mag 시스템을 활용하였습니다.

C-Mag 시스템은 SCARA 로봇 말단에 고정된 두 개의 전자석과 전원공급기, 자기 센서 배열로 구성됩니다.

전자석에 인가되는 전압과 SCARA 로봇의 위치를 조절하여 작업 공간 내 자기장을 변화시키고 원통형 영구자석의 움직임을 유도합니다.

### 4.1 Hardware Configuration

| Component | Specification |
|---|---|
| SCARA Robot | Robostar RPA100-4B |
| Robot Axis | X, Y, Z, W |
| Magnetic Actuation System | C-Mag |
| Electromagnets | 2 Coils |
| Power Supply | California Instruments CSW5550 |
| Magnetic Sensor | LIS2MDL 3-axis |
| Sensor Array | 3 × 3 |
| Number of Sensors | 9 |
| Sensor Spacing | 118 mm |
| Vision System | Single Camera |
| Calibration Marker | AprilTag |

<img width="1179" height="1079" alt="image" src="https://github.com/user-attachments/assets/cf5f5e43-4cd9-47ad-9ff2-7c5b91ef213a" />

<img width="976" height="977" alt="image" src="https://github.com/user-attachments/assets/64343be2-c35d-4e57-9ec3-6ae61749b8ba" />

### 4.2 Magnetic Robot Specifications

| Parameter | Value |
|---|---|
| Shape | Cylindrical Permanent Magnet |
| Magnetization | Axial |
| Diameter | 9.52 mm |
| Length | 12.70 mm |
| Mass | 4.54 g |
| Magnetic Moment | 0.595 A·m² (Nominal) |

---

## 5. Magnetic Robot Modeling

### 5.1 3D Magnet Modeling

실제 자석의 형상과 색상을 반영한 합성 학습 데이터를 생성하기 위해 MATLAB에서 원통형 영구자석을 모델링하였습니다.

원통의 측면과 양 끝단을 각각 생성하고, 모서리의 곡률을 반영하여 실제 자석과 유사한 형상을 구성하였습니다.

N극과 S극은 각각 빨간색과 검은색으로 표현하였으며, 이미지별로 색상에 변화를 주었습니다.

| Modeling Parameter | Value |
|---|---|
| Diameter | 9 mm |
| Length | 12 mm |
| N Pole | Red |
| S Pole | Black |
| Geometry | Rounded Cylinder |

합성 데이터 생성에는 실제 자석의 치수를 근사한 모델을 사용하였습니다.

원통의 기본 표면 좌표는 다음과 같이 표현할 수 있습니다.

$$
x = r\cos\theta
$$

$$
y = r\sin\theta
$$

$$
-\frac{h}{2} \leq z \leq \frac{h}{2}
$$

여기서 $r$은 자석의 반지름, $h$는 자석의 길이를 의미합니다.

**Source Code**

- [MagnetModel.m](code/MagnetModel.m)
- [vision.m](code/vision.m)

<table align="center">
  <tr>
    <td align="center">
      <img src="https://github.com/user-attachments/assets/b9eeeb90-c881-41bd-bbd7-cd8ac000c573" width="380" height="380">
    </td>
    <td align="center">
      <img src="https://github.com/user-attachments/assets/f65d04b7-2d50-48e3-9bca-3fec2e49f3e3" width="380" height="380">
    </td>
  </tr>
</table>

### 5.2 Three-Dimensional Rotation

다양한 자세에서의 자석 이미지를 생성하기 위해 X, Y, Z축에 대한 회전행렬을 적용하였습니다.

X-axis rotation

$$
R_x(\alpha)=
\begin{bmatrix}
1&0&0\\
0&\cos\alpha&-\sin\alpha\\
0&\sin\alpha&\cos\alpha
\end{bmatrix}
$$

Y-axis rotation

$$
R_y(\beta)=
\begin{bmatrix}
\cos\beta&0&\sin\beta\\
0&1&0\\
-\sin\beta&0&\cos\beta
\end{bmatrix}
$$

Z-axis rotation

$$
R_z(\gamma)=
\begin{bmatrix}
\cos\gamma&-\sin\gamma&0\\
\sin\gamma&\cos\gamma&0\\
0&0&1
\end{bmatrix}
$$

각 회전행렬을 조합하여 최종 회전행렬을 구성하였습니다.

$$
R = R_z R_y R_x
$$

$$
P' = RP
$$

```matlab
rx = 360 * rand;
ry = 360 * rand;
rz = 360 * rand;

Rmat = Rz * Ry * Rx;
```

각 축의 회전각을 독립적으로 변경하여 다양한 자세에서 관측되는 자석의 형상을 생성하였습니다.

**Source Code**

- [MagnetModel.m](code/MagnetModel.m)

---

## 6. Synthetic Dataset Generation

### 6.1 Synthetic Image Generation

실제 자기 로봇의 다양한 위치와 자세를 촬영하고 각각 라벨링하는 과정에는 많은 시간이 필요합니다.

이를 보완하기 위해 3D 자석 모델을 이용한 합성 데이터 생성 프로그램을 구현하였습니다.

다음 요소에 변화를 주어 다양한 학습 이미지를 생성하였습니다.

- 자석의 3차원 회전각
- 영상 내 자석의 위치
- 영상에서 관측되는 자석의 크기
- N극과 S극의 색상
- 배경의 밝기 및 색상
- 조명과 그림자

| Parameter | Value |
|---|---|
| Image Resolution | 512 × 512 |
| Object Class | Magnet |
| Rotation Range | 0–360° per axis |
| Image Format | PNG |
| Annotation Format | YOLO TXT |
| Label Generation | Automatic |

### Synthetic Dataset Samples

<p align="center">
  <img src="assets/magnet_0359.png" width="32%">
  <img src="assets/magnet_0372.png" width="32%">
  <img src="assets/magnet_0356.png" width="32%">
</p>

<p align="center">
  <em>Synthetic training images generated from the 3D magnet model.</em>
</p>

### 6.2 Background Generation

실험 환경에서 사용되는 밝은 바닥과 종이 배경을 고려하여 배경 이미지를 생성하였습니다.

배경의 밝기, 색온도, 조명 분포 및 그림자에 변화를 주어 촬영 환경에 따른 영상 특성의 차이를 반영하였습니다.

### 6.3 Automatic Bounding Box Labeling

렌더링된 자석 이미지에서 객체 영역을 분리하고 해당 영역을 포함하는 Bounding Box를 계산하였습니다.

추출된 Bounding Box는 YOLO 학습에 사용할 수 있도록 이미지 크기를 기준으로 정규화하였습니다.

$$
x_c = \frac{x+w/2}{W}
$$

$$
y_c = \frac{y+h/2}{H}
$$

$$
w_n = \frac{w}{W}, \qquad h_n = \frac{h}{H}
$$

| Symbol | Description |
|---|---|
| W, H | Image width and height |
| x, y | Top-left position of bounding box |
| w, h | Bounding box width and height |
| xc, yc | Normalized center coordinates |
| wn, hn | Normalized width and height |

YOLO 라벨 파일은 다음 형식으로 저장됩니다.

```text
class_id x_center y_center width height
```

### 6.4 Real Image Labeling

합성 데이터와 실제 촬영 이미지 사이의 차이를 줄이기 위해 실제 자석 이미지에 대한 수동 라벨링을 추가로 진행하였습니다.

MATLAB에서 마우스를 이용하여 자석 영역을 지정하고 합성 데이터와 동일한 YOLO 라벨 형식으로 저장하였습니다.

**Source Code**

- [generateData.m](code/generateData.m)
- [generateProceduralBackground.m](code/generateProceduralBackground.m)
- [makebox.m](code/makebox.m)

---

## 7. Object Detection

### 7.1 Tiny YOLOv4

영상에서 자기 로봇이 위치한 영역을 검출하기 위해 Tiny YOLOv4 모델을 사용하였습니다.

프레임별 영상 처리에 필요한 연산량을 고려하여 경량 객체 검출 모델을 선택하였습니다.

검출된 Bounding Box를 관심 영역으로 설정하고 해당 영역에서 색상 기반 영상 처리를 수행하였습니다.

### 7.2 Training Configuration

| Parameter | Value |
|---|---|
| Detection Model | Tiny YOLOv4 |
| Pretrained Model | COCO |
| Object Class | Magnet |
| Network Input Size | 416 × 416 × 3 |
| Training Data | 80% |
| Validation Data | 20% |
| Optimizer | Adam |
| Initial Learning Rate | 0.00001 |
| Mini Batch Size | 5 |
| Maximum Epochs | 7 |
| Execution Environment | Auto |

학습 데이터에 포함된 Bounding Box의 크기와 비율을 이용하여 Anchor Box를 추정하였습니다.

학습된 검출기는 MATLAB 모델 파일로 저장하여 이후 영상 기반 위치 추정 과정에서 활용하였습니다.

### 7.3 Detection Test

학습된 모델을 실제 촬영 영상에 적용하여 프레임별 자석 검출 결과를 확인하였습니다.

- Bounding Box 검출
- 검출 신뢰도 확인
- 관심 영역 확장
- 자석 윤곽선 추출
- 자석 중심점 시각화

**Source Code**

- [trainYOLO.m](code/trainYOLO.m)
- [test.m](code/test.m)

---

## 8. Vision-Based State Estimation

### 8.1 Magnet Segmentation

객체 검출 모델에서 얻은 Bounding Box에는 자석 주변의 배경이 포함되어 있습니다.

자석의 중심과 방향을 구하기 위해 관심 영역 내부에서 HSV 및 RGB 색상 정보를 이용한 영역 분할을 수행하였습니다.

- Red Mask — N극 영역 추출
- Black Mask — S극 영역 추출
- Combined Mask — 자석 전체 영역 추출

이후 형태학적 영상 처리를 적용하여 작은 노이즈를 제거하고 내부의 빈 영역을 채웠습니다.

### 8.2 Center Point Extraction

자석 전체 영역의 무게중심을 계산하여 영상 내 중심 위치를 추정하였습니다.

$$
u_c = \frac{1}{N}\sum_{i=1}^{N}u_i
$$

$$
v_c = \frac{1}{N}\sum_{i=1}^{N}v_i
$$

N극과 S극에 대해서도 각각 중심점을 계산하여 방향각 추정에 활용하였습니다.

### 8.3 AprilTag-Based Calibration

카메라에서 획득한 픽셀 좌표를 실제 작업 평면의 좌표로 변환하기 위해 네 개의 AprilTag를 사용하였습니다.

| Parameter | Value |
|---|---|
| AprilTag Family | tag36h11 |
| Number of Tags | 4 |
| Tag IDs | 0, 1, 2, 3 |
| Horizontal Distance | 125 mm |
| Vertical Distance | 90 mm |
| Coordinate Origin | Center of AprilTag Layout |
| Output Unit | mm |

네 개의 AprilTag 중심점과 실제 평면상의 대응점을 이용하여 Homography 행렬을 계산하였습니다.

$$
s\begin{bmatrix} X \\ Y \\ 1 \end{bmatrix} = H\begin{bmatrix} u \\ v \\ 1 \end{bmatrix}
$$

- $(u,v)$ — Image coordinates
- $(X,Y)$ — World coordinates
- $H$ — Homography matrix
- $s$ — Homogeneous scale factor

```matlab
tform = fitgeotform2d(imagePoints, worldPoints, "projective");

[Xmm, Ymm] = transformPointsForward(tform, centerX, centerY);
```

이를 통해 카메라의 촬영 각도에 따른 원근 효과를 보정하고 자석의 평면 위치를 mm 단위로 추정하였습니다.

### 8.4 Orientation Estimation

원통형 자석의 외곽선만으로는 N극과 S극의 방향을 구분하기 어렵기 때문에 두 극의 색상 정보를 활용하였습니다.

실제 평면 좌표계에서 S극 중심으로부터 N극 중심을 향하는 방향 벡터를 계산하였습니다.

$$
\Delta X = X_N-X_S
$$

$$
\Delta Y = Y_N-Y_S
$$

$$
\theta = \mathrm{mod}\left(\mathrm{atan2}(\Delta Y,\Delta X)\frac{180}{\pi},360\right)
$$

```matlab
dxWorld = nWX - sWX;
dyWorld = nWY - sWY;

angleDeg = mod(atan2d(dyWorld, dxWorld), 360);
```

방향각은 0° 이상 360° 미만의 범위로 표현하였습니다.

### 8.5 Frame-by-Frame Tracking

매 프레임마다 딥러닝 검출을 수행할 때 발생하는 연산 부담을 줄이기 위해 색상 기반 추적과 YOLO 객체 검출을 함께 사용하였습니다.

기존 추적 결과가 유효한 경우 이전 프레임의 위치를 활용하여 자석 영역을 탐색하고, 주기적으로 YOLO 검출을 수행합니다.

추적 조건을 만족하지 못하는 경우 해당 프레임에서 객체 검출을 다시 수행하도록 구성하였습니다.

### 8.6 Data Logging

프레임별 위치와 방향각 추정 결과를 CSV 파일로 저장하였습니다.

| Variable | Description | Unit |
|---|---|---|
| Time_s | Elapsed time | s |
| X_mm | X position | mm |
| Y_mm | Y position | mm |
| Angle_deg | Orientation angle | deg |

**Source Code**

- [april.m](code/april.m)

---

## 9. ROS 2 Experimental Integration

영상 기반 위치 추정 결과를 실제 자기 로봇 구동 환경에서 확인하기 위해 연구실에서 개발한 ROS 2 기반 자기 센서 위치 추정 시스템을 활용하였습니다.

### 9.1 Experimental Environment

| Component | Environment |
|---|---|
| Operating System | Ubuntu 22.04 |
| ROS Distribution | ROS 2 Humble |
| Robot | SCARA |
| Actuation | AC/DC Electromagnetic Actuation |
| Magnetic Sensors | 9 × 3-axis Sensors |
| Position Estimation | Magnetic Dipole Model |
| Vision Processing | MATLAB |

### 9.2 ROS 2 Nodes

실험 과정에서 활용한 주요 ROS 2 노드는 다음과 같습니다.

| Node | Function |
|---|---|
| `scara_communication_node` | SCARA 로봇 통신 |
| `scara_packet_generate_node` | 로봇 제어 패킷 생성 |
| `psu_acdc_communication_node` | 전원공급기 통신 |
| `magnetic_sensor_node` | 3축 자기 센서 데이터 수신 |
| `magnetic_field_filter_node` | 자기장 측정 데이터 필터링 |
| `feedforward_filter_node` | 외부 자기장 성분 보상 |
| `localization_node` | 자기 로봇 위치 및 방향 추정 |
| `localization_visualization_node` | 위치 추정 결과 시각화 |
| `closed_loop_data_collection_node` | 실험 데이터 수집 |
| `acdc_path_control_node` | 자기 로봇 경로 구동 실험 |

### 9.3 ROS 2 Topics

| Topic | Description |
|---|---|
| `/scara/current_pose` | SCARA 로봇 현재 위치 |
| `/scara/target_pose` | SCARA 로봇 목표 위치 |
| `/magnetic_sensor/global` | 자기 센서 측정 데이터 |
| `/magnetic_sensor/filtered` | 필터링된 자기장 데이터 |
| `/experiment/grid_command` | 실험 상태 및 구동 명령 정보 |
| `/feedforward/corrected_sample` | 자기장 보상 결과 |
| `/localization/estimated_pose` | 자기 로봇 위치 및 방향 추정 결과 |
| `/psu_acdc/command` | 전원공급기 제어 명령 |

### 9.4 Magnetic Localization

자기 센서 배열에서 측정되는 자기장에는 구동용 전자석에 의한 자기장 성분이 포함됩니다.

기존 자기 센서 위치 추정 시스템에서는 자기장 모델을 이용하여 외부 자기장 성분을 보상하고, 자기 쌍극자 모델을 기반으로 자석의 위치와 방향을 추정합니다.

ROS 2에서 발행되는 위치 추정 결과는 다음과 같이 구성됩니다.

$$
\mathbf{x} =
[x,y,z,m,n,p]^T
$$

| Variable | Description |
|---|---|
| x, y, z | Estimated magnet position |
| m, n, p | Magnetic moment direction vector |

영상 기반 위치 추정 결과와 비교하기 위해 평면상의 X, Y 좌표를 활용하였습니다.

### 9.5 Experimental Procedure

1. SCARA 로봇 및 전원공급기 통신 초기화
2. 자기 센서 측정 데이터 수신 확인
3. 자기장 보상 및 위치 추정 노드 실행
4. AC/DC 입력을 이용한 자기 로봇 경로 구동
5. 카메라를 이용한 자기 로봇 이동 영상 획득
6. MATLAB 기반 위치 및 방향각 추정
7. 두 위치 추정 방식의 XY 이동 궤적 비교

---

## 10. Experimental Results

### 10.1 Position and Orientation Tracking

실제 촬영 영상에 학습된 객체 검출 모델과 영상 처리 알고리즘을 적용하여 다양한 위치와 자세에서 자기 로봇의 중심점 및 방향각을 추정하였습니다.

| Visualization | Description |
|---|---|
| Blue Circle | AprilTag center |
| Green Contour | Detected magnet boundary |
| Yellow Arrow | Magnet orientation |
| X, Y | Estimated position in mm |
| Angle | Estimated orientation in degrees |

<img width="1440" height="1004" alt="image" src="https://github.com/user-attachments/assets/8e7f8274-b4d4-4f9d-8c72-b79ddb455157" />

### 10.2 Video Demonstration

자기 로봇의 이동 및 회전에 따른 위치와 방향각의 변화를 프레임별로 추적하고 영상 위에 시각화하였습니다.


https://github.com/user-attachments/assets/12313e18-3bf8-4023-8c1a-8ac67d0e0743



### 10.3 Trajectory Comparison

MATLAB 기반 영상 위치 추정 결과와 ROS 2 기반 자기 센서 위치 추정 결과를 XY 평면에 시각화하였습니다.

두 방식에서 추출한 이동 궤적을 비교한 결과, 주요 이동 방향과 경로의 굴곡에서 유사한 개형을 확인하였습니다.

본 실험에서는 서로 다른 센싱 방식으로 획득한 이동 궤적의 정성적 비교를 수행하였습니다.

| Category | Vision-Based | Magnetic Sensor-Based |
|---|---|---|
| Platform | MATLAB | ROS 2 |
| Input | Camera Images | Magnetic Field |
| Position | X, Y | X, Y, Z |
| Orientation | Planar Angle | 3D Direction Vector |
| Method | YOLO + Image Processing | Magnetic Dipole Model |
| Calibration | AprilTag | Magnetic Field Model |

<p align="center">
  <img src="https://github.com/user-attachments/assets/5e4c762f-7924-4d03-b0a1-1ff6dd80b7ba" width="48%">
  <img src="https://github.com/user-attachments/assets/ddcdb312-09b3-4abc-bc78-aeb6f6875e44" width="48%">
</p>

<p align="center">
  <em>Left: Vision-based localization | Right: ROS 2-based magnetic localization</em>
</p>
---

## 11. Repository Structure

| File | Description |
|---|---|
| `vision.m` | 3D 자석 모델 시각화 |
| `MagnetModel.m` | 원통형 자석 형상 모델링 |
| `MagnetRotation.m` | 3차원 회전행렬 적용 |
| `generateProceduralBackground.m` | 합성 배경 생성 |
| `generateData.m` | 합성 이미지 및 라벨 생성 |
| `makebox.m` | 실제 촬영 이미지 라벨링 |
| `trainYOLO.m` | Tiny YOLOv4 학습 |
| `test.m` | 객체 검출 테스트 |
| `april.m` | 위치 및 방향각 추정 |

---

## 12. Limitations & Future Work

### Current Limitations

- 조명 및 그림자 변화에 따른 색상 분할 성능의 영향
- 자석의 자세에 따른 일부 극 영역의 가림 현상
- 단일 카메라 기반 평면 상태 추정의 한계
- 실험 환경 변화에 따른 추가적인 검증 필요

### Future Work

- 다양한 촬영 환경에서의 객체 검출 성능 개선
- 영상 기반 위치 및 방향각 추정 오차의 정량적 평가
- 자기 센서와 영상 데이터를 활용한 센서 융합
- ROS 2 기반 영상 처리 노드 구현
- 영상 피드백을 활용한 자기 로봇 폐루프 제어
- 목표 경로 기반 자동 궤적 추종

---

## 13. Awards

### 2026 연구실 인턴십 프로그램 성과발표회 우수상

| Category | Details |
|---|---|
| Award | 우수상 (Excellence Award) |
| Team | Magnetic Localization |
| Organization | 광운대학교 로봇특성화대학사업단 |
| Date | 2026.12.22 |
| Advisor | 남재광 교수님 |

**수상 프로젝트**

C-Mag 시스템 기반 자기 로봇 구동을 위한 자기장 모델링 및 영상 기반 상태 추정

---

## 14. Acknowledgements

본 프로젝트는 광운대학교 Magnetic Robotics Lab의 연구실 인턴십 과정에서 수행하였습니다.

공동 연구에서 영상 기반 자기 로봇 상태 추정 및 실험 결과 분석을 담당하였습니다.

실험에 활용한 C-Mag 구동 시스템과 ROS 2 기반 자기 센서 위치 추정 시스템은 연구실에서 기존에 구축한 시스템을 활용하였습니다.
