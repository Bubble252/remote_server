#!/bin/bash
# server_start.sh - 在服务器上运行此脚本来启动 B
# 使用方法：
#   1. 上传到服务器后直接运行：./server_start.sh
#   2. 脚本会自动检测当前目录

echo "=========================================="
echo "  启动 ZMQ 中间件服务器 B"
echo "=========================================="
echo ""

# 获取当前目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "📁 工作目录: $SCRIPT_DIR"
echo ""

# 检测 conda
if ! command -v conda &> /dev/null; then
    echo "❌ conda 未找到"
    echo "请确保 conda 已安装并在 PATH 中"
    exit 1
fi

# 激活 conda 环境
echo "🔧 激活 conda 环境: lerobot_server"
source ~/miniconda3/etc/profile.d/conda.sh  # 或 ~/anaconda3/etc/profile.d/conda.sh
conda activate lerobot_server

if [ $? -ne 0 ]; then
    echo "❌ 无法激活 lerobot_server 环境"
    echo "可用环境列表："
    conda env list
    exit 1
fi

echo "✅ 环境已激活: $(conda info --envs | grep '*')"
echo ""

# 检查 pyzmq
echo "🔍 检查 pyzmq..."
python -c "import zmq; print(f'✅ pyzmq 版本: {zmq.zmq_version()}')" 2>/dev/null

if [ $? -ne 0 ]; then
    echo "⚠️  pyzmq 未安装，正在安装..."
    pip install pyzmq
    
    if [ $? -ne 0 ]; then
        echo "❌ pyzmq 安装失败"
        exit 1
    fi
fi

echo ""
echo "请选择操作："
echo "1) 启动 B 服务器（前台运行，可查看输出）"
echo "2) 启动 B 服务器（后台运行，使用 screen）"
echo "3) 查看运行中的 B 服务器日志"
echo "4) 停止 B 服务器"
echo "5) 修改 B.py 配置"
echo ""
read -p "请选择 (1-5): " choice

case $choice in
    1)
        echo ""
        echo "🚀 启动 B 服务器（前台）..."
        echo "按 Ctrl+C 停止"
        echo ""
        cd "$SCRIPT_DIR"
        python B.py
        ;;
    2)
        echo ""
        echo "🚀 启动 B 服务器（后台 screen）..."
        
        # 检查是否已在运行
        if screen -list | grep -q "zmq_b"; then
            echo "⚠️  B 服务器已在运行"
            echo "要重启吗？(y/n)"
            read -p "> " restart
            if [ "$restart" = "y" ]; then
                screen -S zmq_b -X quit
                sleep 1
            else
                exit 0
            fi
        fi
        
        cd "$SCRIPT_DIR"
        screen -dmS zmq_b bash -c "conda activate lerobot_server && python B.py"
        
        sleep 2
        
        if screen -list | grep -q "zmq_b"; then
            echo "✅ B 服务器已在后台启动"
            echo ""
            echo "💡 查看日志: screen -r zmq_b"
            echo "💡 退出查看: Ctrl+A 然后 D"
            echo "💡 停止服务: screen -S zmq_b -X quit"
        else
            echo "❌ 启动失败，请检查日志"
        fi
        ;;
    3)
        echo ""
        echo "📋 查看 B 服务器日志..."
        echo "按 Ctrl+A+D 退出查看"
        echo ""
        sleep 2
        screen -r zmq_b
        ;;
    4)
        echo ""
        echo "🛑 停止 B 服务器..."
        screen -S zmq_b -X quit
        
        if [ $? -eq 0 ]; then
            echo "✅ B 服务器已停止"
        else
            echo "⚠️  未找到运行中的 B 服务器"
        fi
        ;;
    5)
        echo ""
        echo "📝 修改 B.py 配置..."
        cd "$SCRIPT_DIR"
        nano B.py
        echo ""
        echo "配置已修改，记得重启服务器"
        ;;
    *)
        echo "❌ 无效选择"
        exit 1
        ;;
esac
