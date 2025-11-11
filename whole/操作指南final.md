
# 🚀 完整操作指南（目标服务器部署）

## 步骤 1：部署到目标服务器

```bash
# 部署 B_reverse_whole.py 和启动脚本
./deploy_to_target_server.sh
```

## 步骤 2：创建 SSH 隧道

**两个服务器都在 Docker 容器中，必须使用 SSH 隧道！**

### 方式 A：一步到位 - 隧道+登录（推荐 ✅）

```bash
# 创建隧道、自动进入目标目录、提示可用命令
./tunnel_and_start.sh

# 进入后会显示可用命令，然后选择：
./start_b_whole.sh       # 前台运行（看日志）
# 或
./start_b_background.sh  # 后台运行
```

**优点**：隧道和登录一起，简单直接  
**注意**：退出 SSH 后隧道会自动关闭

---

### 方式 B：后台隧道（适合长期运行）

```bash
# 1. 在后台创建隧道（不登录）
./create_tunnel_background.sh

# 2. 在新终端登录服务器
./connect.sh

# 3. 在服务器上启动 B
cd /data7/yhx/lerobot_data_collection
./start_b_background.sh  # 或 ./start_b_whole.sh
```

**优点**：隧道持久运行，不会因为 SSH 断开而关闭  
**断开隧道**：`pkill -f 'ssh.*5555:localhost:5555'`

---

### 方式 C：手动命令（灵活控制）

```bash
# 创建隧道并登录
ssh -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 -L 5556:localhost:5556 \
    -L 5557:localhost:5557 -L 5558:localhost:5558 \
    root@202.112.113.74

# 在 SSH 会话中启动 B
cd /data7/yhx/lerobot_data_collection
./start_b_whole.sh
```

---

### ⚠️ 常见问题

**端口已被占用？**
```bash
# 清理旧隧道
pkill -f 'ssh.*5555:localhost:5555'
```

**不要使用 -J 方式**（会要求输入密码）
```bash
# ❌ 错误
ssh -J root@202.112.113.78:2258 -i ./capri_yhx_2237 ...
# 原因：-J 无法为跳板机指定密钥
```

## 步骤 3：验证隧道

在**新终端**运行：

```bash
# 检查端口监听
netstat -an | grep LISTEN | grep -E "5555|5556|5557|5558"

# 或者使用验证脚本
chmod +x verify_tunnel.sh
./verify_tunnel.sh
```



## 步骤 4：启动客户端

在 A、C 两台电脑上运行（连接 localhost，通过 SSH 隧道）

```bash
# 终端 2 - 启动 A 客户端
conda activate lerobot_recieve
python A_real_video.py

# 终端 3 - 启动 C 客户端
conda activate lerobot_recieve
python C_real_video_reverse.py
```

## 📊 完整终端布局

```
终端 1: SSH 隧道 + B 服务器
    └─> ./create_tunnel.sh
        └─> cd /data7/yhx/lerobot_data_collection && ./start_b_whole.sh

终端 2: A 客户端
    └─> python A_real_video.py

终端 3: C 客户端
    └─> python C_real_video_reverse.py
```

## 🎯 快速启动命令

### 方案 1：一步到位（推荐新手）

```bash
# 1. 部署（第一次）
./deploy_to_target_server.sh

# 2. 创建隧道并启动 B（一个命令搞定）
./tunnel_and_start.sh
# 进入后执行：./start_b_whole.sh

# 3. 新终端 - 启动 A
python A_real_video.py

# 4. 新终端 - 启动 C
python C_real_video_reverse.py
```

### 方案 2：后台隧道（推荐长期运行）

```bash
# 1. 创建后台隧道
./create_tunnel_background.sh

# 2. 登录并启动 B
./connect.sh
cd /data7/yhx/lerobot_data_collection && ./start_b_background.sh

# 3-4. 启动 A 和 C（同上）
```

---

## 📝 旧方案（跳板机测试）

<details>
<summary>点击展开跳板机部署方案（仅用于简单测试）</summary>

### 推送到跳板机

```bash
./deploy_to_jumphost.sh
```

### 创建隧道到跳板机

```bash
ssh -i ./leo_tmp_2258.txt -p 2258 \
    -L 5555:localhost:5555 -L 5556:localhost:5556 \
    -L 5557:localhost:5557 -L 5558:localhost:5558 \
    root@202.112.113.78

# 在 SSH 会话中运行
cd /root/zmq_middleware
./start_b.sh
```

### 验证隧道

```bash
sleep 2 && for port in 5555 5556 5557 5558; do 
    echo -n "测试端口 $port: "; 
    nc -zv -w 2 localhost $port 2>&1 | grep -q succeeded && echo "✅ 隧道已建立" || echo "⏳ 等待中"; 
done
```

</details>

