#!/bin/bash
# 快速启动 A 和 C 客户端（目标服务器版本）
# 同时启动两个客户端，方便测试

set -e

cd "$(dirname "$0")"

echo "========================================"
echo "快速启动 - 目标服务器版本"
echo "========================================"
echo "目标服务器: 202.112.113.74"
echo "不需要 SSH 隧道（直接连接）"
echo "========================================"
echo ""

# 检查文件是否存在
if [ ! -f "A_real_video_target.py" ]; then
    echo "❌ 错误: A_real_video_target.py 不存在"
    exit 1
fi

if [ ! -f "C_real_video_reverse_target.py" ]; then
    echo "❌ 错误: C_real_video_reverse_target.py 不存在"
    exit 1
fi

echo "✅ 文件检查完成"
echo ""

# 检查 Python 环境
echo "检查 Python 环境..."
if ! command -v python3 &> /dev/null; then
    echo "❌ 错误: 未找到 python3"
    exit 1
fi

# 检查必要的库
python3 << 'EOF'
import sys
errors = []

try:
    import zmq
except ImportError:
    errors.append("zmq (pyzmq)")

try:
    import cv2
except ImportError:
    errors.append("cv2 (opencv-python)")

try:
    import numpy
except ImportError:
    errors.append("numpy")

if errors:
    print("❌ 错误: 缺少以下 Python 库:")
    for lib in errors:
        print(f"   - {lib}")
    print("\n请安装:")
    print("   pip install pyzmq opencv-python numpy")
    sys.exit(1)
else:
    print("✅ Python 依赖检查完成")
EOF

if [ $? -ne 0 ]; then
    exit 1
fi

echo ""
echo "========================================"
echo "启动客户端"
echo "========================================"
echo ""
echo "⚠️  重要提示:"
echo "1. 确保目标服务器 B_reverse_whole.py 已启动"
echo "2. 确保防火墙允许端口 5555-5558"
echo "3. 两个窗口都会显示实时日志"
echo "4. 按 Ctrl+C 停止所有进程"
echo ""
echo "按 Enter 继续..."
read

# 使用 gnome-terminal 或 xterm 打开两个终端窗口
# 优先使用 gnome-terminal（Ubuntu/Debian）
if command -v gnome-terminal &> /dev/null; then
    echo "使用 gnome-terminal 启动..."
    
    # 启动 A 客户端
    gnome-terminal --title="A 客户端 (显示视频)" -- bash -c "
        cd '$PWD'
        echo '启动 A 客户端...'
        python3 A_real_video_target.py
        echo ''
        echo '按 Enter 关闭窗口...'
        read
    " &
    
    sleep 1
    
    # 启动 C 客户端
    gnome-terminal --title="C 客户端 (采集视频)" -- bash -c "
        cd '$PWD'
        echo '启动 C 客户端...'
        python3 C_real_video_reverse_target.py
        echo ''
        echo '按 Enter 关闭窗口...'
        read
    " &
    
    echo "✅ 已在新终端窗口启动 A 和 C 客户端"
    echo ""
    echo "提示: 关闭终端窗口或按 Ctrl+C 停止客户端"
    
# 如果没有 gnome-terminal，尝试 xterm
elif command -v xterm &> /dev/null; then
    echo "使用 xterm 启动..."
    
    xterm -title "A 客户端 (显示视频)" -e bash -c "
        cd '$PWD'
        echo '启动 A 客户端...'
        python3 A_real_video_target.py
        echo ''
        echo '按 Enter 关闭窗口...'
        read
    " &
    
    sleep 1
    
    xterm -title "C 客户端 (采集视频)" -e bash -c "
        cd '$PWD'
        echo '启动 C 客户端...'
        python3 C_real_video_reverse_target.py
        echo ''
        echo '按 Enter 关闭窗口...'
        read
    " &
    
    echo "✅ 已在新终端窗口启动 A 和 C 客户端"
    echo ""
    echo "提示: 关闭终端窗口停止客户端"
    
# 如果都没有，使用后台运行 + screen（如果可用）
elif command -v screen &> /dev/null; then
    echo "使用 screen 启动..."
    
    screen -dmS client_a bash -c "cd '$PWD' && python3 A_real_video_target.py"
    screen -dmS client_c bash -c "cd '$PWD' && python3 C_real_video_reverse_target.py"
    
    echo "✅ 已在 screen 会话中启动 A 和 C 客户端"
    echo ""
    echo "查看客户端输出:"
    echo "   A 客户端: screen -r client_a"
    echo "   C 客户端: screen -r client_c"
    echo ""
    echo "分离会话: 按 Ctrl+A 然后按 D"
    echo ""
    echo "停止客户端:"
    echo "   screen -X -S client_a quit"
    echo "   screen -X -S client_c quit"
    
# 如果什么都没有，简单的后台运行
else
    echo "使用简单后台模式启动..."
    
    python3 A_real_video_target.py > a_client.log 2>&1 &
    PID_A=$!
    echo "A 客户端已启动，PID: $PID_A，日志: a_client.log"
    
    sleep 1
    
    python3 C_real_video_reverse_target.py > c_client.log 2>&1 &
    PID_C=$!
    echo "C 客户端已启动，PID: $PID_C，日志: c_client.log"
    
    echo ""
    echo "查看日志:"
    echo "   tail -f a_client.log"
    echo "   tail -f c_client.log"
    echo ""
    echo "停止客户端:"
    echo "   kill $PID_A $PID_C"
    
    # 保存 PID 到文件
    echo "$PID_A" > a_client.pid
    echo "$PID_C" > c_client.pid
    
    echo ""
    echo "提示: 也可以运行 ./stop_clients.sh 停止所有客户端"
fi

echo ""
echo "========================================"
echo "启动完成"
echo "========================================"
