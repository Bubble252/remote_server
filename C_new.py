# C_new.py - 双线程服务器
import time
import threading
from datetime import datetime
from zmq_base import TorchSerializer
import zmq
import numpy as np

# --- 配置 ---
SERVER_C_HOST = "0.0.0.0"
SERVER_C_PORT_COMMAND = 5556  # 接收来自B的控制命令
SERVER_C_PORT_VIDEO = 5558    # 发送视频流给B
# ------------

# 全局状态：存储最新的控制命令
latest_command = {
    "euler_angles": {"roll": 0, "pitch": 0, "yaw": 0},
    "throttle": 0
}
command_lock = threading.Lock()


def thread_receive_commands():
    """
    线程1：接收来自 B 的控制命令
    """
    context = zmq.Context()
    socket = context.socket(zmq.PULL)
    socket.bind(f"tcp://{SERVER_C_HOST}:{SERVER_C_PORT_COMMAND}")
    
    print(f"[线程1-命令] 监听控制命令: {SERVER_C_PORT_COMMAND}")
    
    try:
        while True:
            # 接收命令
            message = socket.recv()
            command = TorchSerializer.from_bytes(message)
            
            # 更新全局状态
            with command_lock:
                latest_command.update(command)
            
            print(f"\n[线程1 B→C] 收到命令: 欧拉角({command['euler_angles']['roll']:.2f}, "
                  f"{command['euler_angles']['pitch']:.2f}, {command['euler_angles']['yaw']:.2f})")
            
            # 这里可以根据命令控制无人机、机器人等
            # simulate_drone_control(command)
            
    except KeyboardInterrupt:
        pass
    finally:
        socket.close()
        context.term()


def thread_send_video():
    """
    线程2：持续生成并发送视频流给 B
    """
    context = zmq.Context()
    socket = context.socket(zmq.PUB)
    socket.bind(f"tcp://{SERVER_C_HOST}:{SERVER_C_PORT_VIDEO}")
    
    print(f"[线程2-视频] 发布视频流: {SERVER_C_PORT_VIDEO}")
    
    # 等待订阅者连接
    time.sleep(0.5)
    
    frame_number = 0
    
    try:
        while True:
            # 模拟生成视频帧（实际应用中这里是摄像头采集）
            frame_number += 1
            
            # 模拟视频帧数据（实际应该是图像数据）
            frame_data = {
                "type": "video_frame",
                "frame_number": frame_number,
                "timestamp": datetime.now().isoformat(),
                "resolution": "1920x1080",
                # 实际应用中这里应该是图像数据，例如：
                # "image": np.random.randint(0, 255, (1080, 1920, 3), dtype=np.uint8)
                "data": f"Frame_{frame_number}"
            }
            
            # 获取当前控制状态（可选：叠加到视频中）
            with command_lock:
                frame_data["osd"] = {
                    "euler": latest_command.get("euler_angles", {}),
                    "throttle": latest_command.get("throttle", 0)
                }
            
            # 发送视频帧
            socket.send(TorchSerializer.to_bytes(frame_data))
            
            if frame_number % 30 == 0:
                print(f"[线程2 C→B] 发送视频帧 #{frame_number}")
            
            # 30 FPS (33.3ms per frame)
            time.sleep(0.033)
            
    except KeyboardInterrupt:
        pass
    finally:
        socket.close()
        context.term()


def run_server_c():
    """
    主函数：启动双线程服务器
    """
    print("=" * 60)
    print("服务器 C 启动 - 双线程模式")
    print("=" * 60)
    print("线程1: 接收控制命令")
    print("线程2: 发送视频流 (30 FPS)")
    print("=" * 60)
    
    # 启动命令接收线程
    command_thread = threading.Thread(target=thread_receive_commands, daemon=True)
    command_thread.start()
    
    # 启动视频发送线程
    video_thread = threading.Thread(target=thread_send_video, daemon=True)
    video_thread.start()
    
    print("\n服务器运行中，按 Ctrl+C 退出\n")
    
    try:
        command_thread.join()
        video_thread.join()
    except KeyboardInterrupt:
        print("\n\n服务器 C 正在关闭...")
        print("服务器 C 已关闭。")


if __name__ == "__main__":
    run_server_c()
