# 去掉SSH隧道 - 详细实施方案

## 🎯 目标：从 80-150ms 降低到 40-80ms

---

## 📊 问题分析

### 当前架构（使用SSH隧道）

```
┌─────────┐                           ┌──────────────────┐                          ┌─────────┐
│    C    │                           │   跳板机Docker   │                          │    A    │
│ (本地)  │                           │ 202.112.113.78   │                          │ (本地)  │
└────┬────┘                           └────────┬─────────┘                          └────┬────┘
     │                                         │                                         │
     │ ①发送视频到localhost:5558               │                                         │
     │    (实际通过SSH隧道)                    │                                         │
     └─────────────────────────────────────────┤                                         │
                                               │                                         │
       SSH隧道加密 (10-30ms) ──────────────────┤                                         │
                                               │                                         │
                                          ┌────▼────┐                                    │
                                          │ B进程   │                                    │
                                          │ 转发    │                                    │
                                          └────┬────┘                                    │
                                               │                                         │
       SSH隧道加密 (10-30ms) ──────────────────┤                                         │
                                               │                                         │
                                               └─────────────────────────────────────────┘
                                                         ②返回视频到localhost:5557
                                                            (实际通过SSH隧道)
```

**性能瓶颈**：
- 双向SSH加密/解密：20-60ms
- 数据需要经过：本地 → SSH → Docker容器 → SSH → 本地
- 每个数据包都要加密解密两次

---

## 🚀 方案A：Docker端口映射（推荐，效果最好）

### A.1 原理

让Docker容器的端口直接暴露到宿主机公网IP，不再需要SSH隧道。

```
┌─────────┐                           ┌──────────────────┐                          ┌─────────┐
│    C    │                           │   跳板机Docker   │                          │    A    │
│ (本地)  │                           │ 202.112.113.78   │                          │ (本地)  │
└────┬────┘                           └────────┬─────────┘                          └────┬────┘
     │                                         │                                         │
     │ 直接连接到 202.112.113.78:5558          │                                         │
     │ (公网IP, 无SSH加密)                     │                                         │
     └─────────────────────────────────────────┤                                         │
                                               │                                         │
                                          ┌────▼────┐                                    │
                                          │ B进程   │                                    │
                                          │ 转发    │                                    │
                                          └────┬────┘                                    │
                                               │                                         │
                                               └─────────────────────────────────────────┘
                                                         直接连接到 202.112.113.78:5557
```

**优势**：
- ✅ 减少 20-60ms SSH开销
- ✅ 更稳定（没有SSH连接断开风险）
- ✅ 带宽利用率更高

---

### A.2 实施步骤

#### 步骤1: 联系管理员

发送以下请求给跳板机管理员：

```
主题：申请Docker容器端口映射

您好，

我需要在跳板机 202.112.113.78 上运行的Docker容器中开放以下端口：
- 5555/tcp (接收控制命令)
- 5556/tcp (转发控制命令)
- 5557/tcp (视频流推送)
- 5558/tcp (视频流接收)

请求将容器内这4个端口映射到宿主机的相同端口号。

当前容器ID: (在跳板机上运行 docker ps 获取)

用途：ZMQ视频传输中间件

谢谢！
```

#### 步骤2: 管理员操作（提供给管理员参考）

```bash
# 1. 查看当前容器
docker ps
# 找到你的容器ID，假设是 abc123

# 2. 停止容器
docker stop abc123

# 3. 查看容器配置
docker inspect abc123 > container_config.json

# 4. 重新运行容器，添加端口映射
docker run -d \
  -p 5555:5555 \
  -p 5556:5556 \
  -p 5557:5557 \
  -p 5558:5558 \
  --name zmq_container \
  <其他原有参数> \
  <镜像名>

# 5. 验证端口映射
docker port zmq_container
netstat -tlnp | grep -E '5555|5556|5557|5558'
```

#### 步骤3: 修改本地配置

一旦管理员完成端口映射，修改你的配置：

```python
# A_real_video.py
SERVER_B_HOST = "202.112.113.78"  # 从 localhost 改为跳板机公网IP
SERVER_B_PORT_COMMAND = 5555
SERVER_B_PORT_VIDEO = 5557

# C_real_video_reverse.py  
SERVER_B_HOST = "202.112.113.78"  # 从 localhost 改为跳板机公网IP
SERVER_B_PORT_COMMAND = 5556
SERVER_B_PORT_VIDEO = 5558
```

#### 步骤4: 测试连接

```bash
# 在本地测试端口是否可达
nc -zv 202.112.113.78 5555
nc -zv 202.112.113.78 5556
nc -zv 202.112.113.78 5557
nc -zv 202.112.113.78 5558

# 都应该显示 "succeeded"
```

#### 步骤5: 启动系统（不再需要SSH隧道！）

```bash
# 1. 在跳板机上启动B（SSH登录）
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78
cd /root/zmq_middleware
python3 B_reverse.py

# 2. 在本地直接启动C和A（不需要SSH隧道）
# 终端1
conda activate lerobot_recieve
python C_real_video_reverse.py

# 终端2
conda activate lerobot_recieve
python A_real_video.py
```

---

## 🔧 方案B：部署到目标服务器（202.112.113.74）

### B.1 原理

跳板机是Docker容器有限制，改用目标服务器 202.112.113.74（如果它不是容器）。

### B.2 检查目标服务器环境

```bash
# 1. SSH到目标服务器
ssh -i ./capri_yhx_2237 -p 2237 \
  -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
  root@202.112.113.74

# 2. 检查是否是Docker容器
cat /proc/1/cgroup | grep docker

# 如果没有输出 → 不是容器 ✅
# 如果有docker → 还是容器 ❌

# 3. 检查Python和网络
python3 --version
ping -c 3 baidu.com
```

### B.3 部署到目标服务器

你已经有部署脚本了！

```bash
# 方法1：使用现有的部署脚本
./deploy_reverse.sh

# 这会将文件上传到 /data7/yhx/zmq_middleware
```

如果脚本有问题，手动部署：

```bash
# 1. 上传文件
scp -i ./capri_yhx_2237 -P 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    B_reverse.py zmq_base.py \
    root@202.112.113.74:/data7/yhx/zmq_middleware/

# 2. SSH登录
ssh -i ./capri_yhx_2237 -p 2237 \
  -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
  root@202.112.113.74

# 3. 安装依赖
cd /data7/yhx/zmq_middleware
conda activate lerobot_server
pip install pyzmq  # 如果没有的话

# 4. 配置防火墙（如果需要）
sudo ufw allow 5555:5558/tcp
# 或
sudo iptables -I INPUT -p tcp --dport 5555:5558 -j ACCEPT

# 5. 启动B
python B_reverse.py
```

### B.4 修改本地配置

```python
# A_real_video.py
SERVER_B_HOST = "202.112.113.74"  # 目标服务器IP
SERVER_B_PORT_COMMAND = 5555
SERVER_B_PORT_VIDEO = 5557

# C_real_video_reverse.py
SERVER_B_HOST = "202.112.113.74"  # 目标服务器IP
SERVER_B_PORT_COMMAND = 5556
SERVER_B_PORT_VIDEO = 5558
```

### B.5 测试和启动

```bash
# 测试连接
nc -zv 202.112.113.74 5555

# 启动系统（不需要SSH隧道）
# 终端1 - C
python C_real_video_reverse.py

# 终端2 - A
python A_real_video.py
```

---

## 🎯 方案C：临时验证 - 本地测试

在决定方案A或B之前，先在本地测试性能上限：

```bash
# 所有进程都在本地运行

# 终端1 - B
python B_reverse.py

# 终端2 - C
# 修改 SERVER_B_HOST = "localhost"
python C_real_video_reverse.py

# 终端3 - A
# 修改 SERVER_B_HOST = "localhost"
python A_real_video.py
```

**预期延迟**：15-40ms（这是理论最低值）

如果本地测试延迟很低，说明网络和SSH是主要瓶颈，去掉SSH隧道效果会很明显。

---

## 📋 自动化脚本

我帮你创建自动切换脚本：

### 切换到目标服务器模式

```bash
#!/bin/bash
# switch_to_target_server.sh

echo "切换到目标服务器模式 (202.112.113.74)"

# 修改A配置
sed -i 's/SERVER_B_HOST = .*/SERVER_B_HOST = "202.112.113.74"/' A_real_video.py

# 修改C配置
sed -i 's/SERVER_B_HOST = .*/SERVER_B_HOST = "202.112.113.74"/' C_real_video_reverse.py

echo "✅ 配置已更新为目标服务器模式"
echo ""
echo "下一步："
echo "1. 部署B到目标服务器: ./deploy_reverse.sh"
echo "2. 在目标服务器运行B"
echo "3. 本地直接运行C和A（无需SSH隧道）"
```

### 切换回SSH隧道模式

```bash
#!/bin/bash
# switch_to_ssh_tunnel.sh

echo "切换回SSH隧道模式 (localhost)"

sed -i 's/SERVER_B_HOST = .*/SERVER_B_HOST = "localhost"/' A_real_video.py
sed -i 's/SERVER_B_HOST = .*/SERVER_B_HOST = "localhost"/' C_real_video_reverse.py

echo "✅ 配置已更新为SSH隧道模式"
echo ""
echo "下一步："
echo "1. 创建SSH隧道"
echo "2. 本地运行C和A"
```

---

## 🔍 故障排查

### 问题1: 端口无法访问

```bash
# 检查服务器防火墙
sudo ufw status
sudo iptables -L -n | grep 555

# 开放端口
sudo ufw allow 5555:5558/tcp
```

### 问题2: B没有监听正确的接口

```bash
# 在服务器上检查
netstat -tlnp | grep python

# 应该看到:
# 0.0.0.0:5555
# 0.0.0.0:5556
# 0.0.0.0:5557
# 0.0.0.0:5558

# 如果是 127.0.0.1:5555，需要修改B的配置
# B_reverse.py 中确保:
SERVER_B_HOST = "0.0.0.0"  # 不是 "localhost"
```

### 问题3: 网络延迟仍然高

```bash
# 测试到服务器的ping延迟
ping -c 10 202.112.113.74

# 如果ping > 50ms，说明网络本身延迟高
# 考虑使用更近的服务器
```

---

## 📊 预期性能对比

| 模式 | 架构 | 延迟 | 稳定性 |
|------|------|------|--------|
| 当前(SSH隧道) | C→SSH→跳板机Docker→SSH→A | 80-150ms | ⭐⭐⭐ |
| 方案A(端口映射) | C→跳板机Docker(直连)→A | 40-80ms | ⭐⭐⭐⭐⭐ |
| 方案B(目标服务器) | C→目标服务器→A | 40-80ms | ⭐⭐⭐⭐⭐ |
| 本地测试 | C→localhost→A | 15-40ms | ⭐⭐⭐⭐⭐ |

---

## ✅ 推荐行动计划

### 短期（今天就做）
1. **本地测试**验证性能上限
2. 联系管理员询问Docker端口映射可行性

### 中期（1-2天）
1. 如果管理员同意 → 方案A（端口映射）
2. 如果管理员拒绝 → 方案B（目标服务器）

### 长期优化
结合方案A/B + 降低分辨率 → 预期延迟 30-60ms

---

## 🤝 需要我帮你做什么？

1. 📝 生成给管理员的申请邮件模板？
2. 🔧 创建自动部署到目标服务器的脚本？
3. 🧪 创建性能测试脚本对比SSH隧道vs直连？
4. 📋 更新操作指南文档？

告诉我你需要哪个，我立即帮你实现！
