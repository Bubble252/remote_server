#!/bin/bash
# 停止所有客户端进程

echo "正在停止所有客户端..."

# 方法1: 如果有保存的 PID
if [ -f "a_client.pid" ]; then
    PID_A=$(cat a_client.pid)
    if ps -p $PID_A > /dev/null 2>&1; then
        kill $PID_A 2>/dev/null
        echo "✅ 已停止 A 客户端 (PID: $PID_A)"
    fi
    rm -f a_client.pid
fi

if [ -f "c_client.pid" ]; then
    PID_C=$(cat c_client.pid)
    if ps -p $PID_C > /dev/null 2>&1; then
        kill $PID_C 2>/dev/null
        echo "✅ 已停止 C 客户端 (PID: $PID_C)"
    fi
    rm -f c_client.pid
fi

# 方法2: 如果有 screen 会话
if command -v screen &> /dev/null; then
    screen -X -S client_a quit 2>/dev/null && echo "✅ 已停止 screen 会话: client_a"
    screen -X -S client_c quit 2>/dev/null && echo "✅ 已停止 screen 会话: client_c"
fi

# 方法3: 通过进程名强制停止
pkill -f "A_real_video_target.py" 2>/dev/null && echo "✅ 已停止所有 A_real_video_target.py 进程"
pkill -f "C_real_video_reverse_target.py" 2>/dev/null && echo "✅ 已停止所有 C_real_video_reverse_target.py 进程"

echo ""
echo "所有客户端已停止"
