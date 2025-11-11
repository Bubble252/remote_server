#!/bin/bash
# 在目标服务器上修复 OpenCV 依赖问题

echo "========================================"
echo "修复目标服务器 OpenCV 依赖"
echo "========================================"
echo ""

ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 \
    "ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74" << 'ENDSSH'

# 激活环境
source ~/miniconda3/etc/profile.d/conda.sh
conda activate lerobot_server

echo "当前安装的 OpenCV 包："
pip list | grep opencv

echo ""
echo "卸载 opencv-python，安装 opencv-python-headless..."
pip uninstall opencv-python -y
pip install opencv-python-headless

echo ""
echo "验证安装："
python3 -c "import cv2; print(f'✅ cv2 导入成功！版本: {cv2.__version__}')"

ENDSSH

echo ""
echo "========================================"
echo "修复完成"
echo "========================================"
