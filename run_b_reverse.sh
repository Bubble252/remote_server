#!/bin/bash
# run_b_reverse.sh - 在服务器上启动 B_reverse.py 的辅助脚本

# 初始化 conda
if [ -f ~/miniconda3/etc/profile.d/conda.sh ]; then
    source ~/miniconda3/etc/profile.d/conda.sh
elif [ -f ~/anaconda3/etc/profile.d/conda.sh ]; then
    source ~/anaconda3/etc/profile.d/conda.sh
else
    echo "❌ 找不到 conda"
    exit 1
fi

# 激活环境
conda activate lerobot_server

if [ $? -ne 0 ]; then
    echo "❌ 无法激活 lerobot_server 环境"
    exit 1
fi

# 进入工作目录
cd /data7/yhx/zmq_middleware

# 启动 B
echo "启动 B_reverse.py..."
python B_reverse.py
