#!/bin/bash
# deploy_reverse.sh - 反向连接版本部署脚本（适用于 C 在 NAT 后面）

echo "=========================================="
echo "  反向连接模式部署"
echo "  适用于：C 在 NAT 后面，无法被直接访问"
echo "=========================================="
echo ""

# 配置
REMOTE_HOST="202.112.113.74"
REMOTE_PORT="2237"
REMOTE_USER="root"
REMOTE_DIR="/data7/yhx/zmq_middleware"  # /data7/yhx 已确认存在
SSH_KEY="./capri_yhx_2237"           # 本地目录的密钥
PROXY_KEY="./leo_tmp_2258.txt"       # 本地目录的密钥
PROXY_HOST="202.112.113.78"
PROXY_PORT="2258"

# 检查文件
echo "🔍 检查必需文件..."
required_files=("B_reverse.py" "C_real_video_reverse.py" "A_real_video.py" "zmq_base.py" "server_start.sh")
missing_files=()

for file in "${required_files[@]}"; do
    if [ ! -f "$file" ]; then
        missing_files+=("$file")
    fi
done

if [ ${#missing_files[@]} -ne 0 ]; then
    echo "❌ 缺少文件："
    printf '   - %s\n' "${missing_files[@]}"
    exit 1
fi

echo "✅ 所有文件就绪"
echo ""

# 上传文件
echo "📤 正在上传文件到服务器..."
scp -i "$SSH_KEY" -P "$REMOTE_PORT" \
    -o "ProxyCommand ssh -i $PROXY_KEY -p $PROXY_PORT -W %h:%p root@$PROXY_HOST" \
    B_reverse.py zmq_base.py server_start.sh \
    root@$REMOTE_HOST:$REMOTE_DIR/

if [ $? -eq 0 ]; then
    echo "✅ 文件上传成功"
else
    echo "❌ 文件上传失败"
    exit 1
fi

echo ""
echo "=========================================="
echo "  部署步骤"
echo "=========================================="
echo ""

echo "📋 接下来的操作："
echo ""
echo "1️⃣ 在云服务器启动 B（反向模式）"
echo "   执行以下命令："
echo ""
echo "   ./connect.sh"
echo "   cd $REMOTE_DIR"
echo "   conda activate lerobot_server"
echo "   screen -dmS zmq_b bash -c \"conda activate lerobot_server && python B_reverse.py\""
echo "   screen -r zmq_b  # 查看日志"
echo ""
echo "   预期输出："
echo "   [线程1-命令] 等待 C 连接: *:5556"
echo "   [线程2-视频] 等待 C 连接并推送视频: *:5558"
echo ""

echo "2️⃣ 在 C 的电脑（NAT 后面）启动"
echo "   python C_real_video_reverse.py"
echo ""
echo "   预期输出："
echo "   [命令线程] 已连接到 B: 202.112.113.74:5556"
echo "   [视频线程] 已连接到 B: 202.112.113.74:5558"
echo ""

echo "3️⃣ 在 A 的电脑启动"
echo "   python A_real_video.py"
echo ""
echo "   应该看到视频窗口显示实时画面"
echo ""

echo "=========================================="
echo "  现在开始部署"
echo "=========================================="
echo ""

read -p "是否立即 SSH 到服务器并启动 B？(y/n): " start_b

if [ "$start_b" = "y" ]; then
    echo ""
    echo "🚀 正在连接到服务器..."
    echo ""
    echo "请在服务器上执行："
    echo "  cd $REMOTE_DIR"
    echo "  conda activate lerobot_server"
    echo "  python B_reverse.py"
    echo ""
    
    ssh -i "$SSH_KEY" -p "$REMOTE_PORT" \
        -o "ProxyCommand ssh -i $PROXY_KEY -p $PROXY_PORT -W %h:%p $REMOTE_USER@$PROXY_HOST" \
        $REMOTE_USER@$REMOTE_HOST \
        "cd $REMOTE_DIR && conda activate lerobot_server && python B_reverse.py"
else
    echo ""
    echo "💡 提示："
    echo "   当你准备好后，执行: ./connect.sh"
    echo "   然后运行上述命令"
fi

echo ""
echo "=========================================="
echo "  部署完成！"
echo "=========================================="
echo ""
echo "📖 详细文档："
echo "   - NAT穿透部署指南.md - 完整说明"
echo "   - 部署就绪.md - 快速检查"
echo ""
