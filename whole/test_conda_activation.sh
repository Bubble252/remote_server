#!/bin/bash
# 测试 SSH 远程命令是否激活 conda 环境

echo "========================================"
echo "测试远程 SSH 命令的 conda 环境激活"
echo "========================================"
echo ""

echo "测试 1: 直接 SSH 执行命令（不会激活 conda）"
echo "-------------------------------------------"
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 \
    "ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74 'which python3'"

echo ""
echo "测试 2: SSH 交互式 shell（会激活 conda）"
echo "-------------------------------------------"
echo "如果你手动登录并执行命令，conda 环境会激活"
echo "因为 ~/.bashrc 会在交互式 shell 中自动执行"

echo ""
echo "测试 3: 在脚本中显式激活 conda"
echo "-------------------------------------------"
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 \
    "ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74 bash -c '
source ~/miniconda3/etc/profile.d/conda.sh
conda activate lerobot_server
echo \"Python 路径: \$(which python3)\"
echo \"Python 版本: \$(python3 --version)\"
python3 -c \"import sys; print(f\\\"环境: {sys.prefix}\\\")\"
'"

echo ""
echo "========================================"
echo "关键发现"
echo "========================================"
cat << 'INFO'

1. 非交互式 SSH 命令：
   - 不会执行 ~/.bashrc 或 ~/.bash_profile
   - 不会自动激活 conda 环境
   - 使用系统默认 Python

2. 交互式登录：
   - 会执行 ~/.bashrc
   - conda 可能配置了自动初始化
   - 环境会正确激活

3. 解决方案：
   - 在脚本中显式 source conda 初始化脚本
   - 显式激活 conda 环境
   - start_b_whole.sh 已经包含了这些步骤

问题是：
   当你通过 SSH 远程执行 start_b_whole.sh 时，
   脚本中的 conda 激活命令会正常工作！
   
INFO

echo ""
echo "测试 4: 验证 start_b_whole.sh 中的 conda 激活"
echo "-------------------------------------------"
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 \
    "ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74 'cd /data7/yhx/lerobot_data_collection && bash -x start_b_whole.sh 2>&1 | head -50'" 

