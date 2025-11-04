# A_new.py - 双线程客户端
import time
import threading
from datetime import datetime
from zmq_base import TorchSerializer
import zmq
import numpy as np

# --- 配置 ---
SERVER_B_HOST = "localhost"
SERVER_B_PORT_COMMAND = 5555  # 发送控制命令
SERVER_B_PORT_VIDEO = 5557    # 接收视频流
# ------------

def thread_send_commands():
    """
    线程1：持续发送控制命令（欧拉角等）到 B
    """
    context = zmq.Context()
    socket = context.socket(zmq.PUSH)
    socket.connect(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_COMMAND}")
    
    print(f"[线程1-命令] 连接到 B 的命令端口: {SERVER_B_PORT_COMMAND}")
    
    # 模拟欧拉角控制命令
    roll, pitch, yaw = 0.0, 0.0, 0.0
    
    try:
        while True:
            # 生成控制命令（模拟欧拉角变化）
            roll = (roll + 0.1) % 360
            pitch = (pitch + 0.2) % 360
            yaw = (yaw + 0.15) % 360
            
            command = {
                "type": "control",
                "timestamp": datetime.now().isoformat(),
                "euler_angles": {
                    "roll": round(roll, 2),
                    "pitch": round(pitch, 2),
                    "yaw": round(yaw, 2)
                },
                "throttle": 0.5
            }
            
            # 发送命令
            socket.send(TorchSerializer.to_bytes(command))
            print(f"\n[线程1 A→B] 发送命令: 欧拉角({command['euler_angles']['roll']:.2f}, "
                  f"{command['euler_angles']['pitch']:.2f}, {command['euler_angles']['yaw']:.2f})")
            
            # 50Hz 控制频率 (20ms)
            time.sleep(0.02)
            
    except KeyboardInterrupt:
        pass
    finally:
        socket.close()
        context.term()


def thread_receive_video():
    """
    线程2：持续接收来自 B 的视频流
    """
    context = zmq.Context()
    socket = context.socket(zmq.SUB)
    socket.connect(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_VIDEO}")
    socket.setsockopt_string(zmq.SUBSCRIBE, "")  # 订阅所有消息
    
    print(f"[线程2-视频] 订阅 B 的视频流: {SERVER_B_PORT_VIDEO}")
    
    frame_count = 0
    
    try:
        while True:
            # 接收视频帧
            video_data = socket.recv()
            frame = TorchSerializer.from_bytes(video_data)
            
            frame_count += 1
            if frame_count % 30 == 0:  # 每30帧打印一次
                print(f"[线程2 B→A] 收到视频帧 #{frame_count}, "
                      f"大小: {len(video_data)} bytes, "
                      f"分辨率: {frame.get('resolution', 'N/A')}")
            
    except KeyboardInterrupt:
        pass
    finally:
        socket.close()
        context.term()


def run_client_a():
    """
    主函数：启动双线程客户端
    """
    print("=" * 60)
    print("客户端 A 启动 - 双线程低延迟模式")
    print("=" * 60)
    print("线程1: 发送控制命令 (50Hz)")
    print("线程2: 接收视频流")
    print("=" * 60)
    
    # 启动命令发送线程
    command_thread = threading.Thread(target=thread_send_commands, daemon=True)
    command_thread.start()
    
    # 启动视频接收线程
    video_thread = threading.Thread(target=thread_receive_video, daemon=True)
    video_thread.start()
    
    print("\n客户端运行中，按 Ctrl+C 退出\n")
    
    try:
        command_thread.join()
        video_thread.join()
    except KeyboardInterrupt:
        print("\n\n客户端 A 正在关闭...")
        print("客户端 A 已关闭。")


if __name__ == "__main__":
    run_client_a()
