#!/bin/bash
# 检查整个系统的状态

echo "========================================"
echo "系统状态检查"
echo "========================================"

# 1. 检查 C 是否在本地运行
echo ""
echo "1. 检查本地 C 进程:"
ps aux | grep C_real_video_reverse.py | grep -v grep
if [ $? -eq 0 ]; then
    echo "   ✅ C 正在运行"
else
    echo "   ❌ C 未运行"
fi

# 2. 检查 A 是否在本地运行
echo ""
echo "2. 检查本地 A 进程:"
ps aux | grep A_real_video.py | grep -v grep
if [ $? -eq 0 ]; then
    echo "   ✅ A 正在运行"
else
    echo "   ❌ A 未运行"
fi

# 3. 测试到服务器 B 的网络连接
echo ""
echo "3. 测试到服务器的网络连接:"
for port in 5555 5556 5557 5558; do
    nc -zv -w 2 202.112.113.74 $port 2>&1 | grep -q succeeded
    if [ $? -eq 0 ]; then
        echo "   ✅ 端口 $port 可达"
    else
        echo "   ❌ 端口 $port 不可达"
    fi
done

echo ""
echo "========================================"
echo "建议操作:"
echo "========================================"
echo "1. 如果 C 未运行，请在新终端运行:"
echo "   conda activate lerobot_recieve"
echo "   python C_real_video_reverse.py"
echo ""
echo "2. 如果端口不可达，请检查服务器 B 是否运行:"
echo "   (通过 SSH 登录服务器查看)"
echo ""
echo "3. 查看 C 的输出，确认是否显示连接成功"
echo ""
