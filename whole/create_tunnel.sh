#!/bin/bash
# 创建到目标服务器的 SSH 隧道（通过跳板# 使用 ProxyCommand 方式(可以分别指定两个密钥)
# 使用 -f 后台运行，-N 不执行远程命令
ssh -f -N -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 \
    -L 5556:localhost:5556 \
    -L 5557:localhost:5557 \
    -L 5558:localhost:5558 \
    root@202.112.113.74

# 检查 SSH 命令是否成功
if [ $? -eq 0 ]; then
    echo "✅ SSH 隧道已在后台启动"
    echo ""
    
    # 等待端口启动
    echo "⏳ 等待 2 秒让端口建立..."
    sleep 2
    echo ""
    
    # 验证隧道
    echo "🔍 验证隧道端口..."
    echo ""
    
    PORTS=(5555 5556 5557 5558)
    SUCCESS_COUNT=0
    FAIL_COUNT=0
    
    for PORT in "${PORTS[@]}"; do
        # 使用 netstat 或 ss 检查端口监听
        if command -v ss &> /dev/null; then
            if ss -tln | grep -q ":${PORT}.*LISTEN"; then
                echo "  ✅ 端口 ${PORT}: 正在监听"
                SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
            else
                echo "  ❌ 端口 ${PORT}: 未监听"
                FAIL_COUNT=$((FAIL_COUNT + 1))
            fi
        elif command -v netstat &> /dev/null; then
            if netstat -tln | grep -q ":${PORT}.*LISTEN"; then
                echo "  ✅ 端口 ${PORT}: 正在监听"
                SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
            else
                echo "  ❌ 端口 ${PORT}: 未监听"
                FAIL_COUNT=$((FAIL_COUNT + 1))
            fi
        else
            echo "  ⚠️  端口 ${PORT}: 无法检测 (需要 ss 或 netstat)"
        fi
    done
    
    echo ""
    echo "========================================"
    if [ $SUCCESS_COUNT -eq 4 ]; then
        echo "✅ 隧道验证成功! 所有 4 个端口都在监听"
        echo ""
        echo "📋 SSH 隧道信息:"
        echo "   进程 PID: $(pgrep -f 'ssh.*5555:localhost:5555' | head -1)"
        echo "   本地端口: 5555, 5556, 5557, 5558"
        echo "   目标地址: localhost:5555-5558"
        echo ""
        echo "💡 提示:"
        echo "   - 隧道在后台运行，关闭此终端不会断开"
        echo "   - 要断开隧道，请使用: kill \$(pgrep -f 'ssh.*5555:localhost:5555')"
        echo "   - 或者使用 pkill: pkill -f 'ssh.*5555:localhost:5555'"
    elif [ $SUCCESS_COUNT -gt 0 ]; then
        echo "⚠️  隧道部分成功: ${SUCCESS_COUNT}/4 个端口在监听"
        echo "   可能需要检查目标服务器的端口状态"
    else
        echo "❌ 隧道验证失败: 没有端口在监听"
        echo "   可能需要检查 SSH 连接或目标服务器配置"
    fi
    echo "========================================"
else
    echo ""
    echo "========================================"
    echo "❌ SSH 隧道创建失败"
    echo "   请检查网络连接和密钥配置"
    echo "========================================"
    exit 1
fi===================================="
echo "🔗 创建 SSH 隧道到目标服务器"
echo "========================================"
echo ""
echo "跳板机: root@202.112.113.78:2258"
echo "目标服务器: root@202.112.113.74:2237"
echo "隧道端口: 5555, 5556, 5557, 5558"
echo ""
echo "⚠️  保持此终端打开，SSH 隧道才会保持连接"
echo "   按 Ctrl+C 可以断开隧道"
echo ""
echo "========================================"
echo ""

# 检查密钥文件
if [ ! -f "./leo_tmp_2258.txt" ]; then
    echo "❌ 错误: 跳板机密钥文件不存在: ./leo_tmp_2258.txt"
    exit 1
fi

if [ ! -f "./capri_yhx_2237" ]; then
    echo "❌ 错误: 目标服务器密钥文件不存在: ./capri_yhx_2237"
    exit 1
fi

# 设置密钥权限
chmod 400 ./leo_tmp_2258.txt
chmod 400 ./capri_yhx_2237

echo "🚀 正在建立 SSH 隧道..."
echo ""

# 使用 ProxyCommand 方式（可以分别指定两个密钥）
ssh -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 \
    -L 5556:localhost:5556 \
    -L 5557:localhost:5557 \
    -L 5558:localhost:5558 \
    root@202.112.113.74

# 如果 SSH 连接断开，显示提示信息


echo "SSH 隧道已断开"

