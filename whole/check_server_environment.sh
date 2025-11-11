#!/bin/bash
# 检测服务器环境脚本
# 验证目标服务器是否在 Docker 容器中运行

set -e

echo "========================================"
echo "服务器环境检测工具"
echo "========================================"
echo ""

# --- 配置 ---
JUMPHOST="202.112.113.78"
JUMPHOST_PORT="2258"
JUMPHOST_USER="root"
JUMPHOST_SSH_KEY="./leo_tmp_2258.txt"

TARGET_HOST="202.112.113.74"
TARGET_PORT="2237"
TARGET_USER="root"
TARGET_SSH_KEY="./capri_yhx_2237"
# ------------

check_server() {
    local server_name=$1
    local host=$2
    local port=$3
    local user=$4
    local ssh_key=$5
    
    echo "========================================"
    echo "检测: $server_name"
    echo "地址: $user@$host:$port"
    echo "========================================"
    echo ""
    
    # 执行检测命令
    echo "📋 执行环境检测..."
    echo ""
    
    ssh -i "$ssh_key" -p "$port" -o StrictHostKeyChecking=no "$user@$host" << 'EOFSCRIPT'
#!/bin/bash

echo "--- 1. 基本信息 ---"
echo "主机名: $(hostname)"
echo "用户: $(whoami)"
echo "当前目录: $(pwd)"
echo ""

echo "--- 2. Docker 容器检测 ---"
# 检测1: 查看 /.dockerenv 文件（Docker 容器标志）
if [ -f "/.dockerenv" ]; then
    echo "✅ 发现 /.dockerenv 文件 -> 这是 Docker 容器"
else
    echo "❌ 未发现 /.dockerenv 文件"
fi

# 检测2: 查看 /proc/1/cgroup（容器会显示 docker）
if grep -q "docker" /proc/1/cgroup 2>/dev/null; then
    echo "✅ /proc/1/cgroup 包含 docker -> 这是 Docker 容器"
    echo "   内容摘要:"
    head -n 3 /proc/1/cgroup | sed 's/^/   /'
else
    echo "❌ /proc/1/cgroup 不包含 docker"
fi

# 检测3: 查看容器运行时
if [ -f "/run/.containerenv" ]; then
    echo "✅ 发现 /run/.containerenv -> 这是 Podman 容器"
else
    echo "❌ 未发现 /run/.containerenv"
fi

echo ""

echo "--- 3. 网络端口检测 ---"
# 检查是否可以绑定端口
echo "尝试绑定测试端口 9999..."
if command -v nc &> /dev/null; then
    # 使用 nc 测试端口绑定
    timeout 2 nc -l 9999 &
    NC_PID=$!
    sleep 1
    if ps -p $NC_PID > /dev/null 2>&1; then
        echo "✅ 可以绑定端口 9999"
        kill $NC_PID 2>/dev/null
    else
        echo "❌ 无法绑定端口 9999"
    fi
elif command -v python3 &> /dev/null; then
    # 使用 Python 测试端口绑定
    python3 << 'PYEOF'
import socket
import sys
try:
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(('0.0.0.0', 9999))
    s.listen(1)
    print("✅ 可以绑定端口 9999")
    s.close()
except Exception as e:
    print(f"❌ 无法绑定端口 9999: {e}")
    sys.exit(1)
PYEOF
else
    echo "⚠️  无法测试端口绑定（缺少 nc 或 python3）"
fi

echo ""

echo "--- 4. 已监听的端口 ---"
if command -v netstat &> /dev/null; then
    echo "使用 netstat 查看监听端口:"
    netstat -tuln | grep LISTEN | head -n 10 | sed 's/^/   /'
elif command -v ss &> /dev/null; then
    echo "使用 ss 查看监听端口:"
    ss -tuln | grep LISTEN | head -n 10 | sed 's/^/   /'
else
    echo "⚠️  无法查看端口（缺少 netstat 或 ss）"
fi

echo ""

echo "--- 5. 进程信息 ---"
echo "PID 1 进程:"
ps aux | head -n 1 | sed 's/^/   /'
ps aux | grep "^\S*\s*1\s" | sed 's/^/   /'

echo ""

echo "--- 6. 系统信息 ---"
echo "操作系统:"
if [ -f /etc/os-release ]; then
    grep "PRETTY_NAME" /etc/os-release | sed 's/^/   /'
fi
echo "内核版本:"
echo "   $(uname -r)"

echo ""

echo "--- 7. Python 环境 ---"
if command -v python3 &> /dev/null; then
    echo "Python 版本: $(python3 --version)"
    echo "Python 路径: $(which python3)"
    
    # 检查 conda
    if command -v conda &> /dev/null; then
        echo "Conda 版本: $(conda --version 2>&1)"
        echo "Conda 环境列表:"
        conda env list | sed 's/^/   /'
    else
        echo "❌ 未安装 Conda"
    fi
else
    echo "❌ 未安装 Python3"
fi

echo ""

echo "--- 8. 防火墙状态 ---"
# 检查 firewalld
if command -v firewall-cmd &> /dev/null; then
    if systemctl is-active --quiet firewalld; then
        echo "✅ firewalld 运行中"
        echo "开放的端口:"
        firewall-cmd --list-ports 2>&1 | sed 's/^/   /'
    else
        echo "❌ firewalld 未运行"
    fi
elif command -v ufw &> /dev/null; then
    echo "UFW 状态:"
    ufw status | head -n 10 | sed 's/^/   /'
elif command -v iptables &> /dev/null; then
    echo "iptables 规则数:"
    iptables -L -n | wc -l | sed 's/^/   规则数: /'
else
    echo "⚠️  未检测到防火墙工具"
fi

echo ""
echo "========================================"
echo "检测完成"
echo "========================================"
EOFSCRIPT
    
    echo ""
    echo "✅ $server_name 检测完成"
    echo ""
}

# 检查 SSH 密钥
if [ ! -f "$JUMPHOST_SSH_KEY" ]; then
    echo "❌ 错误: 跳板机 SSH 密钥不存在: $JUMPHOST_SSH_KEY"
    exit 1
fi

chmod 400 "$JUMPHOST_SSH_KEY"

echo "请选择要检测的服务器:"
echo "1) 跳板机 (202.112.113.78:2258)"
echo "2) 目标服务器 (202.112.113.74:2237)"
echo "3) 两者都检测"
echo ""
read -p "请输入选项 (1/2/3): " choice

echo ""

case $choice in
    1)
        check_server "跳板机" "$JUMPHOST" "$JUMPHOST_PORT" "$JUMPHOST_USER" "$JUMPHOST_SSH_KEY"
        ;;
    2)
        if [ ! -f "$TARGET_SSH_KEY" ]; then
            echo "❌ 错误: 目标服务器 SSH 密钥不存在: $TARGET_SSH_KEY"
            exit 1
        fi
        chmod 400 "$TARGET_SSH_KEY"
        
        echo "========================================"
        echo "检测: 目标服务器（通过跳板机）"
        echo "地址: $TARGET_USER@$TARGET_HOST:$TARGET_PORT"
        echo "========================================"
        echo ""
        echo "📋 执行环境检测..."
        echo ""
        
        ssh -i "$JUMPHOST_SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no "$JUMPHOST_USER@$JUMPHOST" \
            "ssh -i /root/.ssh/capri_yhx_2237 -p $TARGET_PORT -o StrictHostKeyChecking=no $TARGET_USER@$TARGET_HOST" << 'EOFSCRIPT'
#!/bin/bash

echo "--- 1. 基本信息 ---"
echo "主机名: $(hostname)"
echo "用户: $(whoami)"
echo "当前目录: $(pwd)"
echo ""

echo "--- 2. Docker 容器检测 ---"
if [ -f "/.dockerenv" ]; then
    echo "✅ 发现 /.dockerenv 文件 -> 这是 Docker 容器"
else
    echo "❌ 未发现 /.dockerenv 文件"
fi

if grep -q "docker" /proc/1/cgroup 2>/dev/null; then
    echo "✅ /proc/1/cgroup 包含 docker -> 这是 Docker 容器"
    echo "   内容摘要:"
    head -n 3 /proc/1/cgroup | sed 's/^/   /'
else
    echo "❌ /proc/1/cgroup 不包含 docker"
fi

if [ -f "/run/.containerenv" ]; then
    echo "✅ 发现 /run/.containerenv -> 这是 Podman 容器"
else
    echo "❌ 未发现 /run/.containerenv"
fi

echo ""

echo "--- 3. 网络端口检测 ---"
echo "尝试绑定测试端口 9999..."
if command -v python3 &> /dev/null; then
    python3 << 'PYEOF'
import socket
import sys
try:
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(('0.0.0.0', 9999))
    s.listen(1)
    print("✅ 可以绑定端口 9999")
    s.close()
except Exception as e:
    print(f"❌ 无法绑定端口 9999: {e}")
    sys.exit(1)
PYEOF
else
    echo "⚠️  无法测试端口绑定（缺少 python3）"
fi

echo ""

echo "--- 4. 已监听的端口 ---"
if command -v ss &> /dev/null; then
    echo "使用 ss 查看监听端口:"
    ss -tuln | grep LISTEN | head -n 10 | sed 's/^/   /'
elif command -v netstat &> /dev/null; then
    echo "使用 netstat 查看监听端口:"
    netstat -tuln | grep LISTEN | head -n 10 | sed 's/^/   /'
else
    echo "⚠️  无法查看端口（缺少 netstat 或 ss）"
fi

echo ""

echo "--- 5. Python 环境 ---"
if command -v python3 &> /dev/null; then
    echo "Python 版本: $(python3 --version)"
    if command -v conda &> /dev/null; then
        echo "Conda 版本: $(conda --version 2>&1)"
    else
        echo "❌ 未安装 Conda"
    fi
else
    echo "❌ 未安装 Python3"
fi

echo ""
echo "========================================"
echo "检测完成"
echo "========================================"
EOFSCRIPT
        
        echo ""
        echo "✅ 目标服务器检测完成"
        echo ""
        ;;
    3)
        echo "=== 第一部分：检测跳板机 ==="
        echo ""
        check_server "跳板机" "$JUMPHOST" "$JUMPHOST_PORT" "$JUMPHOST_USER" "$JUMPHOST_SSH_KEY"
        
        echo ""
        echo ""
        echo "=== 第二部分：检测目标服务器 ==="
        echo ""
        
        if [ ! -f "$TARGET_SSH_KEY" ]; then
            echo "⚠️  警告: 目标服务器 SSH 密钥不存在: $TARGET_SSH_KEY"
            echo "跳过目标服务器检测"
        else
            chmod 400 "$TARGET_SSH_KEY"
            
            echo "========================================"
            echo "检测: 目标服务器（通过跳板机）"
            echo "地址: $TARGET_USER@$TARGET_HOST:$TARGET_PORT"
            echo "========================================"
            echo ""
            echo "📋 执行环境检测..."
            echo ""
            
            ssh -i "$JUMPHOST_SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no "$JUMPHOST_USER@$JUMPHOST" \
                "ssh -i /root/.ssh/capri_yhx_2237 -p $TARGET_PORT -o StrictHostKeyChecking=no $TARGET_USER@$TARGET_HOST" << 'EOFSCRIPT'
#!/bin/bash

echo "--- 1. 基本信息 ---"
echo "主机名: $(hostname)"
echo "用户: $(whoami)"
echo "当前目录: $(pwd)"
echo ""

echo "--- 2. Docker 容器检测 ---"
if [ -f "/.dockerenv" ]; then
    echo "✅ 发现 /.dockerenv 文件 -> 这是 Docker 容器"
else
    echo "❌ 未发现 /.dockerenv 文件"
fi

if grep -q "docker" /proc/1/cgroup 2>/dev/null; then
    echo "✅ /proc/1/cgroup 包含 docker -> 这是 Docker 容器"
else
    echo "❌ /proc/1/cgroup 不包含 docker"
fi

echo ""
echo "========================================"
echo "检测完成"
echo "========================================"
EOFSCRIPT
            
            echo ""
            echo "✅ 目标服务器检测完成"
            echo ""
        fi
        ;;
    *)
        echo "❌ 无效选项"
        exit 1
        ;;
esac

echo ""
echo "========================================"
echo "总结建议"
echo "========================================"
echo ""
echo "根据检测结果判断:"
echo ""
echo "1. 如果发现 /.dockerenv 或 cgroup 包含 docker:"
echo "   -> 服务器在 Docker 容器中"
echo "   -> 需要使用 SSH 隧道"
echo "   -> 使用原有的 A_real_video.py 和 C_real_video_reverse.py"
echo ""
echo "2. 如果没有 Docker 标志:"
echo "   -> 服务器是独立主机"
echo "   -> 不需要 SSH 隧道"
echo "   -> 使用新的 A_real_video_target.py 和 C_real_video_reverse_target.py"
echo "   -> 需要配置防火墙开放端口 5555-5558"
echo ""
echo "3. 如果可以绑定端口但防火墙有限制:"
echo "   -> 服务器可以监听端口"
echo "   -> 需要配置防火墙规则"
echo "   -> 参考目标服务器部署指南.md 中的防火墙配置"
echo ""
