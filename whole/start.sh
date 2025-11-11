#!/bin/bash
# 一站式启动脚本 - 根据实际环境（两个服务器都在 Docker 中）

echo "========================================"
echo "ZMQ 视频流传输系统 - 快速启动"
echo "========================================"
echo ""
echo "检测结果: 两个服务器都在 Docker 容器中"
echo "需要使用 SSH 隧道方案"
echo ""
echo "请选择部署目标:"
echo "1) 跳板机 (202.112.113.78:2258) - 简单测试"
echo "2) 目标服务器 (202.112.113.74:2237) - 数据收集"
echo ""
read -p "请输入选项 (1/2): " choice

case $choice in
    1)
        echo ""
        echo "========================================"
        echo "方案: 跳板机部署（简单测试）"
        echo "========================================"
        echo ""
        echo "步骤说明:"
        echo "1. 部署 B_reverse.py 到跳板机"
        echo "2. 启动 SSH 隧道"
        echo "3. 在 SSH 隧道中启动 B"
        echo "4. 本地启动 A 和 C"
        echo ""
        read -p "按 Enter 开始部署..." dummy
        
        # 部署
        echo ""
        echo "正在部署到跳板机..."
        ./deploy_to_jumphost.sh
        
        if [ $? -ne 0 ]; then
            echo "❌ 部署失败"
            exit 1
        fi
        
        echo ""
        echo "========================================"
        echo "✅ 部署完成"
        echo "========================================"
        echo ""
        echo "接下来请执行以下步骤:"
        echo ""
        echo "1. 在新终端启动 SSH 隧道:"
        echo "   ssh -i ./leo_tmp_2258.txt -p 2258 \\"
        echo "       -L 5555:localhost:5555 -L 5556:localhost:5556 \\"
        echo "       -L 5557:localhost:5557 -L 5558:localhost:5558 \\"
        echo "       root@202.112.113.78"
        echo ""
        echo "2. 在 SSH 隧道终端中启动 B:"
        echo "   cd /root/zmq_middleware"
        echo "   ./start_b.sh"
        echo ""
        echo "3. 在新终端启动 A:"
        echo "   cd $(pwd)"
        echo "   python A_real_video.py"
        echo ""
        echo "4. 在新终端启动 C:"
        echo "   cd $(pwd)"
        echo "   python C_real_video_reverse.py"
        echo ""
        ;;
        
    2)
        echo ""
        echo "========================================"
        echo "方案: 目标服务器部署（数据收集）"
        echo "========================================"
        echo ""
        echo "步骤说明:"
        echo "1. 检查目标服务器访问权限"
        echo "2. 部署 B_reverse_whole.py 到目标服务器"
        echo "3. 启动 SSH 隧道到目标服务器"
        echo "4. 启动 B_reverse_whole.py"
        echo "5. 本地启动 A 和 C"
        echo ""
        read -p "按 Enter 开始..." dummy
        
        # 检查访问权限
        echo ""
        echo "步骤 1: 检查目标服务器访问权限..."
        if ssh -i ./leo_tmp_2258.txt -p 2258 -o StrictHostKeyChecking=no \
            root@202.112.113.78 \
            "ssh -i /root/.ssh/capri_yhx_2237 -p 2237 -o StrictHostKeyChecking=no \
            root@202.112.113.74 'echo SUCCESS'" 2>&1 | grep -q "SUCCESS"; then
            echo "✅ 目标服务器访问正常"
        else
            echo "⚠️  目标服务器访问失败，正在配置..."
            ./setup_target_server_access.sh
            if [ $? -ne 0 ]; then
                echo "❌ 配置失败"
                exit 1
            fi
        fi
        
        # 部署
        echo ""
        echo "步骤 2: 部署到目标服务器..."
        ./deploy_to_target_server.sh
        
        if [ $? -ne 0 ]; then
            echo "❌ 部署失败"
            exit 1
        fi
        
        echo ""
        echo "========================================"
        echo "✅ 部署完成"
        echo "========================================"
        echo ""
        echo "接下来请执行以下步骤:"
        echo ""
        echo "1. 在新终端启动 SSH 隧道到目标服务器:"
        echo "   ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78 \\"
        echo "       \"ssh -i /root/.ssh/capri_yhx_2237 -p 2237 \\"
        echo "       -L 5555:localhost:5555 -L 5556:localhost:5556 \\"
        echo "       -L 5557:localhost:5557 -L 5558:localhost:5558 \\"
        echo "       root@202.112.113.74\""
        echo ""
        echo "   或使用 ProxyJump（推荐）:"
        echo "   ssh -J root@202.112.113.78:2258 -p 2237 \\"
        echo "       -L 5555:localhost:5555 -L 5556:localhost:5556 \\"
        echo "       -L 5557:localhost:5557 -L 5558:localhost:5558 \\"
        echo "       root@202.112.113.74 -i ./capri_yhx_2237"
        echo ""
        echo "2. 在另一个终端登录目标服务器并启动 B:"
        echo "   ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78"
        echo "   ssh -i /root/.ssh/capri_yhx_2237 -p 2237 root@202.112.113.74"
        echo "   cd /data7/yhx/lerobot_data_collection"
        echo "   ./start_b_whole.sh"
        echo ""
        echo "3. 在新终端启动 A:"
        echo "   cd $(pwd)"
        echo "   python A_real_video.py"
        echo ""
        echo "4. 在新终端启动 C:"
        echo "   cd $(pwd)"
        echo "   python C_real_video_reverse.py"
        echo ""
        ;;
        
    *)
        echo "❌ 无效选项"
        exit 1
        ;;
esac

echo "========================================"
echo "提示"
echo "========================================"
echo ""
echo "查看详细文档:"
echo "- 检测结果: cat 检测结果与部署建议.md"
echo "- 完整指南: cat README.md"
echo ""
