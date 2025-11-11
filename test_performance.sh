#!/bin/bash
# 性能测试脚本 - 对比SSH隧道 vs 直连

echo "=========================================="
echo "ZMQ视频传输性能测试"
echo "=========================================="
echo ""

# 配置
TARGET_SERVER="202.112.113.74"
JUMPHOST="202.112.113.78"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

test_port() {
    local host=$1
    local port=$2
    local name=$3
    
    echo -n "  测试 $name ($host:$port): "
    if nc -zv -w 2 $host $port 2>&1 | grep -q succeeded; then
        echo -e "${GREEN}✅ 可达${NC}"
        return 0
    else
        echo -e "${RED}❌ 不可达${NC}"
        return 1
    fi
}

measure_latency() {
    local host=$1
    local count=10
    
    echo -n "  网络延迟 (ping $host, ${count}次平均): "
    local result=$(ping -c $count $host 2>/dev/null | tail -1 | awk '{print $4}' | cut -d '/' -f 2)
    
    if [ -n "$result" ]; then
        echo -e "${GREEN}${result}ms${NC}"
        return 0
    else
        echo -e "${RED}无法测量${NC}"
        return 1
    fi
}

echo "==================== 测试1: SSH隧道模式 ===================="
echo ""
echo "检查SSH隧道是否建立..."
ssh_tunnel_active=0
for port in 5555 5556 5557 5558; do
    if test_port "localhost" $port "端口 $port"; then
        ssh_tunnel_active=$((ssh_tunnel_active + 1))
    fi
done

if [ $ssh_tunnel_active -eq 4 ]; then
    echo -e "\n${GREEN}✅ SSH隧道已建立 (4/4端口可达)${NC}"
    echo -e "\n${YELLOW}预期延迟: 80-150ms${NC}"
    echo "  = 网络延迟(20-50ms) + SSH加密(20-60ms) + 处理(40-40ms)"
else
    echo -e "\n${RED}❌ SSH隧道未建立 ($ssh_tunnel_active/4端口可达)${NC}"
    echo -e "${YELLOW}提示: 先运行SSH隧道命令${NC}"
fi

echo ""
echo "==================== 测试2: 目标服务器直连 ===================="
echo ""
echo "测试到目标服务器的连接..."

# 测试网络延迟
measure_latency $TARGET_SERVER

# 测试端口
target_ports_active=0
for port in 5555 5556 5557 5558; do
    if test_port $TARGET_SERVER $port "端口 $port"; then
        target_ports_active=$((target_ports_active + 1))
    fi
done

if [ $target_ports_active -eq 4 ]; then
    echo -e "\n${GREEN}✅ 目标服务器直连可用 (4/4端口可达)${NC}"
    echo -e "\n${YELLOW}预期延迟: 40-80ms${NC}"
    echo "  = 网络延迟(20-50ms) + 处理(20-30ms)"
    echo -e "\n${GREEN}💡 推荐使用直连模式，可节省 20-60ms${NC}"
else
    echo -e "\n${RED}❌ 目标服务器直连不可用 ($target_ports_active/4端口可达)${NC}"
    echo -e "${YELLOW}提示:${NC}"
    echo "  1. 检查B是否在目标服务器上运行"
    echo "  2. 检查服务器防火墙: sudo ufw allow 5555:5558/tcp"
    echo "  3. 确认B绑定到 0.0.0.0 而不是 localhost"
fi

echo ""
echo "==================== 测试3: 跳板机直连 ===================="
echo ""
echo "测试到跳板机的连接..."

# 测试网络延迟
measure_latency $JUMPHOST

# 测试端口
jumphost_ports_active=0
for port in 5555 5556 5557 5558; do
    if test_port $JUMPHOST $port "端口 $port"; then
        jumphost_ports_active=$((jumphost_ports_active + 1))
    fi
done

if [ $jumphost_ports_active -eq 4 ]; then
    echo -e "\n${GREEN}✅ 跳板机直连可用 (4/4端口可达)${NC}"
    echo -e "\n${YELLOW}预期延迟: 40-80ms${NC}"
    echo "  = 网络延迟(20-50ms) + 处理(20-30ms)"
    echo -e "\n${GREEN}💡 如果管理员配置了Docker端口映射，可使用此模式${NC}"
else
    echo -e "\n${RED}❌ 跳板机直连不可用 ($jumphost_ports_active/4端口可达)${NC}"
    echo -e "${YELLOW}提示: 需要管理员配置Docker端口映射${NC}"
fi

echo ""
echo "=========================================="
echo "性能对比总结"
echo "=========================================="
echo ""

printf "%-20s | %-15s | %-20s\n" "模式" "端口状态" "预期延迟"
echo "------------------------------------------------------------"
printf "%-20s | %-15s | %-20s\n" "SSH隧道(当前)" "$ssh_tunnel_active/4可达" "80-150ms"
printf "%-20s | %-15s | %-20s\n" "目标服务器直连" "$target_ports_active/4可达" "40-80ms (节省40-70ms)"
printf "%-20s | %-15s | %-20s\n" "跳板机直连" "$jumphost_ports_active/4可达" "40-80ms (节省40-70ms)"

echo ""
echo "=========================================="
echo "推荐方案"
echo "=========================================="

if [ $target_ports_active -eq 4 ]; then
    echo -e "${GREEN}🚀 立即切换到目标服务器直连模式${NC}"
    echo "   运行: ./switch_to_target_server.sh"
elif [ $jumphost_ports_active -eq 4 ]; then
    echo -e "${GREEN}🚀 使用跳板机直连模式${NC}"
    echo "   修改配置: SERVER_B_HOST = \"$JUMPHOST\""
elif [ $ssh_tunnel_active -eq 4 ]; then
    echo -e "${YELLOW}⚠️  继续使用SSH隧道模式（当前唯一可用）${NC}"
    echo "   建议: 联系管理员配置端口映射以降低延迟"
else
    echo -e "${RED}❌ 没有可用的连接模式${NC}"
    echo "   请检查: 1) B是否运行 2) SSH隧道是否建立 3) 防火墙配置"
fi

echo ""
