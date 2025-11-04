# B.py
import queue
import threading
from zmq_base import BaseInferenceClient, TorchSerializer
import zmq

# --- 配置 ---
# B 监听的端口 (给 A 发送控制命令)
SERVER_B_HOST_FOR_A_COMMAND = "0.0.0.0"
SERVER_B_PORT_FOR_A_COMMAND = 5555

# B 监听的端口 (给 A 推送视频流)
SERVER_B_HOST_FOR_A_VIDEO = "0.0.0.0"
SERVER_B_PORT_FOR_A_VIDEO = 5557

# C 的地址和端口 (B要去连接 - 控制命令)
# ⚠️ 重要：这里填写运行 C 的电脑的 IP 地址（不是 localhost！）
# 因为 B 在云服务器上，需要通过公网/局域网 IP 连接到你的本地电脑
# 获取本地 IP: hostname -I 或 ifconfig | grep "inet "
SERVER_C_HOST = "localhost"  # ← 部署前改成你的本地 IP，如 "192.168.1.100"
SERVER_C_PORT_COMMAND = 5556

# C 的地址和端口 (B要去连接 - 视频流)
SERVER_C_PORT_VIDEO = 5558
# ------------

# 线程安全的队列
queue_command_a_to_c = queue.Queue()  # 队列: 控制命令从 A 到 C
queue_video_c_to_a = queue.Queue(maxsize=2)  # 队列: 视频流从 C 到 A (限制队列大小避免积压)

def thread_command_handler():
    """
    线程1：处理控制命令流 (A -> B -> C)
    使用 DEALER-ROUTER 模式实现异步转发，无需等待响应
    """
    context = zmq.Context()
    
    # 接收来自 A 的控制命令 (PULL socket - 异步接收)
    socket_from_a = context.socket(zmq.PULL)
    socket_from_a.bind(f"tcp://{SERVER_B_HOST_FOR_A_COMMAND}:{SERVER_B_PORT_FOR_A_COMMAND}")
    
    # 向 C 发送控制命令 (PUSH socket - 异步发送)
    socket_to_c = context.socket(zmq.PUSH)
    socket_to_c.connect(f"tcp://{SERVER_C_HOST}:{SERVER_C_PORT_COMMAND}")
    
    print(f"[线程1-命令] 启动，监听 A 的命令: {SERVER_B_PORT_FOR_A_COMMAND}")
    print(f"[线程1-命令] 连接到 C: {SERVER_C_HOST}:{SERVER_C_PORT_COMMAND}")
    
    try:
        while True:
            # 非阻塞接收 A 的命令
            message = socket_from_a.recv()
            command = TorchSerializer.from_bytes(message)
            print(f"\n[线程1 A→C] 收到控制命令: {command}")
            
            # 立即转发给 C，不等待响应
            socket_to_c.send(TorchSerializer.to_bytes(command))
            print(f"[线程1 A→C] 命令已转发给 C (低延迟)")
            
    except Exception as e:
        print(f"[线程1-命令] 错误: {e}")
    finally:
        socket_from_a.close()
        socket_to_c.close()
        context.term()


def thread_video_handler():
    """
    线程2：处理视频流 (C -> B -> A)
    持续从 C 拉取视频帧，推送给 A
    """
    context = zmq.Context()
    
    # 从 C 接收视频流 (SUB socket - 订阅模式)
    socket_from_c = context.socket(zmq.SUB)
    socket_from_c.connect(f"tcp://{SERVER_C_HOST}:{SERVER_C_PORT_VIDEO}")
    socket_from_c.setsockopt_string(zmq.SUBSCRIBE, "")  # 订阅所有消息
    
    # 向 A 推送视频流 (PUB socket - 发布模式)
    socket_to_a = context.socket(zmq.PUB)
    socket_to_a.bind(f"tcp://{SERVER_B_HOST_FOR_A_VIDEO}:{SERVER_B_PORT_FOR_A_VIDEO}")
    
    print(f"[线程2-视频] 启动，从 C 接收视频: {SERVER_C_PORT_VIDEO}")
    print(f"[线程2-视频] 向 A 发布视频: {SERVER_B_PORT_FOR_A_VIDEO}")
    
    try:
        while True:
            # 接收 C 的视频帧
            video_frame = socket_from_c.recv()
            frame_data = TorchSerializer.from_bytes(video_frame)
            print(f"[线程2 C→A] 收到视频帧，大小: {len(video_frame)} bytes")
            
            # 立即转发给 A
            socket_to_a.send(video_frame)
            
    except Exception as e:
        print(f"[线程2-视频] 错误: {e}")
    finally:
        socket_from_c.close()
        socket_to_a.close()
        context.term()


def run_server_b():
    """
    主函数：启动两个独立的线程
    - 线程1：处理控制命令流 (A -> B -> C)
    - 线程2：处理视频流 (C -> B -> A)
    """
    print("=" * 60)
    print("服务器 B 启动 - 双线程低延迟架构")
    print("=" * 60)
    
    # 启动线程1：命令处理
    command_thread = threading.Thread(target=thread_command_handler, daemon=True)
    command_thread.start()
    
    # 启动线程2：视频流处理
    video_thread = threading.Thread(target=thread_video_handler, daemon=True)
    video_thread.start()
    
    print("\n两个线程已启动，独立运行，互不阻塞...")
    print("按 Ctrl+C 停止服务器\n")
    
    try:
        # 保持主线程运行
        command_thread.join()
        video_thread.join()
    except KeyboardInterrupt:
        print("\n\n服务器 B 正在关闭...")
        print("服务器 B 已关闭。")


if __name__ == "__main__":
    run_server_b()
