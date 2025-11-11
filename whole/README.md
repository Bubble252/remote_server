# 📂 whole 文件夹 - 完整文件列表和使用指南

## 📋 目录概览

本文件夹包含完整的 ZMQ 视频流传输和 LeRobot 数据收集系统，支持两种部署方案。

---

## 📁 文件分类

### 🔍 1. 检测脚本（必看！）

| 文件名 | 用途 | 使用时机 |
|--------|------|---------|
| `quick_check_docker.sh` ⚡ | 快速检测服务器是否在 Docker 中 | **第一步必做** |
| `check_server_environment.sh` 🔍 | 完整环境检测（Docker、端口、防火墙等） | 详细故障排查 |

**推荐流程：**
```bash
# 第一步：快速检测
./quick_check_docker.sh

# 如果需要详细信息
./check_server_environment.sh
```

---

### 📚 2. 指南文档

| 文件名 | 内容 | 何时查看 |
|--------|------|---------|
| `环境检测与方案选择指南.md` 📖 | **总指南**：如何根据检测结果选择方案 | 开始之前必读 |
| `目标服务器部署指南.md` 🚀 | 方案 B：独立主机部署（不需要 SSH 隧道） | 目标服务器部署 |
| `操作指南final.md` 📝 | 方案 A：Docker 部署（需要 SSH 隧道） | 跳板机部署 |
| `B文件对比说明.md` 📊 | B_reverse.py vs B_reverse_whole.py 对比 | 选择服务器版本 |
| `LeRobot数据集存储格式说明.md` 💾 | 数据集存储格式详解 | 了解数据格式 |
| `数据集使用示例.md` 🎓 | 如何使用保存的数据集 | 数据分析时 |

---

### 🖥️ 3. 服务器端（B）

| 文件名 | 版本 | 功能 | 适用场景 |
|--------|------|------|---------|
| `B_reverse.py` | 简单版 | 仅转发视频，不保存数据 | 测试、调试 |
| `B_reverse_whole.py` | 完整版 | 转发视频 + 保存 LeRobot 数据集 | 生产、数据收集 |

**对比：**
- `B_reverse.py`: 128 行，简单快速
- `B_reverse_whole.py`: 550+ 行，功能完整

---

### 💻 4. 客户端（A 和 C）

#### 方案 A - Docker 服务器（需要 SSH 隧道）

| 文件名 | 角色 | 连接地址 |
|--------|------|---------|
| `A_real_video.py` | 视频显示 + 发送命令 | `localhost`（通过隧道） |
| `C_real_video_reverse.py` | 摄像头采集 + 发送视频 | `localhost`（通过隧道） |

#### 方案 B - 独立主机（不需要 SSH 隧道）

| 文件名 | 角色 | 连接地址 |
|--------|------|---------|
| `A_real_video_target.py` | 视频显示 + 发送命令 | `202.112.113.74`（直连） |
| `C_real_video_reverse_target.py` | 摄像头采集 + 发送数据 | `202.112.113.74`（直连） |

---

### 🚀 5. 部署脚本

| 文件名 | 目标服务器 | 部署内容 | 适用方案 |
|--------|-----------|---------|---------|
| `deploy_to_jumphost.sh` | 跳板机（Docker） | `B_reverse.py` | 方案 A |
| `deploy_to_target_server.sh` | 目标服务器（独立主机） | `B_reverse_whole.py` | 方案 B |

---

### ⚡ 6. 快捷脚本

| 文件名 | 功能 | 使用场景 |
|--------|------|---------|
| `quick_start_target.sh` | 一键启动 A 和 C 客户端（目标服务器版本） | 方案 B 快速启动 |
| `stop_clients.sh` | 停止所有客户端进程 | 结束测试 |

---

### 🛠️ 7. 工具脚本

| 文件名 | 功能 |
|--------|------|
| `view_dataset.py` | 查看保存的 LeRobot 数据集 |

---

### 🔑 8. SSH 密钥

| 文件名 | 用途 |
|--------|------|
| `leo_tmp_2258.txt` | 跳板机（202.112.113.78:2258）SSH 密钥 |
| `capri_yhx_2237` | 目标服务器（202.112.113.74:2237）SSH 密钥 |

---

## ⚠️ 重要发现：两个服务器都在 Docker 中！

**检测结果（2025年11月11日）：**
- ✅ 跳板机（202.112.113.78:2258）：**Docker 容器**
- ✅ 目标服务器（202.112.113.74:2237）：**Docker 容器**

**结论**：两个服务器都需要使用 **SSH 隧道**！

详细检测结果见：`检测结果与部署建议.md`

---

## 🎯 快速开始流程

### 完整流程图（已更新）

```
开始
  │
  ├─ 步骤 1: 运行检测（已完成✅）
  │   └─> ./quick_check_docker.sh
  │       结果: 两个服务器都是 Docker 容器
  │
  ├─ 步骤 2: 准备目标服务器访问（如果需要）
  │   └─> ./setup_target_server_access.sh
  │
  ├─ 步骤 3: 选择部署方案
  │   ├─> 测试 ──> 跳板机 + B_reverse.py
  │   └─> 生产 ──> 目标服务器 + B_reverse_whole.py
  │
  ├─ 方案 A (Docker + SSH 隧道)
  │   ├─> ./deploy_to_jumphost.sh
  │   ├─> 启动 SSH 隧道
  │   ├─> python A_real_video.py
  │   └─> python C_real_video_reverse.py
  │
  └─ 方案 B (独立主机 + 直连)
      ├─> ./deploy_to_target_server.sh
      ├─> 配置防火墙（如果需要）
      ├─> python A_real_video_target.py
      └─> python C_real_video_reverse_target.py
```

---

### 方案 A：Docker 服务器（跳板机）

```bash
# 1. 检测
./quick_check_docker.sh
# 结果: DOCKER

# 2. 部署
./deploy_to_jumphost.sh

# 3. 启动 SSH 隧道（新终端）
ssh -i ./leo_tmp_2258.txt -p 2258 \
    -L 5555:localhost:5555 -L 5556:localhost:5556 \
    -L 5557:localhost:5557 -L 5558:localhost:5558 \
    root@202.112.113.78

# 4. 登录跳板机启动 B（在 SSH 隧道终端）
cd /root/zmq_middleware
./start_b.sh

# 5. 启动 A 客户端（新终端）
python A_real_video.py

# 6. 启动 C 客户端（新终端）
python C_real_video_reverse.py
```

**特点：**
- ✅ 适合测试
- ⚠️ 需要 SSH 隧道
- ⚠️ 延迟 80-150ms
- ❌ 不保存数据集

---

### 方案 B：独立主机（目标服务器）

```bash
# 1. 检测
./quick_check_docker.sh
# 结果: HOST

# 2. 上传密钥到跳板机
scp -i ./leo_tmp_2258.txt -P 2258 \
    ./capri_yhx_2237 root@202.112.113.78:/root/.ssh/

# 3. 部署
./deploy_to_target_server.sh

# 4. 登录目标服务器启动 B
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78
ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74
cd /data7/yhx/lerobot_data_collection
./start_b_whole.sh

# 5. 配置防火墙（如果连接失败）
firewall-cmd --zone=public --add-port=5555-5558/tcp --permanent
firewall-cmd --reload

# 6. 本地启动 A 和 C（不需要 SSH 隧道！）
# 方式1: 手动启动
python A_real_video_target.py
python C_real_video_reverse_target.py

# 方式2: 一键启动
./quick_start_target.sh
```

**特点：**
- ✅ 适合生产
- ✅ 不需要 SSH 隧道
- ✅ 延迟 40-70ms
- ✅ 自动保存 LeRobot 数据集

---

## 📊 两种方案对比表

| 特性 | 方案 A (Docker) | 方案 B (独立主机) |
|------|----------------|------------------|
| **服务器环境** | Docker 容器 | 独立主机 |
| **检测结果** | `DOCKER` | `HOST` |
| **SSH 隧道** | ✅ 必需 | ❌ 不需要 |
| **连接地址** | `localhost` | `202.112.113.74` |
| **延迟** | 80-150ms | 40-70ms |
| **部署脚本** | `deploy_to_jumphost.sh` | `deploy_to_target_server.sh` |
| **B 服务器** | `B_reverse.py` | `B_reverse_whole.py` |
| **A 客户端** | `A_real_video.py` | `A_real_video_target.py` |
| **C 客户端** | `C_real_video_reverse.py` | `C_real_video_reverse_target.py` |
| **数据保存** | ❌ | ✅ LeRobot 格式 |
| **防火墙配置** | ❌ 不需要 | ✅ 需要开放端口 |
| **快捷脚本** | - | `quick_start_target.sh` |
| **适用场景** | 测试、调试 | 生产、数据收集 |
| **配置复杂度** | 中等（需要隧道） | 简单（直连） |

---

## 🔧 常用命令速查

### 检测命令

```bash
# 快速检测
./quick_check_docker.sh

# 完整检测（跳板机）
./check_server_environment.sh
# 选择: 1

# 完整检测（目标服务器）
./check_server_environment.sh
# 选择: 2

# 检测两者
./check_server_environment.sh
# 选择: 3
```

---

### 部署命令

```bash
# 部署到跳板机（Docker）
./deploy_to_jumphost.sh

# 部署到目标服务器（独立主机）
./deploy_to_target_server.sh
```

---

### 启动命令

```bash
# 方案 A: SSH 隧道（跳板机）
ssh -i ./leo_tmp_2258.txt -p 2258 \
    -L 5555:localhost:5555 -L 5556:localhost:5556 \
    -L 5557:localhost:5557 -L 5558:localhost:5558 \
    root@202.112.113.78

# 方案 A: 启动客户端
python A_real_video.py
python C_real_video_reverse.py

# 方案 B: 启动客户端（不需要隧道）
python A_real_video_target.py
python C_real_video_reverse_target.py

# 方案 B: 一键启动
./quick_start_target.sh

# 停止所有客户端
./stop_clients.sh
```

---

### 服务器管理命令

```bash
# 登录跳板机
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78

# 从跳板机登录目标服务器
ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74

# 启动 B 服务器（前台）
./start_b.sh          # 跳板机
./start_b_whole.sh    # 目标服务器

# 启动 B 服务器（后台）
./start_b_background.sh

# 查看日志
./view_logs.sh

# 停止 B 服务器
./stop_b_whole.sh
```

---

### 数据集查看命令

```bash
# 查看数据集信息
python view_dataset.py --action info --repo-id real_robot_online_data

# 列出所有 episode
python view_dataset.py --action list --repo-id real_robot_online_data

# 查看特定 episode
python view_dataset.py --action show --repo-id real_robot_online_data --episode 0
```

---

## 📖 推荐阅读顺序

1. **第一次使用：**
   - `环境检测与方案选择指南.md` - 了解整体流程
   - 运行 `./quick_check_docker.sh` - 检测服务器环境
   - 根据结果选择方案 A 或 B

2. **方案 A（Docker）：**
   - `操作指南final.md` - 原始操作指南
   - 使用 `deploy_to_jumphost.sh` 部署
   - 使用 `A_real_video.py` 和 `C_real_video_reverse.py`

3. **方案 B（独立主机）：**
   - `目标服务器部署指南.md` - 详细部署步骤
   - 使用 `deploy_to_target_server.sh` 部署
   - 使用 `A_real_video_target.py` 和 `C_real_video_reverse_target.py`

4. **了解服务器版本：**
   - `B文件对比说明.md` - B_reverse.py vs B_reverse_whole.py

5. **数据收集：**
   - `LeRobot数据集存储格式说明.md` - 了解数据格式
   - `数据集使用示例.md` - 学习如何使用数据

---

## ⚠️ 重要提示

### 1. 先检测，再部署

**错误做法：**
```bash
# ❌ 直接部署，不检测
./deploy_to_target_server.sh
```

**正确做法：**
```bash
# ✅ 先检测
./quick_check_docker.sh

# 根据结果选择部署脚本
# Docker -> deploy_to_jumphost.sh
# 独立主机 -> deploy_to_target_server.sh
```

---

### 2. 文件对应关系

| 服务器类型 | 部署脚本 | B 服务器 | A 客户端 | C 客户端 |
|-----------|---------|---------|---------|---------|
| Docker | `deploy_to_jumphost.sh` | `B_reverse.py` | `A_real_video.py` | `C_real_video_reverse.py` |
| 独立主机 | `deploy_to_target_server.sh` | `B_reverse_whole.py` | `A_real_video_target.py` | `C_real_video_reverse_target.py` |

**不要混用！**

---

### 3. SSH 密钥权限

```bash
# 确保密钥权限正确
chmod 400 leo_tmp_2258.txt
chmod 400 capri_yhx_2237
```

---

### 4. 端口冲突

如果同时运行方案 A 和方案 B，可能会有端口冲突。建议：
- 测试时只运行一个方案
- 或修改端口号

---

## 🎓 学习路径

### 初级（测试）

```bash
1. 运行 ./quick_check_docker.sh
2. 如果是 Docker，使用方案 A
3. 部署简单版本（B_reverse.py）
4. 观察视频流和延迟
5. 熟悉系统架构
```

---

### 中级（优化）

```bash
1. 了解 B_reverse.py 和 B_reverse_whole.py 的区别
2. 尝试调整视频质量和分辨率
3. 监控延迟变化
4. 理解 ZMQ 模式（PUSH-PULL, PUB-SUB）
```

---

### 高级（生产）

```bash
1. 检测目标服务器是否支持直连
2. 部署完整版本（B_reverse_whole.py）
3. 配置防火墙
4. 集成真实机器人数据
5. 收集 LeRobot 训练数据集
6. 使用 view_dataset.py 分析数据
```

---

## 🐛 故障排除

### 问题 1: 检测脚本无法执行

```bash
# 解决：添加执行权限
chmod +x *.sh
```

---

### 问题 2: SSH 连接失败

```bash
# 检查密钥权限
chmod 400 leo_tmp_2258.txt
chmod 400 capri_yhx_2237

# 测试连接
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78
```

---

### 问题 3: 端口连接失败

```bash
# 1. 运行完整检测
./check_server_environment.sh

# 2. 检查防火墙
# 在服务器上:
firewall-cmd --list-ports

# 3. 开放端口
firewall-cmd --zone=public --add-port=5555-5558/tcp --permanent
firewall-cmd --reload
```

---

### 问题 4: 视频无法显示

```bash
# 检查 OpenCV 安装
python3 -c "import cv2; print(cv2.__version__)"

# 如果缺失
pip install opencv-python
```

---

## 📞 获取帮助

1. **查看日志：**
   - 服务器端：`./view_logs.sh`
   - 客户端：终端输出

2. **运行完整检测：**
   ```bash
   ./check_server_environment.sh
   ```

3. **查看文档：**
   - 所有 `.md` 文件都包含详细说明

---

## ✅ 总结

**whole 文件夹提供：**
- ✅ 完整的检测工具
- ✅ 两套部署方案
- ✅ 详细的文档说明
- ✅ 便捷的快捷脚本
- ✅ 从测试到生产的完整流程

**开始使用：**
```bash
# 第一步
./quick_check_docker.sh

# 第二步
阅读 环境检测与方案选择指南.md

# 第三步
根据检测结果选择方案并部署
```

祝你使用愉快！🚀
