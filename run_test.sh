#!/bin/bash
# run_test.sh - 快速测试启动脚本

echo "=========================================="
echo "  双线程架构快速测试"
echo "=========================================="
echo ""

# 检查 Python
if ! command -v python3 &> /dev/null; then
    echo "❌ Python3 未安装"
    exit 1
fi

echo "选择测试方式："
echo "1) 自动化测试（所有组件一起运行）"
echo "2) 手动测试（需要在3个终端分别运行）"
echo "3) 安装依赖"
echo ""
read -p "请选择 (1/2/3): " choice

case $choice in
    1)
        echo ""
        echo "🚀 启动自动化测试..."
        python3 test_system.py
        ;;
    2)
        echo ""
        echo "📋 手动测试步骤："
        echo ""
        echo "请打开 3 个终端窗口，分别运行以下命令："
        echo ""
        echo "终端 1:"
        echo "  cd $(pwd)"
        echo "  python3 C_new.py"
        echo ""
        echo "终端 2:"
        echo "  cd $(pwd)"
        echo "  python3 B.py"
        echo ""
        echo "终端 3:"
        echo "  cd $(pwd)"
        echo "  python3 A_new.py"
        echo ""
        echo "⚠️  注意：必须按顺序启动（C → B → A）"
        echo ""
        ;;
    3)
        echo ""
        echo "📦 安装依赖..."
        pip3 install pyzmq numpy
        echo ""
        echo "✅ 依赖安装完成"
        echo ""
        ;;
    *)
        echo "❌ 无效选择"
        exit 1
        ;;
esac
