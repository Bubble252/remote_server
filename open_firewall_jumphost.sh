#!/bin/bash
# 在跳板机上开放 ZMQ 端口

echo "=========================================="
echo "开放 ZMQ 端口 (5555-5558)"
echo "=========================================="

# 检查防火墙类型
if command -v ufw &> /dev/null; then
    echo "使用 UFW 防火墙"
    ufw allow 5555:5558/tcp
    ufw status
elif command -v firewall-cmd &> /dev/null; then
    echo "使用 firewalld"
    firewall-cmd --permanent --add-port=5555-5558/tcp
    firewall-cmd --reload
    firewall-cmd --list-ports
elif command -v iptables &> /dev/null; then
    echo "使用 iptables"
    iptables -I INPUT -p tcp --dport 5555:5558 -j ACCEPT
    iptables -L -n | grep 555
else
    echo "未检测到防火墙，可能是 Docker 容器环境"
    echo "需要在宿主机上开放端口映射"
fi

echo ""
echo "=========================================="
echo "检查端口监听状态"
echo "=========================================="
netstat -tlnp | grep -E '(5555|5556|5557|5558)' || ss -tlnp | grep -E '(5555|5556|5557|5558)'

echo ""
echo "=========================================="
echo "✅ 完成！请在本地测试连接:"
echo "nc -zv 202.112.113.78 5555"
echo "=========================================="
