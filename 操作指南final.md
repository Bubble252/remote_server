
推送B到服务器（这个已完成 其实是那个跳板机 这这这）
```
./deploy_to_jumphost.sh
```

@TODO
需要把它部署到目标服务器


运行python B_reverse.py
```
#ssh到此跳板机
ssh -i ./leo_tmp_2258.txt -p 2258 root@202.112.113.78

#运行
python B_reverse.py

```


创建隧道并检查（因为服务器用了docker）都在本地运行
```
#创建隧道
ssh -i ./leo_tmp_2258.txt -p 2258 -L 5555:localhost:5555 -L 5556:localhost:5556 -L 5557:localhost:5557 -L 5558:localhost:5558 -N root@202.112.113.78
#检查
sleep 2 && for port in 5555 5556 5557 5558; do echo -n "测试端口 $port: "; nc -zv -w 2 localhost $port 2>&1 | grep -q succeeded && echo "✅ 隧道已建立" || echo "⏳ 等待中"; done
```



在A、C两台电脑上运行
```
# 终端 1 - 启动 C
conda activate lerobot_recieve
python C_real_video_reverse.py

# 终端 2 - 启动 A
conda activate lerobot_recieve
python A_real_video.py

```

