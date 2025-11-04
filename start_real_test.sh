#!/bin/bash
# start_real_test.sh - 真实视频流测试快速启动脚本

echo "=========================================="
echo "  真实视频流测试 - 快速启动"
echo "=========================================="
echo ""

echo "请选择要启动的组件："
echo ""
echo "1) 配置检查（推荐首次运行）"
echo "2) 启动 C 服务器（视频采集）"
echo "3) 启动 A 客户端（视频显示）"
echo "4) 上传 B 到云服务器"
echo "5) SSH 连接到云服务器"
echo "6) 安装依赖（opencv-python pyzmq numpy）"
echo ""
read -p "请选择 (1-6): " choice

case $choice in
    1)
        echo ""
        echo "🔍 运行配置检查..."
        python3 check_config.py
        ;;
    2)
        echo ""
        echo "📹 启动 C 服务器（视频采集）..."
        echo ""
        echo "⚠️  请确保："
        echo "  - 摄像头已连接"
        echo "  - 或修改了 C_real_video.py 中的 CAMERA_ID"
        echo ""
        read -p "按 Enter 继续..."
        python3 C_real_video.py
        ;;
    3)
        echo ""
        echo "🖥️  启动 A 客户端（视频显示）..."
        echo ""
        echo "⚠️  请确保："
        echo "  - C 服务器已启动"
        echo "  - B 服务器已在云端运行"
        echo "  - 修改了 A_real_video.py 中的 SERVER_B_HOST"
        echo ""
        read -p "按 Enter 继续..."
        python3 A_real_video.py
        ;;
    4)
        echo ""
        echo "📤 上传 B 到云服务器..."
        ./upload_to_server.sh
        ;;
    5)
        echo ""
        echo "🔐 SSH 连接到云服务器..."
        echo ""
        echo "💡 提示："
        echo "  - 安装依赖: pip3 install pyzmq"
        echo "  - 修改配置: cd /data7/yhx/zmq_middleware && nano B.py"
        echo "  - 启动服务: screen -S zmq_b && python3 B.py"
        echo "  - 退出screen: Ctrl+A 然后 D"
        echo ""
        read -p "按 Enter 继续连接..."
        ./connect.sh
        ;;
    6)
        echo ""
        echo "📦 安装依赖..."
        pip3 install opencv-python pyzmq numpy
        echo ""
        echo "✅ 依赖安装完成"
        echo ""
        ;;
    *)
        echo "❌ 无效选择"
        exit 1
        ;;
esac
