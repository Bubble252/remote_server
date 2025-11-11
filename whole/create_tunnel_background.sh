#!/bin/bash
# 在后台创建 SSH 隧道（不登录服务器）

echo "========================================"
echo "🔗 创建后台 SSH 隧道"
echo "========================================"
echo ""

# 检查密钥文件
if [ ! -f "./leo_tmp_2258.txt" ] || [ ! -f "./capri_yhx_2237" ]; then
    echo "❌ 密钥文件不存在"
    exit 1
fi

chmod 400 ./leo_tmp_2258.txt ./capri_yhx_2237

# 检查并清理已有隧道
if ss -tln | grep -q ":5555.*LISTEN"; then
    echo "⚠️  端口 5555 已被占用，清理旧隧道..."
    pkill -9 -f 'ssh.*5555:localhost:5555' 2>/dev/null
    sleep 2
    
    # 再次检查
    if ss -tln | grep -q ":5555.*LISTEN"; then
        echo "❌ 无法清理端口，请手动执行："
        echo "   sudo lsof -ti:5555 | xargs kill -9"
        exit 1
    fi
    echo "✅ 旧隧道已清理"
fi

echo "🚀 创建后台隧道..."

# 后台创建隧道（-f 后台运行，-N 不执行命令）
ssh -f -N \
    -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 \
    -L 5556:localhost:5556 \
    -L 5557:localhost:5557 \
    -L 5558:localhost:5558 \
    root@202.112.113.74

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ 隧道已在后台启动"
    echo ""
    
    # 等待并验证
    sleep 2
    
    echo "🔍 验证端口..."
    SUCCESS=0
    for PORT in 5555 5556 5557 5558; do
        if ss -tln | grep -q ":${PORT}.*LISTEN"; then
            echo "  ✅ 端口 ${PORT}: 正在监听"
            SUCCESS=$((SUCCESS + 1))
        else
            echo "  ❌ 端口 ${PORT}: 未监听"
        fi
    done
    
    echo ""
    if [ $SUCCESS -eq 4 ]; then
        PID=$(pgrep -f 'ssh.*5555:localhost:5555' | head -1)
        echo "✅ 隧道验证成功! (PID: $PID)"
        echo ""
        echo "💡 接下来："
        echo "   1. 在新终端登录服务器: ./connect.sh"
        echo "   2. 启动 B: cd /data7/yhx/lerobot_data_collection && ./start_b_whole.sh"
        echo "   3. 或者后台启动: ./start_b_background.sh"
        echo ""
        echo "🛑 断开隧道: pkill -f 'ssh.*5555:localhost:5555'"
    else
        echo "⚠️  隧道部分失败 (${SUCCESS}/4 端口)"
    fi
    echo "========================================"
else
    echo ""
    echo "❌ 隧道创建失败"
    exit 1
fi
