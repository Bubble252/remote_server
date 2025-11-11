#!/bin/bash
# 快速检查目标服务器的 Python 环境

echo "========================================"
echo "检查目标服务器 Python 环境"
echo "========================================"
echo ""

ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 \
    "ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74" << 'ENDSSH'

echo "1. 激活 conda 环境"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate lerobot_server

echo ""
echo "2. Python 信息"
python3 --version
which python3
echo ""

echo "3. 检查已安装的包"
pip list | grep -E "opencv|lerobot|zmq"

echo ""
echo "4. 尝试导入 cv2"
python3 << 'PYEOF'
import sys
print(f"Python 可执行文件: {sys.executable}")
print(f"Python 路径: {sys.path}")
print("")

try:
    import cv2
    print(f"✅ cv2 成功导入")
    print(f"   版本: {cv2.__version__}")
    print(f"   路径: {cv2.__file__}")
except ImportError as e:
    print(f"❌ cv2 导入失败: {e}")

try:
    import lerobot
    print(f"✅ lerobot 成功导入")
except ImportError as e:
    print(f"❌ lerobot 导入失败: {e}")

try:
    import zmq
    print(f"✅ zmq 成功导入")
    print(f"   版本: {zmq.__version__}")
except ImportError as e:
    print(f"❌ zmq 导入失败: {e}")
PYEOF

echo ""
echo "5. 使用 python3 -c 测试"
python3 -c "import cv2; print('✅ cv2 可以通过 -c 导入')" 2>&1

ENDSSH

echo ""
echo "========================================"
echo "检查完成"
echo "========================================"
