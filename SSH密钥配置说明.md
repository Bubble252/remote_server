# 🔑 SSH 密钥配置说明

## 📁 密钥文件位置

密钥文件位于**当前项目目录**（不在 `~/.ssh/` 下）：

```
/home/bubble/桌面/ssh_zmq/
├── capri_yhx_2237          # 目标服务器密钥（202.112.113.74）
├── leo_tmp_2258.txt        # 代理服务器密钥（202.112.113.78）
└── ... 其他文件
```

---

## ✅ 已更新的脚本

所有脚本已更新为使用本地密钥文件：

| 脚本 | 密钥路径 | 状态 |
|------|---------|------|
| `connect.sh` | `./capri_yhx_2237`<br>`./leo_tmp_2258.txt` | ✅ 已更新 |
| `upload_to_server.sh` | `./capri_yhx_2237`<br>`./leo_tmp_2258.txt` | ✅ 已更新 |
| `deploy_reverse.sh` | `./capri_yhx_2237`<br>`./leo_tmp_2258.txt` | ✅ 已更新 |

---

## 🔒 密钥权限检查

当前权限：
```bash
-r-------- (400) capri_yhx_2237
-r-------- (400) leo_tmp_2258.txt
```

✅ **权限正确**（SSH 要求密钥文件权限为 400 或 600）

如果需要修改权限：
```bash
chmod 400 ./capri_yhx_2237
chmod 400 ./leo_tmp_2258.txt
```

---

## 🧪 测试连接

使用新建的测试脚本验证所有连接：

```bash
./test_connection.sh
```

**测试内容**：
1. ✅ 检查密钥文件存在性和权限
2. ✅ 测试代理服务器连接（202.112.113.78:2258）
3. ✅ 测试目标服务器连接（202.112.113.74:2237）
4. ✅ 测试目标目录可访问性

---

## 🔍 连接架构

```
你的电脑 (本地)
├── 密钥: ./leo_tmp_2258.txt
│
↓ SSH 连接
│
代理服务器 (202.112.113.78:2258)
│
↓ SSH 代理转发
│
目标服务器 (202.112.113.74:2237)
├── 密钥: ./capri_yhx_2237
└── 目录: /data7/yhx/zmq_middleware
```

---

## 🚀 使用方法

### 1. SSH 连接到服务器
```bash
./connect.sh
```

等同于：
```bash
ssh -i ./capri_yhx_2237 -p 2237 \
  -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
  root@202.112.113.74
```

### 2. 上传文件（原始版本）
```bash
./upload_to_server.sh
```

### 3. 部署反向版本
```bash
./deploy_reverse.sh
```

---

## ⚠️ 注意事项

### 必须在项目目录运行脚本

所有脚本使用**相对路径** `./` 引用密钥文件，因此：

✅ **正确**：
```bash
cd /home/bubble/桌面/ssh_zmq
./connect.sh
```

❌ **错误**：
```bash
cd /home/bubble/桌面
./ssh_zmq/connect.sh  # 找不到密钥文件
```

### 如果移动密钥文件

如果你将密钥文件移动到 `~/.ssh/` 目录，需要修改所有脚本：

```bash
# 在每个脚本中修改
SSH_KEY="~/.ssh/capri_yhx_2237"
PROXY_KEY="~/.ssh/leo_tmp_2258.txt"
```

但**推荐保持当前配置**（密钥在项目目录），这样：
- ✅ 项目自包含
- ✅ 不污染系统 SSH 配置
- ✅ 便于版本控制（注意 .gitignore 排除密钥）

---

## 🔧 故障排查

### 问题 1：Permission denied (publickey)

**原因**：密钥文件路径错误或权限不对

**解决**：
```bash
# 检查密钥文件
ls -la ./capri_yhx_2237 ./leo_tmp_2258.txt

# 修正权限
chmod 400 ./capri_yhx_2237
chmod 400 ./leo_tmp_2258.txt

# 测试连接
./test_connection.sh
```

### 问题 2：No such file or directory

**原因**：不在项目目录运行脚本

**解决**：
```bash
cd /home/bubble/桌面/ssh_zmq
./connect.sh
```

### 问题 3：Connection timed out

**原因**：网络问题或服务器不可达

**解决**：
```bash
# 测试代理服务器
ping 202.112.113.78

# 测试连接
./test_connection.sh
```

---

## 📋 快速检查清单

在运行部署脚本前，确保：

- [ ] 在项目目录 `/home/bubble/桌面/ssh_zmq`
- [ ] 密钥文件存在：`ls capri_yhx_2237 leo_tmp_2258.txt`
- [ ] 密钥权限正确：400 或 600
- [ ] 运行测试：`./test_connection.sh`
- [ ] 所有测试通过 ✅

---

## 🎯 现在可以开始了！

```bash
# 1. 测试连接
./test_connection.sh

# 2. 部署（选择其一）
./upload_to_server.sh     # 原始版本（A/C 同局域网）
./deploy_reverse.sh       # 反向版本（C 在 NAT 后）⭐

# 3. 或者直接 SSH 连接
./connect.sh
```

所有密钥配置已正确设置！🎉
