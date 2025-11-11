# 🔍 SSH 隧道验证指南

## 如何验证 SSH 隧道创建成功

当你执行：
```bash
ssh -J root@202.112.113.78:2258 \
    -i ./capri_yhx_2237 -p 2237 \
    -L 5555:localhost:5555 -L 5556:localhost:5556 \
    -L 5557:localhost:5557 -L 5558:localhost:5558 \
    root@202.112.113.74
```

## ✅ 成功的标志

### 1. 成功登录到目标服务器

**看到这样的提示表示连接成功：**
```bash
Welcome to Ubuntu 22.04.4 LTS (GNU/Linux 5.15.0-156-generic x86_64)

 * Documentation:  https://help.ubuntu.com
 * Management:     https://landscape.canonical.com
 * Support:        https://ubuntu.com/pro

This system has been minimized by removing packages and content that are
not required on a system that users do not log into.

To restore this content, you can run the 'unminimize' command.
root@capri_yhx_2237:~#  ← 看到这个提示符就成功了
```

### 2. 检查 SSH 隧道是否建立

**在本地新开一个终端**（不要关闭 SSH 连接），运行：

#### 方法 A：使用 netstat（推荐）
```bash
netstat -an | grep LISTEN | grep -E "5555|5556|5557|5558"
```

**成功的输出示例：**
```
tcp        0      0 127.0.0.1:5555         0.0.0.0:*               LISTEN
tcp        0      0 127.0.0.1:5556         0.0.0.0:*               LISTEN
tcp        0      0 127.0.0.1:5557         0.0.0.0:*               LISTEN
tcp        0      0 127.0.0.1:5558         0.0.0.0:*               LISTEN
tcp6       0      0 ::1:5555               :::*                    LISTEN
tcp6       0      0 ::1:5556               :::*                    LISTEN
tcp6       0      0 ::1:5557               :::*                    LISTEN
tcp6       0      0 ::1:5558               :::*                    LISTEN
```

#### 方法 B：使用 ss（推荐）
```bash
ss -tulnp | grep -E "5555|5556|5557|5558"
```

**成功的输出示例：**
```
tcp   LISTEN 0   128   127.0.0.1:5555   0.0.0.0:*
tcp   LISTEN 0   128   127.0.0.1:5556   0.0.0.0:*
tcp   LISTEN 0   128   127.0.0.1:5557   0.0.0.0:*
tcp   LISTEN 0   128   127.0.0.1:5558   0.0.0.0:*
```

#### 方法 C：使用 lsof
```bash
lsof -i :5555 -i :5556 -i :5557 -i :5558
```

**成功的输出示例：**
```
COMMAND   PID   USER   FD   TYPE DEVICE SIZE/OFF NODE NAME
ssh     12345 bubble    4u  IPv4 123456      0t0  TCP localhost:5555 (LISTEN)
ssh     12345 bubble    5u  IPv4 123457      0t0  TCP localhost:5556 (LISTEN)
ssh     12345 bubble    6u  IPv4 123458      0t0  TCP localhost:5557 (LISTEN)
ssh     12345 bubble    7u  IPv4 123459      0t0  TCP localhost:5558 (LISTEN)
```

### 3. 测试端口连通性

**在本地新终端运行：**

#### 测试端口 5555
```bash
nc -zv localhost 5555
```

**成功输出：**
```
Connection to localhost 5555 port [tcp/*] succeeded!
```

#### 测试所有端口（一次性）
```bash
for port in 5555 5556 5557 5558; do
    nc -zv localhost $port 2>&1 | grep -q succeeded && echo "✅ 端口 $port 可用" || echo "❌ 端口 $port 不可用"
done
```

**成功输出：**
```
✅ 端口 5555 可用
✅ 端口 5556 可用
✅ 端口 5557 可用
✅ 端口 5558 可用
```

### 4. 使用 Python 测试连接

**创建测试脚本 `test_tunnel.py`：**
```python
import socket

ports = [5555, 5556, 5557, 5558]
host = 'localhost'

for port in ports:
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(1)
        result = sock.connect_ex((host, port))
        if result == 0:
            print(f"✅ 端口 {port}: 可连接")
        else:
            print(f"❌ 端口 {port}: 无法连接 (错误码: {result})")
        sock.close()
    except Exception as e:
        print(f"❌ 端口 {port}: 错误 - {e}")
```

**运行：**
```bash
python3 test_tunnel.py
```

**成功输出：**
```
✅ 端口 5555: 可连接
✅ 端口 5556: 可连接
✅ 端口 5557: 可连接
✅ 端口 5558: 可连接
```

### 5. 在 SSH 会话中验证目标服务器

**在 SSH 连接的终端中运行：**

```bash
# 检查当前位置
pwd
# 应该在 /root

# 检查主机名
hostname
# 应该显示: capri_yhx_2237

# 检查部署目录
ls -la /data7/yhx/lerobot_data_collection/
# 应该看到 B_reverse_whole.py 和启动脚本
```

**预期输出：**
```bash
root@capri_yhx_2237:~# pwd
/root

root@capri_yhx_2237:~# hostname
capri_yhx_2237

root@capri_yhx_2237:~# ls -la /data7/yhx/lerobot_data_collection/
total 96
drwxr-xr-x 2 root root  4096 Nov 11 12:48 .
drwxr-xr-x 3 root root  4096 Nov 11 12:40 ..
-rw-r--r-- 1 root root 21234 Nov 11 12:48 B_reverse_whole.py
-rwxr-xr-x 1 root root  1456 Nov 11 12:48 start_b_whole.sh
-rwxr-xr-x 1 root root   256 Nov 11 12:48 start_b_background.sh
-rwxr-xr-x 1 root root   128 Nov 11 12:48 stop_b_whole.sh
-rwxr-xr-x 1 root root   196 Nov 11 12:48 view_logs.sh
```

---

## ❌ 失败的情况

### 情况 1：SSH 连接失败

**错误信息：**
```
ssh: connect to host 202.112.113.78 port 2258: Connection refused
```

**原因**：跳板机无法连接

**解决方案**：
```bash
# 检查跳板机密钥
ls -la leo_tmp_2258.txt

# 测试跳板机连接
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78
```

### 情况 2：ProxyJump 失败

**错误信息：**
```
ssh: Could not resolve hostname 202.112.113.74: Name or service not known
```

**原因**：目标服务器无法通过跳板机访问

**解决方案**：
```bash
# 先登录跳板机
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78

# 再从跳板机测试目标服务器
ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74
```

### 情况 3：端口冲突

**错误信息：**
```
bind [127.0.0.1]:5555: Address already in use
channel_setup_fwd_listener_tcpip: cannot listen to port: 5555
```

**原因**：本地端口已被占用

**解决方案**：
```bash
# 查找占用端口的进程
lsof -i :5555
# 或
netstat -tulnp | grep 5555

# 关闭占用端口的进程
kill <PID>

# 或者换一个端口（不推荐，需要修改客户端配置）
```

---

## 🎯 快速验证流程

### 完整验证步骤（推荐）

1. **执行 SSH 隧道命令**
   ```bash
   ssh -J root@202.112.113.78:2258 \
       -i ./capri_yhx_2237 -p 2237 \
       -L 5555:localhost:5555 -L 5556:localhost:5556 \
       -L 5557:localhost:5557 -L 5558:localhost:5558 \
       root@202.112.113.74
   ```

2. **看到目标服务器提示符** ✅
   ```
   root@capri_yhx_2237:~#
   ```

3. **保持 SSH 连接，打开新终端**

4. **验证本地端口**
   ```bash
   netstat -an | grep LISTEN | grep -E "5555|5556|5557|5558"
   ```
   
   应该看到 4 个端口都在 LISTEN 状态 ✅

5. **测试端口连通性**
   ```bash
   for port in 5555 5556 5557 5558; do
       nc -zv localhost $port 2>&1 | grep -q succeeded && echo "✅ 端口 $port 可用" || echo "❌ 端口 $port 不可用"
   done
   ```
   
   所有端口都应该显示 ✅

6. **在 SSH 会话中启动 B 服务器**
   ```bash
   cd /data7/yhx/lerobot_data_collection
   ./start_b_whole.sh
   ```
   
   应该看到服务器启动信息 ✅

7. **验证完成** 🎉

---

## 📝 验证检查清单

- [ ] SSH 成功登录到目标服务器（看到 `root@capri_yhx_2237:~#`）
- [ ] 本地端口 5555-5558 都在 LISTEN 状态
- [ ] 所有端口都可以连接（nc 测试通过）
- [ ] 目标服务器上有 B_reverse_whole.py 和启动脚本
- [ ] 可以在目标服务器上启动 B 服务器
- [ ] B 服务器显示所有依赖库都已安装

如果以上全部 ✅，说明 SSH 隧道创建成功！🎉

---

## 🚀 下一步

SSH 隧道验证成功后：

1. **在 SSH 会话中启动 B 服务器**
   ```bash
   cd /data7/yhx/lerobot_data_collection
   ./start_b_whole.sh
   ```

2. **在本地启动 A 客户端**（新终端）
   ```bash
   cd /home/bubble/桌面/ssh_zmq/whole
   python A_real_video.py
   ```

3. **在本地启动 C 客户端**（新终端）
   ```bash
   cd /home/bubble/桌面/ssh_zmq/whole
   python C_real_video_reverse.py
   ```

4. **开始数据收集** 🎉
