# SCP 命令格式对比

## ❌ 错误的格式（之前的 deploy_reverse.sh）

```bash
scp -o ProxyCommand="ssh -W %h:%p -i $PROXY_KEY root@$PROXY_HOST:$PROXY_PORT" \
    B_reverse.py zmq_base.py \
    root@$REMOTE_HOST:$REMOTE_DIR/
```

### 问题
1. ❌ `-o ProxyCommand="..."` 中 `$PROXY_HOST:$PROXY_PORT` 格式错误
   - SSH 的 `-p` 参数和主机名应该分开
   - 不应该用 `host:port` 的格式
2. ❌ 缺少 `-i "$SSH_KEY"` 和 `-P "$REMOTE_PORT"`
3. ❌ ProxyCommand 中的变量顺序错误

**错误信息**：
```
ssh: Could not resolve hostname 202.112.113.78:2258: Name or service not known
```
因为 SSH 把 `202.112.113.78:2258` 当成了一个主机名，而不是主机+端口。

---

## ✅ 正确的格式（upload_to_server.sh）

```bash
scp -i "$SSH_KEY" -P "$REMOTE_PORT" \
    -o "ProxyCommand ssh -i $PROXY_KEY -p $PROXY_PORT -W %h:%p $REMOTE_USER@$PROXY_HOST" \
    B.py zmq_base.py server_start.sh \
    $REMOTE_USER@$REMOTE_HOST:$REMOTE_DIR/
```

### 要点
1. ✅ `-i "$SSH_KEY"` - 指定目标服务器的密钥
2. ✅ `-P "$REMOTE_PORT"` - 指定目标服务器的端口（scp 用大写 -P）
3. ✅ ProxyCommand 内部：
   - `-i $PROXY_KEY` - 代理服务器的密钥
   - `-p $PROXY_PORT` - 代理服务器的端口（ssh 用小写 -p）
   - `-W %h:%p` - 端口转发
   - `$REMOTE_USER@$PROXY_HOST` - 代理服务器地址

---

## 📋 关键差异

| 参数 | 错误版本 | 正确版本 | 说明 |
|------|---------|---------|------|
| 目标服务器密钥 | ❌ 缺失 | `-i "$SSH_KEY"` | 必需 |
| 目标服务器端口 | ❌ 缺失 | `-P "$REMOTE_PORT"` | scp 用大写 -P |
| ProxyCommand 格式 | `host:port` ❌ | `-p $PROXY_PORT ... $PROXY_HOST` ✅ | 端口和主机分开 |
| 代理密钥 | 在引号内 ❌ | 在引号外 ✅ | Shell 变量展开 |

---

## 🔧 SSH vs SCP 端口参数

### SSH 命令
```bash
ssh -p 2258 -i key.txt root@host  # 小写 -p
```

### SCP 命令
```bash
scp -P 2237 -i key.txt file root@host:/path/  # 大写 -P
```

**记忆技巧**：
- SCP 的 **P** 是大写 = **P**rotocol (FTP 风格)
- SSH 的 **p** 是小写 = **p**ort (标准风格)

---

## 🎯 ProxyCommand 详解

### 完整语法
```bash
-o "ProxyCommand ssh -i <代理密钥> -p <代理端口> -W %h:%p <用户>@<代理主机>"
```

### 参数说明
- `-i <代理密钥>` - 连接代理服务器的密钥
- `-p <代理端口>` - 代理服务器的 SSH 端口（小写 p）
- `-W %h:%p` - 端口转发标志
  - `%h` - 目标主机（由外层 scp/ssh 提供）
  - `%p` - 目标端口（由外层 scp/ssh 提供）
- `<用户>@<代理主机>` - 代理服务器地址

### 示例
```bash
# 通过 202.112.113.78:2258 连接到 202.112.113.74:2237
scp -P 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -i ./capri_yhx_2237 \
    file.txt \
    root@202.112.113.74:/path/
```

**数据流**：
```
本地 → (leo_tmp_2258.txt) → 202.112.113.78:2258 → 202.112.113.74:2237 ← (capri_yhx_2237)
```

---

## ✅ 已修复的文件

### deploy_reverse.sh

**修复前**：
```bash
scp -o ProxyCommand="ssh -W %h:%p -i $PROXY_KEY root@$PROXY_HOST:$PROXY_PORT" \
    B_reverse.py ... \
    root@$REMOTE_HOST:$REMOTE_DIR/
```

**修复后**：
```bash
scp -i "$SSH_KEY" -P "$REMOTE_PORT" \
    -o "ProxyCommand ssh -i $PROXY_KEY -p $PROXY_PORT -W %h:%p root@$PROXY_HOST" \
    B_reverse.py zmq_base.py server_start.sh \
    root@$REMOTE_HOST:$REMOTE_DIR/
```

### 同时添加了缺失的变量
```bash
REMOTE_PORT="2237"
REMOTE_USER="root"
```

---

## 🚀 现在可以使用

```bash
./deploy_reverse.sh
```

应该成功上传！🎉
