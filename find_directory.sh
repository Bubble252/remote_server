#!/bin/bash
# find_directory.sh - 查找或创建正确的目录

echo "=========================================="
echo "  检查服务器目录"
echo "=========================================="
echo ""

SSH_KEY="./capri_yhx_2237"
PROXY_KEY="./leo_tmp_2258.txt"
PROXY_HOST="202.112.113.78"
PROXY_PORT="2258"
REMOTE_HOST="202.112.113.74"
REMOTE_PORT="2237"
REMOTE_USER="root"

echo "🔍 正在检查服务器目录结构..."
echo ""

# 检查常见位置
ssh -i "$SSH_KEY" -p "$REMOTE_PORT" \
  -o "ProxyCommand ssh -i $PROXY_KEY -p $PROXY_PORT -W %h:%p $REMOTE_USER@$PROXY_HOST" \
  $REMOTE_USER@$REMOTE_HOST << 'EOF'

echo "当前用户: $(whoami)"
echo "当前目录: $(pwd)"
echo ""

echo "1️⃣ 检查 /data7 目录："
if [ -d "/data7" ]; then
    echo "   ✅ /data7 存在"
    ls -la /data7/ | head -10
else
    echo "   ❌ /data7 不存在"
fi
echo ""

echo "2️⃣ 检查 /data7/yhx 目录："
if [ -d "/data7/yhx" ]; then
    echo "   ✅ /data7/yhx 存在"
    ls -la /data7/yhx/ | head -10
else
    echo "   ❌ /data7/yhx 不存在"
fi
echo ""

echo "3️⃣ 检查所有 /data* 挂载点："
ls -ld /data* 2>/dev/null || echo "   没有找到 /data* 目录"
echo ""

echo "4️⃣ 检查磁盘挂载："
df -h | grep -E "(Filesystem|/data|yhx)"
echo ""

echo "5️⃣ 检查可用目录："
echo "   主目录: $HOME"
ls -la $HOME | head -10
echo ""

echo "6️⃣ 建议的目录选项："
echo "   选项 A: ~/zmq_middleware (主目录下)"
echo "   选项 B: /tmp/zmq_middleware (临时目录)"
echo "   选项 C: 创建 /data7/yhx/zmq_middleware (如果有权限)"
echo ""

# 尝试查找 yhx 用户目录
echo "7️⃣ 查找 yhx 相关目录："
find / -maxdepth 3 -name "*yhx*" -type d 2>/dev/null | head -5

EOF

echo ""
echo "=========================================="
echo "  检查完成"
echo "=========================================="
echo ""
echo "💡 根据上述输出选择合适的目录，然后修改："
echo "   upload_to_server.sh 中的 REMOTE_DIR"
echo "   deploy_reverse.sh 中的 REMOTE_DIR"
echo ""
