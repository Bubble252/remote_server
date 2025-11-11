#!/bin/bash
# 切换到目标服务器模式（去掉SSH隧道）

TARGET_SERVER="202.112.113.74"

echo "=========================================="
echo "切换到目标服务器直连模式"
echo "=========================================="
echo "目标服务器: $TARGET_SERVER"
echo "优势: 去掉SSH隧道，降低20-60ms延迟"
echo "=========================================="
echo ""

# 备份原文件
cp A_real_video.py A_real_video.py.backup.ssh
cp C_real_video_reverse.py C_real_video_reverse.py.backup.ssh
echo "✅ 已备份原配置文件"

# 修改A的配置
sed -i "s/SERVER_B_HOST = .*/SERVER_B_HOST = \"$TARGET_SERVER\"  # 直连目标服务器/" A_real_video.py
echo "✅ 已更新 A_real_video.py"

# 修改C的配置
sed -i "s/SERVER_B_HOST = .*/SERVER_B_HOST = \"$TARGET_SERVER\"  # 直连目标服务器/" C_real_video_reverse.py
echo "✅ 已更新 C_real_video_reverse.py"

echo ""
echo "=========================================="
echo "✅ 配置切换完成！"
echo "=========================================="
echo ""
echo "📋 下一步操作："
echo ""
echo "1. 部署B到目标服务器:"
echo "   ./deploy_reverse.sh"
echo ""
echo "2. SSH登录到目标服务器并启动B:"
echo "   ssh -i ./capri_yhx_2237 -p 2237 -o \"ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78\" root@$TARGET_SERVER"
echo "   cd /data7/yhx/zmq_middleware"
echo "   conda activate lerobot_server"
echo "   python B_reverse.py"
echo ""
echo "3. 测试端口连接 (在新终端):"
echo "   nc -zv $TARGET_SERVER 5555"
echo "   nc -zv $TARGET_SERVER 5556"
echo "   nc -zv $TARGET_SERVER 5557"
echo "   nc -zv $TARGET_SERVER 5558"
echo ""
echo "4. 启动C和A (不再需要SSH隧道！):"
echo "   # 终端1"
echo "   conda activate lerobot_recieve"
echo "   python C_real_video_reverse.py"
echo ""
echo "   # 终端2"
echo "   conda activate lerobot_recieve"
echo "   python A_real_video.py"
echo ""
echo "=========================================="
echo "💡 提示："
echo "如果端口连接失败，可能需要在服务器上开放防火墙："
echo "  sudo ufw allow 5555:5558/tcp"
echo ""
echo "如果要恢复SSH隧道模式，运行:"
echo "  ./switch_to_ssh_tunnel.sh"
echo "=========================================="
