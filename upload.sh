#!/bin/bash
# 上传项目文件到目标服务器

cd /home/bubble/桌面/lerobot_recieve

echo "上传 signaling_server.py 和 requirements.txt 到远程服务器..."

scp -i capri_yhx_2237 -P 2237 \
  -o "ProxyCommand ssh -i leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
  signaling_server.py requirements.txt \
  root@202.112.113.74:/data7/yhx/robot_signaling/

if [ $? -eq 0 ]; then
    echo "✅ 上传完成!"
    echo ""
    echo "下一步: 重启远程信令服务器"
    echo "  ./connect.sh"
    echo "  screen -S robot_signal -X quit"
    echo "  cd /data7/yhx/robot_signaling"
    echo "  screen -dmS robot_signal python3 signaling_server.py"
else
    echo "❌ 上传失败!"
    exit 1
fi
