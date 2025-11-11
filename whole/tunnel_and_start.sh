#!/bin/bash
# 创建 SSH 隧道并登录到目标服务器，然后# 创建隧道并登录，然后自动启动 B
ssh -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 \
    -L 5556:localhost:5556 \
    -L 5557:localhost:5557 \
    -L 5558:localhost:5558 \
    root@202.112.113.74 \
    'source ~/miniconda3/etc/profile.d/conda.sh && conda activate lerobot_server && cd /data7/yhx/lerobot_data_collection && echo "========================================" && echo "📂 当前目录: $(pwd)" && echo "🐍 Conda 环境: $CONDA_DEFAULT_ENV" && echo "========================================" && echo "" && echo "📋 可用命令:" && echo "  ./start_b_whole.sh       - 前台运行 B（查看日志）" && echo "  ./start_b_background.sh  - 后台运行 B" && echo "  ./stop_b_whole.sh        - 停止 B" && echo "  ./view_logs.sh           - 查看 B 日志" && echo "" && exec bash'器

echo "========================================"
echo "🔗 创建隧道并启动 B 服务器"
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

echo "🚀 创建隧道并登录服务器..."
echo "   隧道会在 SSH 会话结束后自动关闭"
echo ""

# 创建隧道并登录，然后自动启动 B
ssh -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -L 5555:localhost:5555 \
    -L 5556:localhost:5556 \
    -L 5557:localhost:5557 \
    -L 5558:localhost:5558 \
    root@202.112.113.74 \
    'cd /data7/yhx/lerobot_data_collection && echo "========================================" && echo "📂 当前目录: $(pwd)" && echo "========================================" && echo "" && echo "📋 可用命令:" && echo "  ./start_b_whole.sh       - 前台运行 B（查看日志）" && echo "  ./start_b_background.sh  - 后台运行 B" && echo "  ./stop_b_whole.sh        - 停止 B" && echo "  ./view_logs.sh           - 查看 B 日志" && echo "" && exec bash'

echo ""
echo "========================================"
echo "🔗 SSH 隧道已断开"
echo "========================================"
