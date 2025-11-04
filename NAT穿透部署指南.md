# 跨网络部署方案 - NAT 穿透指南

## 🎯 问题场景

**你的情况：A 和 C 不在同一局域网**

```
网络1（A 所在）              网络2（C 所在）
┌────────────┐               ┌────────────┐
│  A         │               │  C         │
│ 内网IP     │               │ 内网IP     │
└────────────┘               └────────────┘
     ↓                            ↓
  路由器NAT                    路由器NAT
     ↓                            ↓
  公网IP1                      公网IP2
     │                            │
     └──────────┬─────────────────┘
                ↓
        ┌──────────────┐
        │ 云服务器 B   │
        │ 公网IP       │
        └──────────────┘
```

**核心问题**：
- ❌ B 无法主动连接到 C（C 在 NAT 后面，没有固定公网 IP）
- ❌ 原始架构：B 需要 `connect` 到 C → **行不通**

---

## ✅ 解决方案对比

| 方案 | 难度 | 需要修改代码 | 需要额外工具 | 推荐度 |
|------|------|------------|------------|--------|
| **方案1：反向连接** | ⭐ 简单 | ✅ 是（已准备好） | ❌ 否 | ⭐⭐⭐⭐⭐ |
| 方案2：端口转发 | ⭐⭐ 中等 | ❌ 否 | 需要路由器配置 | ⭐⭐⭐ |
| 方案3：frp 内网穿透 | ⭐⭐⭐ 复杂 | ❌ 否 | 需要安装 frp | ⭐⭐⭐⭐ |
| 方案4：VPN | ⭐⭐⭐⭐ 很复杂 | ❌ 否 | 需要搭建 VPN | ⭐⭐ |

---

## 🚀 方案1：反向连接（推荐）⭐⭐⭐⭐⭐

### 核心思路

**让 C 主动连接 B，而不是 B 连接 C**

```
原始架构（行不通）：
B (bind) ← C (connect)  ❌ C 在 NAT 后面，B 连不到

反向架构（可行）：
B (bind) ← C (connect)  ✅ C 主动连出，可以穿透 NAT
```

### 架构对比

#### 原始版本（不适用）
```python
# B.py
socket_to_c.connect("tcp://C_IP:5556")  # ❌ 连不到 NAT 后的 C

# C.py
socket.bind("tcp://0.0.0.0:5556")  # 等待 B 连接
```

#### 反向版本（适用）✅
```python
# B_reverse.py
socket_to_c.bind("tcp://0.0.0.0:5556")  # B 监听，等待 C 连接

# C_reverse.py
socket.connect("tcp://B_IP:5556")  # C 主动连接 B
```

### 文件清单

我已经为你创建了反向连接版本：

| 文件 | 说明 | 使用场景 |
|------|------|---------|
| `B.py` | 原始版本 | A 和 C 在同一局域网 |
| **`B_reverse.py`** | **反向连接版本** | **C 在 NAT 后面**（你的情况）⭐ |
| `C_real_video.py` | 原始版本 | 同局域网 |
| **`C_real_video_reverse.py`** | **反向连接版本** | **C 在 NAT 后面**（你的情况）⭐ |
| `A_real_video.py` | 无需修改 | 所有场景通用 ✅ |

### 部署步骤

#### 步骤 1：上传 B_reverse.py 到服务器

```bash
# 修改 upload_to_server.sh，上传反向版本
nano upload_to_server.sh
```

找到上传行，改成：
```bash
scp ... B_reverse.py zmq_base.py server_start.sh ...
```

或直接上传：
```bash
scp -o ProxyCommand="ssh -W %h:%p -i ~/.ssh/leo_tmp_2258.txt root@202.112.113.78:2258" \
    B_reverse.py zmq_base.py \
    root@202.112.113.74:/data7/yhx/zmq_middleware/
```

#### 步骤 2：在服务器启动 B_reverse.py

```bash
# SSH 到服务器
./connect.sh

# 激活 conda 环境
conda activate lerobot_server

# 启动反向版本
cd /data7/yhx/zmq_middleware
screen -dmS zmq_b bash -c "conda activate lerobot_server && python B_reverse.py"

# 查看日志
screen -r zmq_b
```

**预期输出**：
```
============================================================
服务器 B 启动 - 反向连接模式
适用于 C 在 NAT 后面无法被直接访问的情况
============================================================
[线程1-命令] 启动
[线程1-命令] 监听 A 的命令: *:5555
[线程1-命令] 等待 C 连接: *:5556
[线程2-视频] 启动
[线程2-视频] 等待 C 连接并推送视频: *:5558
[线程2-视频] 向 A 发布视频: *:5557

两个线程已启动，等待 C 连接...
```

#### 步骤 3：在 C 的电脑启动 C_real_video_reverse.py

```bash
# 在 C 所在的电脑（NAT 后面）
cd /path/to/ssh_zmq

# 确保依赖已安装
pip install pyzmq opencv-python numpy

# 启动反向版本
python C_real_video_reverse.py
```

**预期输出**：
```
============================================================
服务器 C 启动 - 反向连接模式（真实视频采集）
C 主动连接到 B，适用于 NAT 环境
============================================================

连接到服务器 B: 202.112.113.74
  - 命令端口: 5556
  - 视频端口: 5558

[命令线程] 已连接到 B: 202.112.113.74:5556
[命令线程] 等待接收控制命令...
[视频线程] 已连接到 B: 202.112.113.74:5558
[视频线程] 摄像头已打开，分辨率: 640x480, FPS: 30
[视频] 正在发送帧 30, FPS: 29.8, 大小: 15234 bytes
```

#### 步骤 4：在 A 的电脑启动 A_real_video.py

```bash
# A 不需要修改，直接启动
python A_real_video.py
```

---

## 🔍 工作原理

### 连接建立过程

```
时间线：
1. B 启动，监听端口 5556、5558（等待 C 连接）
2. C 启动，主动连接 B:5556、B:5558（穿透自己的 NAT）
3. A 启动，连接 B:5555、B:5557（接收命令、视频）

数据流：
┌─────┐  命令   ┌─────┐  命令   ┌─────┐
│  A  │ ------> │  B  │ ------> │  C  │
│     │ <------ │     │ <------ │     │
└─────┘  视频   └─────┘  视频   └─────┘

所有连接都是：
- A → B：A 主动连接
- C → B：C 主动连接
- B 只是中转，不需要主动连接任何人
```

### Socket 模式对比

| 方向 | 原始模式 | 反向模式 |
|------|---------|---------|
| A → B 命令 | A(PUSH) → B(PULL) | ✅ 相同 |
| B → C 命令 | B(PUSH) → C(PULL) | **B(PUSH bind) ← C(PULL connect)** |
| C → B 视频 | C(PUB) → B(SUB) | **C(PUSH connect) → B(PULL bind)** |
| B → A 视频 | B(PUB) → A(SUB) | ✅ 相同 |

---

## 🛠️ 方案2：端口转发（需要路由器权限）

### 前提条件
- 你有 C 所在路由器的管理权限
- 路由器支持端口转发功能

### 步骤

#### 1. 获取 C 的内网 IP
```bash
# 在 C 的电脑执行
hostname -I
# 输出: 192.168.1.20
```

#### 2. 获取 C 的公网 IP
```bash
curl ifconfig.me
# 输出: 123.45.67.89
```

#### 3. 配置路由器端口转发

登录路由器（通常是 192.168.1.1 或 192.168.0.1）：

| 外部端口 | 内部 IP | 内部端口 | 协议 |
|---------|---------|---------|------|
| 5556 | 192.168.1.20 | 5556 | TCP |
| 5558 | 192.168.1.20 | 5558 | TCP |

#### 4. 修改 B.py
```python
SERVER_C_HOST = "123.45.67.89"  # C 的公网 IP
```

#### 5. 正常部署
使用原始的 `B.py` 和 `C_real_video.py`，无需反向版本。

---

## 🔧 方案3：frp 内网穿透（推荐备选）

### 优点
- 不需要路由器权限
- 稳定可靠
- 适合长期运行

### 安装 frp

#### 在云服务器 B 上
```bash
# SSH 到服务器
./connect.sh

# 下载 frp
cd /data7/yhx/zmq_middleware
wget https://github.com/fatedier/frp/releases/download/v0.52.0/frp_0.52.0_linux_amd64.tar.gz
tar -xzf frp_0.52.0_linux_amd64.tar.gz
cd frp_0.52.0_linux_amd64

# 配置 frps（服务端）
cat > frps.ini << 'EOF'
[common]
bind_port = 7000
dashboard_port = 7500
dashboard_user = admin
dashboard_pwd = your_password
EOF

# 启动 frps
screen -dmS frps ./frps -c frps.ini
```

#### 在 C 的电脑上
```bash
# 下载 frp
wget https://github.com/fatedier/frp/releases/download/v0.52.0/frp_0.52.0_linux_amd64.tar.gz
tar -xzf frp_0.52.0_linux_amd64.tar.gz
cd frp_0.52.0_linux_amd64

# 配置 frpc（客户端）
cat > frpc.ini << 'EOF'
[common]
server_addr = 202.112.113.74
server_port = 7000

[zmq_command]
type = tcp
local_ip = 127.0.0.1
local_port = 5556
remote_port = 15556

[zmq_video]
type = tcp
local_ip = 127.0.0.1
local_port = 5558
remote_port = 15558
EOF

# 启动 frpc
./frpc -c frpc.ini
```

#### 修改 B.py
```python
SERVER_C_HOST = "127.0.0.1"  # frp 映射到本地
SERVER_C_PORT_COMMAND = 15556  # frp 远程端口
SERVER_C_PORT_VIDEO = 15558
```

#### 启动测试
```bash
# 在 C 的电脑启动原始版本（监听本地端口）
python C_real_video.py

# frp 会将流量转发到 B 服务器
```

---

## 📊 方案对比总结

### 推荐选择

| 你的情况 | 推荐方案 | 理由 |
|---------|---------|------|
| 没有路由器权限 | **方案1：反向连接** | 最简单，只需修改代码 |
| 有路由器权限 | 方案2：端口转发 | 无需修改代码，但需路由器配置 |
| 需要稳定长期运行 | 方案3：frp | 专业工具，稳定可靠 |

### 性能对比

| 方案 | 延迟 | 稳定性 | 部署复杂度 |
|------|------|--------|-----------|
| 反向连接 | 53-93ms | ⭐⭐⭐⭐ | ⭐ 简单 |
| 端口转发 | 53-93ms | ⭐⭐⭐⭐⭐ | ⭐⭐ 中等 |
| frp | 60-100ms | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ 复杂 |

---

## 🚀 快速开始（推荐方案1）

### 一键部署脚本

我来创建一个自动上传反向版本的脚本：

```bash
# 使用反向连接版本部署
./deploy_reverse.sh
```

这个脚本会：
1. ✅ 上传 `B_reverse.py` 到服务器
2. ✅ 在服务器启动 B
3. ✅ 提示你在 C 的电脑启动 `C_real_video_reverse.py`
4. ✅ 提示你在 A 的电脑启动 `A_real_video.py`

---

## 🔍 验证部署成功

### B 服务器日志
```
[线程1-命令] 等待 C 连接: *:5556
[线程2-视频] 等待 C 连接并推送视频: *:5558
```

### C 启动后
```
[命令线程] 已连接到 B: 202.112.113.74:5556  ✅
[视频线程] 已连接到 B: 202.112.113.74:5558  ✅
```

### A 启动后
```
[视频] 收到帧 XXX, FPS: XX.X  ✅
```

---

需要帮助？查看：
- `部署就绪.md` - 完整流程
- `视频延迟与环境配置.md` - 性能优化
- `不同部署场景配置.md` - 其他场景
