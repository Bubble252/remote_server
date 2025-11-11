# 🔗 SSH 隧道开启方法

## 三种方式对比

| 方式 | 命令 | 隧道生命周期 | 适用场景 |
|------|------|--------------|----------|
| **A. 一步到位** | `./tunnel_and_start.sh` | SSH 断开即关闭 | 快速测试、临时使用 |
| **B. 后台隧道** | `./create_tunnel_background.sh` | 持久运行 | 长期运行、稳定部署 |
| **C. 手动命令** | 完整 ssh 命令 | 看是否加 `-f -N` | 灵活控制 |

---

## 方式 A：一步到位 ✅ 推荐新手

**一个命令搞定隧道+登录+提示**

```bash
./tunnel_and_start.sh
```

**会发生什么：**
1. 创建 SSH 隧道（4 个端口：5555-5558）
2. 自动登录到目标服务器
3. 自动进入 `/data7/yhx/lerobot_data_collection` 目录
4. 显示可用命令提示

**然后你只需要：**
```bash
# 在 SSH 会话中执行
./start_b_whole.sh       # 前台运行（看日志）
# 或
./start_b_background.sh  # 后台运行
```

**退出时：**
- 输入 `exit` 或按 `Ctrl+D`
- 隧道会自动关闭

---

## 方式 B：后台隧道 ✅ 推荐生产

**隧道持久运行，不受 SSH 断开影响**

### 步骤 1：创建后台隧道

```bash
./create_tunnel_background.sh
```

**输出示例：**
```
🚀 创建后台隧道...

✅ 隧道已在后台启动

🔍 验证端口...
  ✅ 端口 5555: 正在监听
  ✅ 端口 5556: 正在监听
  ✅ 端口 5557: 正在监听
  ✅ 端口 5558: 正在监听

✅ 隧道验证成功! (PID: 12345)

💡 接下来：
   1. 在新终端登录服务器: ./connect.sh
   2. 启动 B: cd /data7/yhx/lerobot_data_collection && ./start_b_whole.sh
```

### 步骤 2：登录服务器（新终端）

```bash
./connect.sh
```

### 步骤 3：启动 B 服务器

```bash
cd /data7/yhx/lerobot_data_collection
./start_b_background.sh  # 后台运行
# 或
./start_b_whole.sh       # 前台运行（看日志）
```

### 断开后台隧道

```bash
pkill -f 'ssh.*5555:localhost:5555'
```

---

## 方式 C：手动命令（高级用户）

### C1. 登录模式（隧道跟随 SSH）

```bash
ssh -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 \
    -L 5556:localhost:5556 \
    -L 5557:localhost:5557 \
    -L 5558:localhost:5558 \
    root@202.112.113.74
```

### C2. 后台模式（隧道持久）

```bash
ssh -f -N \
    -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 \
    -L 5556:localhost:5556 \
    -L 5557:localhost:5557 \
    -L 5558:localhost:5558 \
    root@202.112.113.74
```

**参数说明：**
- `-f`: 后台运行
- `-N`: 不执行远程命令（纯隧道）
- `-L 5555:localhost:5555`: 端口转发
- `-o "ProxyCommand ..."`: 通过跳板机

---

## 🛠️ 常用操作

### 检查隧道是否运行

```bash
ss -tln | grep -E ":(5555|5556|5557|5558).*LISTEN"
```

**有输出** = 隧道正在运行  
**无输出** = 隧道未运行

### 查看隧道进程

```bash
ps aux | grep 'ssh.*5555:localhost:5555' | grep -v grep
```

### 清理所有隧道

```bash
pkill -f 'ssh.*5555:localhost:5555'
```

### 端口已占用？

```bash
# 查看谁占用了端口
lsof -i :5555

# 强制清理
pkill -f 'ssh.*5555:localhost:5555'
sleep 1

# 重新创建
./create_tunnel_background.sh
```

---

## ⚠️ 常见错误

### 1. "Address already in use"

**原因**：端口被占用  
**解决**：
```bash
pkill -f 'ssh.*5555:localhost:5555'
```

### 2. "Permission denied (publickey)"

**原因**：密钥权限或路径错误  
**检查**：
```bash
ls -la leo_tmp_2258.txt capri_yhx_2237
# 应该显示 -r-------- (权限 400)
```

**修复**：
```bash
chmod 400 ./leo_tmp_2258.txt ./capri_yhx_2237
```

### 3. "Connection refused"

**原因**：目标服务器未启动或网络问题  
**检查**：
```bash
# 测试跳板机连接
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 "echo OK"

# 测试目标服务器连接
./connect.sh
```

---

## 🎯 推荐使用场景

| 场景 | 推荐方式 | 原因 |
|------|----------|------|
| 快速测试 | 方式 A | 简单快速，一步到位 |
| 开发调试 | 方式 A | 可以看到实时日志 |
| 生产环境 | 方式 B | 隧道稳定，不受 SSH 断开影响 |
| 自动化脚本 | 方式 B | 适合写入启动脚本 |
| 临时排查 | 方式 C | 灵活控制参数 |

---

## 📝 完整流程示例

### 首次部署

```bash
# 1. 部署文件到目标服务器
./deploy_to_target_server.sh

# 2. 创建后台隧道
./create_tunnel_background.sh

# 3. 登录并启动 B
./connect.sh
cd /data7/yhx/lerobot_data_collection
./start_b_background.sh

# 4. 本地启动 A 和 C
python A_real_video.py      # 新终端
python C_real_video_reverse.py  # 新终端
```

### 日常使用（隧道已存在）

```bash
# 检查隧道
ss -tln | grep 5555

# 如果没有，重新创建
./create_tunnel_background.sh

# 登录启动 B
./connect.sh
cd /data7/yhx/lerobot_data_collection
./start_b_background.sh

# 启动 A 和 C
python A_real_video.py
python C_real_video_reverse.py
```

### 停止所有服务

```bash
# 1. 停止 A 和 C（Ctrl+C）

# 2. 停止 B
./connect.sh
cd /data7/yhx/lerobot_data_collection
./stop_b_whole.sh

# 3. 关闭隧道
pkill -f 'ssh.*5555:localhost:5555'
```
