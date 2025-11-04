#!/bin/bash
# 检查跳板机上 B_reverse.py 的运行状态

echo "========================================"
echo "检查跳板机上的 B_reverse.py"
echo "========================================"

ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 << 'ENDSSH'

echo "1. 检查 Python 进程:"
ps aux | grep B_reverse.py | grep -v grep

echo ""
echo "2. 检查端口监听状态:"
netstat -tlnp 2>/dev/null | grep -E '(5555|5556|5557|5558)' || \
ss -tlnp 2>/dev/null | grep -E '(5555|5556|5557|5558)' || \
lsof -i :5555 -i :5556 -i :5557 -i :5558 2>/dev/null || \
echo "❌ 没有发现任何进程在监听 5555-5558 端口"

echo ""
echo "3. 检查 ZMQ 是否已安装:"
python3 -c "import zmq; print('✅ pyzmq 版本:', zmq.zmq_version())" 2>&1

echo ""
echo "4. 测试运行 B_reverse.py:"
cd /root/zmq_middleware
python3 -c "import sys; sys.path.insert(0, '.'); from zmq_base import TorchSerializer; print('✅ zmq_base 可导入')" 2>&1

ENDSSH

echo ""
echo "========================================"
echo "检查完成"
echo "========================================"
