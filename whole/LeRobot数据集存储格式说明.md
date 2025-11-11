# LeRobot 数据集存储格式说明

## 📦 存储位置和结构

### 1. **默认存储路径**
```
real_robot_data/                    # 根目录 (DEFAULT_HF_LEROBOT_HOME)
└── real_robot_online_data/         # 数据集名称 (repo_id)
    ├── meta/                       # 元数据
    │   ├── info.json              # 数据集信息
    │   ├── stats.json             # 统计信息
    │   └── tasks.json             # 任务描述
    ├── videos/                     # 视频文件
    │   ├── chunk-000/             # 视频分块
    │   │   ├── observation.images.image_episode_000000.mp4
    │   │   ├── observation.images.image_episode_000001.mp4
    │   │   └── ...
    │   └── chunk-001/
    │       └── ...
    ├── data/                       # 数据文件
    │   ├── chunk-000/             # 数据分块
    │   │   ├── observation_state_episode_000000.parquet
    │   │   ├── action_episode_000000.parquet
    │   │   └── ...
    │   └── chunk-001/
    │       └── ...
    └── README.md                   # 数据集说明
```

---

## 🎬 视频数据 (observation.images.image)

### **格式**: MP4 (H.264编码)
```
videos/chunk-000/observation.images.image_episode_000000.mp4
├─ 编码: H.264 (yuv420p)
├─ FPS: 30 (可配置)
├─ 分辨率: 640x480 (根据输入)
└─ 时长: 取决于episode长度
```

### **示例**:
```python
# Episode 0: 100帧 → 3.33秒视频 (30fps)
observation.images.image_episode_000000.mp4

# Episode 1: 200帧 → 6.67秒视频
observation.images.image_episode_000001.mp4
```

---

## 📊 数据表格 (State & Action)

### **格式**: Apache Parquet (高效列式存储)

#### **observation.state** (机器人状态)
```
data/chunk-000/observation_state_episode_000000.parquet

每行包含:
├─ state_0: float32   # 例如：roll角度
├─ state_1: float32   # 例如：pitch角度
├─ state_2: float32   # 例如：yaw角度
├─ state_3: float32   # 例如：油门
├─ state_4: float32   # 例如：关节1位置
├─ ...
└─ state_12: float32  # 总共13维 (可配置)

行数 = 视频帧数
```

#### **action** (动作命令)
```
data/chunk-000/action_episode_000000.parquet

每行包含:
├─ action_0: float32   # 例如：目标roll
├─ action_1: float32   # 例如：目标pitch
├─ action_2: float32   # 例如：目标yaw
├─ action_3: float32   # 例如：目标油门
├─ action_4: float32   # 例如：关节1目标
├─ ...
└─ action_12: float32  # 总共13维 (可配置)

行数 = 视频帧数
```

---

## 📄 元数据文件

### **meta/info.json** (数据集信息)
```json
{
  "codebase_version": "2.0",
  "robot_type": "MyDexHand",
  "total_episodes": 10,
  "total_frames": 3000,
  "total_tasks": 1,
  "total_videos": 10,
  "total_chunks": 1,
  "chunks_size": 1000,
  "fps": 30,
  "splits": {
    "train": "0:8",
    "val": "8:10"
  },
  "data_path": "data",
  "video_path": "videos",
  "features": {
    "observation.images.image": {
      "dtype": "video",
      "shape": [480, 640, 3],
      "names": ["height", "width", "channel"],
      "video_info": {
        "video.fps": 30,
        "video.codec": "h264",
        "video.pix_fmt": "yuv420p"
      }
    },
    "observation.state": {
      "dtype": "float32",
      "shape": [13],
      "names": ["state_0", "state_1", ..., "state_12"]
    },
    "action": {
      "dtype": "float32",
      "shape": [13],
      "names": ["action_0", "action_1", ..., "action_12"]
    }
  }
}
```

### **meta/stats.json** (统计信息)
```json
{
  "observation.state": {
    "mean": [0.5, 0.3, 0.2, ...],      # 每维的均值
    "std": [0.1, 0.15, 0.08, ...],     # 每维的标准差
    "min": [-1.0, -0.5, -0.8, ...],    # 每维的最小值
    "max": [1.0, 0.8, 0.9, ...]        # 每维的最大值
  },
  "action": {
    "mean": [0.4, 0.35, 0.25, ...],
    "std": [0.12, 0.18, 0.09, ...],
    "min": [-1.0, -0.6, -0.7, ...],
    "max": [1.0, 0.9, 0.85, ...]
  }
}
```

### **meta/tasks.json** (任务描述)
```json
{
  "0": {
    "task_index": 0,
    "task": "Real robot teleoperation data collection"
  }
}
```

---

## 🔍 数据示例

### **场景**: 采集100帧数据 (30fps, 3.33秒)

#### **输入数据** (从C收到):
```python
{
    "image": <JPEG bytes>,           # 640x480 JPEG图像
    "state": [1.2, 0.5, -0.3, 0.8, ...],  # 13维状态
    "action": [1.1, 0.4, -0.2, 0.7, ...], # 13维动作
    "timestamp": 1699876543.123,
    "frame_count": 0,
    "episode_end": False
}
```

#### **存储结果**:

**1. 视频文件**:
```
videos/chunk-000/observation.images.image_episode_000000.mp4
大小: ~500KB (取决于压缩)
帧数: 100帧
时长: 3.33秒
```

**2. 状态数据**:
```
data/chunk-000/observation_state_episode_000000.parquet

    state_0  state_1  state_2  state_3  ...  state_12
0      1.20     0.50    -0.30     0.80  ...      0.15
1      1.21     0.51    -0.29     0.81  ...      0.16
2      1.22     0.52    -0.28     0.82  ...      0.17
...     ...      ...      ...      ...  ...       ...
99     2.10     1.30     0.45     1.50  ...      1.02

大小: ~50KB (高效压缩)
```

**3. 动作数据**:
```
data/chunk-000/action_episode_000000.parquet

    action_0  action_1  action_2  action_3  ...  action_12
0       1.10      0.40     -0.20      0.70  ...       0.12
1       1.11      0.41     -0.19      0.71  ...       0.13
2       1.12      0.42     -0.18      0.72  ...       0.14
...      ...       ...       ...       ...  ...        ...
99      2.00      1.20      0.40      1.40  ...       0.98

大小: ~50KB
```

---

## 📈 存储效率

### **示例计算** (1000帧数据):

| 数据类型 | 原始大小 | 压缩后大小 | 压缩比 |
|---------|---------|-----------|--------|
| 视频 (JPEG) | 30MB | 5MB (MP4) | 6:1 |
| State (float32×13×1000) | 52KB | 25KB (Parquet) | 2:1 |
| Action (float32×13×1000) | 52KB | 25KB (Parquet) | 2:1 |
| **总计** | **~30MB** | **~5MB** | **6:1** |

---

## 🔧 读取数据

### **使用LeRobot API读取**:
```python
from lerobot.datasets.lerobot_dataset import LeRobotDataset

# 加载数据集
dataset = LeRobotDataset(
    repo_id="real_robot_online_data",
    root="real_robot_data"
)

# 读取第一个episode
episode_0 = dataset[0]

# 访问数据
image = episode_0["observation.images.image"]  # shape: (T, H, W, C)
state = episode_0["observation.state"]         # shape: (T, 13)
action = episode_0["action"]                   # shape: (T, 13)

print(f"Episode 0:")
print(f"  帧数: {len(image)}")
print(f"  图像形状: {image.shape}")
print(f"  状态形状: {state.shape}")
print(f"  动作形状: {action.shape}")
```

### **直接读取Parquet文件**:
```python
import pandas as pd

# 读取状态数据
state_df = pd.read_parquet(
    "real_robot_data/real_robot_online_data/data/chunk-000/observation_state_episode_000000.parquet"
)

print(state_df.head())
#     state_0  state_1  state_2  ...
# 0      1.20     0.50    -0.30  ...
# 1      1.21     0.51    -0.29  ...
```

### **读取视频**:
```python
import cv2

video_path = "real_robot_data/real_robot_online_data/videos/chunk-000/observation.images.image_episode_000000.mp4"
cap = cv2.VideoCapture(video_path)

frame_count = 0
while True:
    ret, frame = cap.read()
    if not ret:
        break
    frame_count += 1
    
print(f"视频帧数: {frame_count}")
```

---

## 🎯 实际存储示例

### **采集10个episode, 每个100帧**:

```
real_robot_data/real_robot_online_data/
├── videos/chunk-000/
│   ├── observation.images.image_episode_000000.mp4  (500KB)
│   ├── observation.images.image_episode_000001.mp4  (500KB)
│   ├── ...
│   └── observation.images.image_episode_000009.mp4  (500KB)
│   
├── data/chunk-000/
│   ├── observation_state_episode_000000.parquet     (25KB)
│   ├── action_episode_000000.parquet                (25KB)
│   ├── observation_state_episode_000001.parquet     (25KB)
│   ├── action_episode_000001.parquet                (25KB)
│   ├── ...
│   ├── observation_state_episode_000009.parquet     (25KB)
│   └── action_episode_000009.parquet                (25KB)
│   
└── meta/
    ├── info.json                                     (5KB)
    ├── stats.json                                    (2KB)
    └── tasks.json                                    (1KB)

总大小: ~5.5MB (10个episode × 100帧)
```

---

## 💾 磁盘空间估算

| 采集时长 | 帧数 (30fps) | 视频大小 | 数据大小 | 总大小 |
|---------|-------------|---------|---------|--------|
| 1分钟 | 1,800 | ~9MB | ~100KB | ~9.1MB |
| 10分钟 | 18,000 | ~90MB | ~1MB | ~91MB |
| 1小时 | 108,000 | ~540MB | ~6MB | ~546MB |
| 10小时 | 1,080,000 | ~5.4GB | ~60MB | ~5.46GB |

**建议**: 每10-20分钟保存一个episode，便于管理和加载

---

## 🔄 与其他格式对比

| 格式 | LeRobot | RoboMimic | RLDS | 原始文件 |
|------|---------|-----------|------|---------|
| **视频** | MP4 (H.264) | HDF5 | TFRecord | 单独MP4 |
| **数据** | Parquet | HDF5 | TFRecord | CSV/NPY |
| **元数据** | JSON | JSON | JSON | - |
| **读取速度** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐ |
| **压缩率** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐ |
| **兼容性** | LeRobot专用 | RoboMimic | TF/JAX | 通用 |

**优势**:
- ✅ 高压缩率 (Parquet + MP4)
- ✅ 快速随机访问
- ✅ 标准化格式，便于共享
- ✅ 支持大规模数据集 (chunk分块)
- ✅ 直接用于LeRobot训练

---

## 📝 总结

**B_reverse_whole.py 会将数据保存为**:
1. 📹 **视频**: MP4文件 (H.264编码，高压缩)
2. 📊 **状态/动作**: Parquet表格 (列式存储，高效)
3. 📄 **元数据**: JSON文件 (易读易解析)
4. 🗂️ **结构化目录**: 标准LeRobot格式

**特点**:
- ✅ 高度压缩 (6:1压缩比)
- ✅ 快速读取
- ✅ 便于训练
- ✅ 标准化格式
- ✅ 可直接用于LeRobot模型训练

**文件大小**: 1小时数据 ≈ 546MB (非常紧凑！)
