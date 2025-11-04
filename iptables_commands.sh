#!/bin/bash
# 在跳板机上使用 iptables 开放端口

# 请在跳板机 SSH 中执行以下命令：

# 1. 检查是否在 Docker 容器中
cat /proc/1/cgroup | grep docker

# 2. 使用 iptables 开放端口 5555-5558
iptables -I INPUT -p tcp --dport 5555 -j ACCEPT
iptables -I INPUT -p tcp --dport 5556 -j ACCEPT
iptables -I INPUT -p tcp --dport 5557 -j ACCEPT
iptables -I INPUT -p tcp --dport 5558 -j ACCEPT

# 3. 查看规则是否添加成功
iptables -L INPUT -n --line-numbers | grep -E '(5555|5556|5557|5558)'

# 4. 检查端口监听状态
netstat -tlnp | grep python

echo "✅ 防火墙规则已添加"
