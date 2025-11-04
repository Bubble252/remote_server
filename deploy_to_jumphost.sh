#!/bin/bash
# 将 B_reverse.py 部署到跳板机 (202.112.113.78:2258)

set -e  # 遇到错误立即退出

# --- 配置 ---
JUMPHOST="202.112.113.78"
JUMPHOST_PORT="2258"
JUMPHOST_USER="root"
SSH_KEY="./leo_tmp_2258.txt"
REMOTE_DIR="/root/zmq_middleware"  # 跳板机上的目录
# ------------

echo "========================================"
echo "部署到跳板机"
echo "========================================"
echo "目标服务器: $JUMPHOST_USER@$JUMPHOST:$JUMPHOST_PORT"
echo "远程目录: $REMOTE_DIR"
echo "========================================"
echo ""

# 1. 检查 SSH 密钥
if [ ! -f "$SSH_KEY" ]; then
    echo "❌ 错误: SSH 密钥文件不存在: $SSH_KEY"
    exit 1
fi

chmod 400 "$SSH_KEY"
echo "✅ SSH 密钥检查完成"

# 2. 创建远程目录
echo ""
echo "📁 创建远程目录..."
ssh -i "$SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    "$JUMPHOST_USER@$JUMPHOST" "mkdir -p $REMOTE_DIR"

if [ $? -eq 0 ]; then
    echo "✅ 远程目录创建成功: $REMOTE_DIR"
else
    echo "❌ 远程目录创建失败"
    exit 1
fi

# 3. 上传文件
echo ""
echo "📤 上传文件到跳板机..."

FILES=(
    "B_reverse.py"
    "zmq_base.py"
)

for file in "${FILES[@]}"; do
    if [ ! -f "$file" ]; then
        echo "⚠️  警告: 文件不存在，跳过: $file"
        continue
    fi
    
    echo "   上传: $file"
    scp -i "$SSH_KEY" -P "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
        "$file" "$JUMPHOST_USER@$JUMPHOST:$REMOTE_DIR/"
    
    if [ $? -eq 0 ]; then
        echo "   ✅ $file 上传成功"
    else
        echo "   ❌ $file 上传失败"
        exit 1
    fi
done

# 4. 创建启动脚本
echo ""
echo "📝 创建远程启动脚本..."
ssh -i "$SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    "$JUMPHOST_USER@$JUMPHOST" << 'ENDSSH'

cd /root/zmq_middleware

# 创建启动脚本
cat > start_b.sh << 'EOF'
#!/bin/bash
# 启动 B_reverse.py

cd "$(dirname "$0")"

echo "========================================"
echo "启动服务器 B (跳板机版本)"
echo "========================================"
echo "工作目录: $(pwd)"
echo "时间: $(date)"
echo "========================================"
echo ""

# 检查是否已有 Python 环境
if command -v conda &> /dev/null; then
    echo "检测到 Conda 环境"
    # 尝试激活 lerobot_server 环境
    source ~/miniconda3/etc/profile.d/conda.sh 2>/dev/null || source ~/anaconda3/etc/profile.d/conda.sh 2>/dev/null || true
    conda activate lerobot_server 2>/dev/null || echo "⚠️  未找到 lerobot_server 环境，使用系统 Python"
fi

# 检查 pyzmq
python3 -c "import zmq" 2>/dev/null
if [ $? -ne 0 ]; then
    echo "❌ 错误: pyzmq 未安装"
    echo "请运行: pip install pyzmq"
    exit 1
fi

echo "✅ 依赖检查完成"
echo ""
echo "🚀 启动 B_reverse.py..."
echo ""

# 启动服务
python3 B_reverse.py
EOF

chmod +x start_b.sh

echo "✅ 启动脚本创建完成: start_b.sh"

# 检查 pyzmq
echo ""
echo "检查 Python 依赖..."
python3 -c "import zmq; print('✅ pyzmq 已安装, 版本:', zmq.zmq_version())" 2>/dev/null || {
    echo "⚠️  pyzmq 未安装，尝试安装..."
    pip3 install pyzmq -i https://pypi.tuna.tsinghua.edu.cn/simple || pip3 install pyzmq
}

ENDSSH

if [ $? -eq 0 ]; then
    echo "✅ 远程启动脚本创建成功"
else
    echo "❌ 远程脚本创建失败"
    exit 1
fi

# 5. 完成
echo ""
echo "========================================"
echo "✅ 部署完成！"
echo "========================================"
echo ""
echo "📋 下一步操作:"
echo ""
echo "1. SSH 登录到跳板机:"
echo "   ssh -i $SSH_KEY -p $JUMPHOST_PORT $JUMPHOST_USER@$JUMPHOST"
echo ""
echo "2. 进入目录:"
echo "   cd $REMOTE_DIR"
echo ""
echo "3. 启动 B_reverse.py:"
echo "   ./start_b.sh"
echo ""
echo "   或使用 screen 后台运行:"
echo "   screen -S zmq_b"
echo "   ./start_b.sh"
echo "   # 按 Ctrl+A 然后 D 离开 screen"
echo ""
echo "4. 修改本地 A 和 C 的配置:"
echo "   SERVER_B_HOST = \"$JUMPHOST\"  # 改为跳板机地址"
echo ""
echo "========================================"
