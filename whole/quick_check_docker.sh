#!/bin/bash
# 快速检测：判断服务器是否在 Docker 中

# 配置
JUMPHOST="202.112.113.78"
JUMPHOST_PORT="2258"
JUMPHOST_SSH_KEY="./leo_tmp_2258.txt"

echo "快速检测跳板机是否在 Docker 中..."
echo ""

if [ ! -f "$JUMPHOST_SSH_KEY" ]; then
    echo "❌ SSH 密钥不存在: $JUMPHOST_SSH_KEY"
    exit 1
fi

chmod 400 "$JUMPHOST_SSH_KEY"

# 检测 Docker
result=$(ssh -i "$JUMPHOST_SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    root@$JUMPHOST \
    "if [ -f /.dockerenv ]; then echo 'DOCKER'; elif grep -q docker /proc/1/cgroup 2>/dev/null; then echo 'DOCKER'; else echo 'HOST'; fi" 2>/dev/null)

echo "检测结果: $result"
echo ""

if [ "$result" = "DOCKER" ]; then
    echo "✅ 跳板机运行在 Docker 容器中"
    echo ""
    echo "建议:"
    echo "- 使用 SSH 隧道连接"
    echo "- 使用 A_real_video.py 和 C_real_video_reverse.py"
    echo "- 运行: ./start_with_ssh_tunnel.sh"
elif [ "$result" = "HOST" ]; then
    echo "✅ 跳板机是独立主机（不在 Docker 中）"
    echo ""
    echo "建议:"
    echo "- 可以直接连接，不需要 SSH 隧道"
    echo "- 使用 A_real_video_target.py 和 C_real_video_reverse_target.py"
    echo "- 但需要配置防火墙开放端口 5555-5558"
else
    echo "❌ 检测失败"
fi

echo ""
echo "运行完整检测: ./check_server_environment.sh"
