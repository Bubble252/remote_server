#!/bin/bash
# 在跳板机上设置和启动 B_reverse.py

echo "=========================================="
echo "跳板机环境检查与启动"
echo "=========================================="

# 1. 检查文件是否存在
echo ""
echo "1. 检查已上传的文件:"
cd /root/zmq_middleware
ls -lh

# 2. 安装 pyzmq
echo ""
echo "2. 安装 Python 依赖 pyzmq..."
python3 -c "import zmq; print('✅ pyzmq 已安装')" 2>/dev/null || {
    echo "正在安装 pyzmq..."
    # 尝试多种安装方式
    apt-get update && apt-get install -y python3-zmq || \
    python3 -m pip install pyzmq || \
    pip3 install pyzmq
}

# 3. 验证安装
echo ""
echo "3. 验证 Python 环境:"
python3 --version
python3 -c "import zmq; print('pyzmq 版本:', zmq.zmq_version())"

# 4. 测试 B_reverse.py 语法
echo ""
echo "4. 检查 B_reverse.py 语法:"
python3 -m py_compile B_reverse.py && echo "✅ 语法检查通过" || echo "❌ 语法错误"

echo ""
echo "=========================================="
echo "✅ 环境准备完成！"
echo "=========================================="
echo ""
echo "现在可以启动 B_reverse.py:"
echo ""
echo "方式1 - 前台运行（测试用）:"
echo "  python3 B_reverse.py"
echo ""
echo "方式2 - 后台运行（推荐）:"
echo "  screen -S zmq_b"
echo "  python3 B_reverse.py"
echo "  # 按 Ctrl+A 然后 D 离开"
echo ""
echo "方式3 - 使用 nohup:"
echo "  nohup python3 B_reverse.py > output.log 2>&1 &"
echo "  tail -f output.log  # 查看日志"
echo ""
