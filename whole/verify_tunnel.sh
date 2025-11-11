#!/bin/bash
# 快速验证 SSH 隧道是否创建成功

echo "========================================"
echo "🔍 SSH 隧道验证工具"
echo "========================================"
echo ""
echo "请确保你已经在另一个终端执行了 SSH 隧道命令："
echo "ssh -J root@202.112.113.78:2258 -i ./capri_yhx_2237 -p 2237 \\"
echo "    -L 5555:localhost:5555 -L 5556:localhost:5556 \\"
echo "    -L 5557:localhost:5557 -L 5558:localhost:5558 \\"
echo "    root@202.112.113.74"
echo ""
read -p "按 Enter 键开始验证..."
echo ""

# 检查端口监听状态
echo "1️⃣ 检查本地端口监听状态..."
echo "----------------------------------------"

PORTS=(5555 5556 5557 5558)
ALL_OK=true

for port in "${PORTS[@]}"; do
    if netstat -an 2>/dev/null | grep LISTEN | grep -q ":$port " || \
       ss -tuln 2>/dev/null | grep -q ":$port "; then
        echo "✅ 端口 $port 正在监听"
    else
        echo "❌ 端口 $port 未监听"
        ALL_OK=false
    fi
done

echo ""

if [ "$ALL_OK" = true ]; then
    echo "✅ 所有端口监听状态正常"
else
    echo "❌ 部分端口未监听，SSH 隧道可能未成功建立"
    echo ""
    echo "💡 可能的原因："
    echo "1. SSH 隧道命令未执行或已断开"
    echo "2. 端口被其他程序占用"
    echo "3. SSH 连接失败"
    exit 1
fi

echo ""
echo "2️⃣ 测试端口连通性..."
echo "----------------------------------------"

ALL_CONNECTABLE=true

for port in "${PORTS[@]}"; do
    if command -v nc &> /dev/null; then
        if nc -z localhost $port 2>&1 | grep -q "succeeded" || \
           timeout 1 bash -c "echo > /dev/tcp/localhost/$port" 2>/dev/null; then
            echo "✅ 端口 $port 可连接"
        else
            echo "❌ 端口 $port 无法连接"
            ALL_CONNECTABLE=false
        fi
    else
        # 使用 bash 内置的 /dev/tcp 测试
        if timeout 1 bash -c "echo > /dev/tcp/localhost/$port" 2>/dev/null; then
            echo "✅ 端口 $port 可连接"
        else
            echo "❌ 端口 $port 无法连接"
            ALL_CONNECTABLE=false
        fi
    fi
done

echo ""

if [ "$ALL_CONNECTABLE" = true ]; then
    echo "✅ 所有端口连通性测试通过"
else
    echo "⚠️  部分端口无法连接"
    echo ""
    echo "💡 这可能是正常的，因为目标服务器的 B 程序可能还未启动"
    echo "   B 程序启动后，这些端口才会真正可用"
fi

echo ""
echo "3️⃣ 使用 Python 测试连接..."
echo "----------------------------------------"

python3 << 'EOF'
import socket
import sys

ports = [5555, 5556, 5557, 5558]
host = 'localhost'
all_ok = True

for port in ports:
    try:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(1)
        result = sock.connect_ex((host, port))
        if result == 0:
            print(f"✅ 端口 {port}: 可连接")
        else:
            print(f"⚠️  端口 {port}: 无法连接 (B 程序可能未启动)")
            all_ok = False
        sock.close()
    except Exception as e:
        print(f"❌ 端口 {port}: 错误 - {e}")
        all_ok = False

if not all_ok:
    print("")
    print("💡 提示: 如果 B 服务器还未启动，连接测试可能失败")
    print("   这是正常的，请先在目标服务器上启动 B 服务器")
EOF

echo ""
echo "4️⃣ 检查 SSH 进程..."
echo "----------------------------------------"

SSH_COUNT=$(ps aux | grep "ssh.*5555.*5556.*5557.*5558" | grep -v grep | wc -l)

if [ "$SSH_COUNT" -gt 0 ]; then
    echo "✅ 发现 SSH 隧道进程"
    echo ""
    echo "SSH 进程详情:"
    ps aux | grep "ssh.*5555" | grep -v grep | head -1
else
    echo "❌ 未发现 SSH 隧道进程"
    echo ""
    echo "💡 请确保在另一个终端执行了 SSH 隧道命令"
fi

echo ""
echo "========================================"
echo "📊 验证结果总结"
echo "========================================"

if [ "$ALL_OK" = true ]; then
    echo "✅ SSH 隧道已成功建立！"
    echo ""
    echo "🎯 下一步："
    echo "1. 在 SSH 会话中启动 B 服务器："
    echo "   cd /data7/yhx/lerobot_data_collection"
    echo "   ./start_b_whole.sh"
    echo ""
    echo "2. 启动 A 客户端（新终端）："
    echo "   python A_real_video.py"
    echo ""
    echo "3. 启动 C 客户端（新终端）："
    echo "   python C_real_video_reverse.py"
else
    echo "❌ SSH 隧道验证失败"
    echo ""
    echo "🔧 故障排除："
    echo "1. 检查 SSH 隧道命令是否正确执行"
    echo "2. 检查是否有错误信息"
    echo "3. 检查端口是否被占用: lsof -i :5555"
    echo "4. 尝试重新建立 SSH 隧道"
fi

echo ""
echo "📖 详细指南请查看: SSH隧道验证指南.md"
echo "========================================"
