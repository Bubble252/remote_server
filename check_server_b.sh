#!/bin/bash
# 检查服务器 B 的运行状态

echo "正在检查服务器 B 的状态..."
echo ""

# 通过 SSH 跳板机连接到服务器
ssh -i ./leo_tmp_2258.txt -p 2258 -o StrictHostKeyChecking=no \
    -o ProxyCommand="ssh -i ./capri_yhx_2237 -p 2237 -W %h:%p root@202.112.113.78" \
    root@202.112.113.74 << 'ENDSSH'

echo "=========================================="
echo "服务器 B 进程检查"
echo "=========================================="
ps aux | grep B_reverse.py | grep -v grep
if [ $? -eq 0 ]; then
    echo ""
    echo "✅ B_reverse.py 正在运行"
else
    echo ""
    echo "❌ B_reverse.py 未运行！"
    echo ""
    echo "请重新启动 B:"
    echo "  cd /data7/yhx/zmq_middleware"
    echo "  conda activate lerobot_server"
    echo "  python B_reverse.py"
fi

echo ""
echo "=========================================="
echo "端口监听状态"
echo "=========================================="
netstat -tlnp 2>/dev/null | grep -E '(5555|5556|5557|5558)'
if [ $? -ne 0 ]; then
    echo "❌ 没有发现 ZMQ 端口在监听"
fi

echo ""
echo "=========================================="
echo "最近的 Python 错误日志 (如果有)"
echo "=========================================="
journalctl -u python -n 20 --no-pager 2>/dev/null || echo "无系统日志"

ENDSSH

echo ""
echo "检查完成！"
