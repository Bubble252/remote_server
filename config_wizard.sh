#!/bin/bash
# config_wizard.sh - 配置向导

echo "=========================================="
echo "  ZMQ 系统配置向导"
echo "=========================================="
echo ""

# 检测当前 IP
CURRENT_IP=$(hostname -I | awk '{print $1}')
echo "📍 检测到当前电脑 IP: $CURRENT_IP"
echo ""

echo "请选择你的部署方式："
echo "1) A 和 C 在同一台电脑（当前电脑）"
echo "2) A 和 C 在不同电脑"
echo "3) 仅查看当前配置"
echo ""
read -p "请选择 (1-3): " choice

case $choice in
    1)
        echo ""
        echo "✅ 你选择了：A 和 C 在同一台电脑"
        echo ""
        echo "📝 需要配置的文件："
        echo ""
        echo "1️⃣ B.py（服务器端）"
        echo "   找到第 20 行："
        echo "   SERVER_C_HOST = \"localhost\""
        echo "   ↓ 改成 ↓"
        echo "   SERVER_C_HOST = \"$CURRENT_IP\""
        echo ""
        echo "2️⃣ A_real_video.py（本地）"
        echo "   第 11 行已经是："
        echo "   SERVER_B_HOST = \"202.112.113.74\"  ✅ 正确"
        echo ""
        echo "3️⃣ C_real_video.py（本地）"
        echo "   无需修改 ✅"
        echo ""
        read -p "是否自动修改 B.py？(y/n): " auto_fix
        
        if [ "$auto_fix" = "y" ]; then
            if [ -f "B.py" ]; then
                # 备份
                cp B.py B.py.bak
                echo "✅ 已备份为 B.py.bak"
                
                # 修改
                sed -i "s/SERVER_C_HOST = \"localhost\"/SERVER_C_HOST = \"$CURRENT_IP\"/" B.py
                echo "✅ 已修改 B.py"
                echo ""
                echo "验证："
                grep "SERVER_C_HOST" B.py | head -1
            else
                echo "❌ 未找到 B.py"
            fi
        fi
        ;;
        
    2)
        echo ""
        echo "✅ 你选择了：A 和 C 在不同电脑"
        echo ""
        read -p "请输入运行 C 的电脑的 IP 地址: " C_IP
        
        echo ""
        echo "📝 需要配置的文件："
        echo ""
        echo "1️⃣ B.py（服务器端）"
        echo "   找到第 20 行："
        echo "   SERVER_C_HOST = \"localhost\""
        echo "   ↓ 改成 ↓"
        echo "   SERVER_C_HOST = \"$C_IP\""
        echo ""
        echo "2️⃣ A_real_video.py（电脑1）"
        echo "   第 11 行已经是："
        echo "   SERVER_B_HOST = \"202.112.113.74\"  ✅ 正确"
        echo ""
        echo "3️⃣ C_real_video.py（电脑2：$C_IP）"
        echo "   无需修改 ✅"
        echo ""
        echo "⚠️ 重要提醒："
        echo "   - 确保电脑2（$C_IP）防火墙开放端口 5556、5558"
        echo "   - 如果不在同一局域网，需要配置端口转发或 VPN"
        echo ""
        
        read -p "是否自动修改 B.py？(y/n): " auto_fix
        
        if [ "$auto_fix" = "y" ]; then
            if [ -f "B.py" ]; then
                # 备份
                cp B.py B.py.bak
                echo "✅ 已备份为 B.py.bak"
                
                # 修改
                sed -i "s/SERVER_C_HOST = \".*\"/SERVER_C_HOST = \"$C_IP\"/" B.py
                echo "✅ 已修改 B.py"
                echo ""
                echo "验证："
                grep "SERVER_C_HOST" B.py | grep -v "^#" | head -1
            else
                echo "❌ 未找到 B.py"
            fi
        fi
        ;;
        
    3)
        echo ""
        echo "📋 当前配置："
        echo ""
        if [ -f "B.py" ]; then
            echo "B.py:"
            grep "SERVER_C_HOST" B.py | grep -v "^#" | head -1
        fi
        echo ""
        if [ -f "A_real_video.py" ]; then
            echo "A_real_video.py:"
            grep "SERVER_B_HOST" A_real_video.py | grep -v "^#" | head -1
        fi
        echo ""
        if [ -f "C_real_video.py" ]; then
            echo "C_real_video.py:"
            grep "SERVER_C_HOST" C_real_video.py | grep -v "^#" | head -1
        fi
        ;;
        
    *)
        echo "❌ 无效选择"
        exit 1
        ;;
esac

echo ""
echo "=========================================="
echo "  配置完成！"
echo "=========================================="
echo ""
echo "下一步："
echo "1. 上传 B.py 到服务器: ./upload_to_server.sh"
echo "2. 启动服务器 B: ./server_start.sh"
echo "3. 启动 C: python C_real_video.py"
echo "4. 启动 A: python A_real_video.py"
echo ""
