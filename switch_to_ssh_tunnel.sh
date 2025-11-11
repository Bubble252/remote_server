#!/bin/bash
# 切换回SSH隧道模式

echo "=========================================="
echo "切换回SSH隧道模式"
echo "=========================================="
echo "模式: 通过localhost + SSH端口转发"
echo "=========================================="
echo ""

# 恢复备份（如果存在）
if [ -f "A_real_video.py.backup.ssh" ]; then
    cp A_real_video.py.backup.ssh A_real_video.py
    echo "✅ 从备份恢复 A_real_video.py"
else
    sed -i 's/SERVER_B_HOST = .*/SERVER_B_HOST = "localhost"  # 通过 SSH 隧道连接/' A_real_video.py
    echo "✅ 已更新 A_real_video.py"
fi

if [ -f "C_real_video_reverse.py.backup.ssh" ]; then
    cp C_real_video_reverse.py.backup.ssh C_real_video_reverse.py
    echo "✅ 从备份恢复 C_real_video_reverse.py"
else
    sed -i 's/SERVER_B_HOST = .*/SERVER_B_HOST = "localhost"  # 通过 SSH 隧道连接/' C_real_video_reverse.py
    echo "✅ 已更新 C_real_video_reverse.py"
fi

echo ""
echo "=========================================="
echo "✅ 配置切换完成！"
echo "=========================================="
echo ""
echo "📋 下一步操作："
echo ""
echo "1. SSH登录跳板机并启动B:"
echo "   ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78"
echo "   cd /root/zmq_middleware"
echo "   python3 B_reverse.py"
echo ""
echo "2. 在本地创建SSH隧道 (新终端):"
echo "   ssh -i ./leo_tmp_2258.txt -p 2258 \\"
echo "       -L 5555:localhost:5555 \\"
echo "       -L 5556:localhost:5556 \\"
echo "       -L 5557:localhost:5557 \\"
echo "       -L 5558:localhost:5558 \\"
echo "       -N root@202.112.113.78"
echo ""
echo "3. 验证SSH隧道 (新终端):"
echo "   for port in 5555 5556 5557 5558; do nc -zv localhost \$port; done"
echo ""
echo "4. 启动C和A:"
echo "   # 终端1"
echo "   conda activate lerobot_recieve"
echo "   python C_real_video_reverse.py"
echo ""
echo "   # 终端2"
echo "   conda activate lerobot_recieve"
echo "   python A_real_video.py"
echo ""
echo "=========================================="
