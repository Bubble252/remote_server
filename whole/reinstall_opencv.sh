#!/bin/bash
# 强制重新安装 opencv-python-headless

echo "========================================"
echo "强制重新安装 OpenCV"
echo "========================================"
echo ""

ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 \
    "ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74" << 'ENDSSH'

# 激活环境
source ~/miniconda3/etc/profile.d/conda.sh
conda activate lerobot_server

echo "1. 卸载所有 opencv 相关包"
pip uninstall opencv-python opencv-python-headless opencv-contrib-python -y

echo ""
echo "2. 清理缓存"
pip cache purge

echo ""
echo "3. 重新安装 opencv-python-headless"
pip install --no-cache-dir opencv-python-headless

echo ""
echo "4. 验证安装"
pip show opencv-python-headless

echo ""
echo "5. 测试导入"
python3 -c "import cv2; print(f'✅ 成功！cv2 版本: {cv2.__version__}')"

ENDSSH

echo ""
echo "========================================"
echo "完成"
echo "========================================"
