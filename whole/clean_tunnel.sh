#!/bin/bash
# 清理 SSH 隧道

echo "🧹 清理 SSH 隧道..."

# 查找隧道进程
PIDS=$(pgrep -f 'ssh.*5555:localhost:5555')

if [ -z "$PIDS" ]; then
    echo "✅ 没有找到隧道进程"
    
    # 检查端口是否被其他进程占用
    if ss -tln | grep -q ":5555.*LISTEN"; then
        echo "⚠️  但端口 5555 仍被占用，查找占用进程："
        lsof -i :5555 2>/dev/null || ss -tlnp | grep :5555
        echo ""
        echo "手动清理："
        echo "  sudo lsof -ti:5555 | xargs kill -9"
    fi
    exit 0
fi

echo "找到隧道进程："
ps aux | grep 'ssh.*5555:localhost:5555' | grep -v grep

echo ""
echo "强制终止进程..."
pkill -9 -f 'ssh.*5555:localhost:5555'

sleep 1

# 验证
if pgrep -f 'ssh.*5555:localhost:5555' > /dev/null; then
    echo "❌ 清理失败，进程仍在运行"
    exit 1
fi

if ss -tln | grep -q ":5555.*LISTEN"; then
    echo "❌ 端口仍被占用"
    exit 1
fi

echo "✅ 隧道已清理"
