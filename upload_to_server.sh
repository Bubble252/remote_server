#!/bin/bash
# upload_to_server.sh - 上传 B 服务器代码到远程服务器

# 远程服务器配置
REMOTE_HOST="202.112.113.74"
REMOTE_PORT="2237"
REMOTE_USER="root"
REMOTE_DIR="/data7/yhx/zmq_middleware"  # /data7/yhx 已确认存在
SSH_KEY="./capri_yhx_2237"               # 本地目录的密钥
PROXY_KEY="./leo_tmp_2258.txt"           # 本地目录的密钥
PROXY_HOST="202.112.113.78"
PROXY_PORT="2258"

echo "=========================================="
echo "  上传 ZMQ 中间件到远程服务器"
echo "=========================================="
echo ""

# 检查 SSH 密钥文件
if [ ! -f "$SSH_KEY" ]; then
    echo "❌ SSH 密钥文件 $SSH_KEY 不存在"
    exit 1
fi

if [ ! -f "$PROXY_KEY" ]; then
    echo "❌ 代理密钥文件 $PROXY_KEY 不存在"
    exit 1
fi

# 检查必要文件
required_files=(
    "B.py"
    "zmq_base.py"
    "B_reverse.py"
)

for file in "${required_files[@]}"; do
    if [ ! -f "$file" ]; then
        echo "❌ 文件 $file 不存在"
        exit 1
    fi
done

echo "✅ 所有必要文件已找到"
echo ""

# 创建远程目录
echo "📁 创建远程目录..."
ssh -i "$SSH_KEY" -p "$REMOTE_PORT" \
  -o "ProxyCommand ssh -i $PROXY_KEY -p $PROXY_PORT -W %h:%p $REMOTE_USER@$PROXY_HOST" \
  $REMOTE_USER@$REMOTE_HOST \
  "mkdir -p $REMOTE_DIR"

if [ $? -ne 0 ]; then
    echo "❌ 创建远程目录失败"
    exit 1
fi

# 上传文件
echo "📤 正在上传文件到服务器..."
scp -i "$SSH_KEY" -P "$REMOTE_PORT" \
    -o "ProxyCommand ssh -i $PROXY_KEY -p $PROXY_PORT -W %h:%p $REMOTE_USER@$PROXY_HOST" \
    B.py zmq_base.py server_start.sh B_reverse.py\
    $REMOTE_USER@$REMOTE_HOST:$REMOTE_DIR/

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ 上传完成!"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📋 下一步操作："
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "1️⃣  SSH 连接到服务器："
    echo "    ./connect.sh"
    echo ""
    echo "2️⃣  在服务器上激活 conda 环境并安装依赖："
    echo "    conda activate lerobot_server"
    echo "    pip install pyzmq"
    echo ""
    echo "3️⃣  修改 B.py 配置（重要！）："
    echo "    cd $REMOTE_DIR"
    echo "    nano B.py"
    echo "    # 将 SERVER_C_HOST 改为 C 服务器的实际 IP"
    echo ""
    echo "4️⃣  启动 B 服务器（使用 screen）："
    echo "    screen -S zmq_b"
    echo "    conda activate lerobot_server"
    echo "    cd $REMOTE_DIR"
    echo "    python B.py"
    echo "    # 按 Ctrl+A+D 退出 screen"
    echo ""
    echo "5️⃣  查看日志："
    echo "    screen -r zmq_b"
    echo ""
    echo "6️⃣  停止服务："
    echo "    screen -S zmq_b -X quit"
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
else
    echo ""
    echo "❌ 上传失败!"
    exit 1
fi
