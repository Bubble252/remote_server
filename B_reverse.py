# B_reverse.py - 反向连接版本（适用于 C 在 NAT 后面的情况）
import queue
import threading
from zmq_base import BaseInferenceClient, TorchSerializer
import zmq

# --- 配置 ---
# B 监听的端口 (给 A 接收控制命令)
SERVER_B_HOST = "0.0.0.0"
SERVER_B_PORT_FOR_A_COMMAND = 5555

# B 监听的端口 (给 A 推送视频流)
SERVER_B_PORT_FOR_A_VIDEO = 5557

# B 监听的端口 (让 C 主动连接 - 控制命令转发)
SERVER_B_PORT_FOR_C_COMMAND = 5556

# B 监听的端口 (让 C 主动连接 - 视频流上传)
SERVER_B_PORT_FOR_C_VIDEO = 5558
# ------------

def thread_command_handler():
    """
    线程1：处理控制命令流 (A -> B -> C)
    反向模式：C 主动连接 B
    """
    context = zmq.Context()
    
    # 接收来自 A 的控制命令 (PULL socket)
    socket_from_a = context.socket(zmq.PULL)
    socket_from_a.bind(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_FOR_A_COMMAND}")
    
    # 等待 C 主动连接并接收命令 (PUSH socket - B 推送给 C)
    socket_to_c = context.socket(zmq.PUSH)
    socket_to_c.bind(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_FOR_C_COMMAND}")
    
    print(f"[线程1-命令] 启动")
    print(f"[线程1-命令] 监听 A 的命令: *:{SERVER_B_PORT_FOR_A_COMMAND}")
    print(f"[线程1-命令] 等待 C 连接: *:{SERVER_B_PORT_FOR_C_COMMAND}")
    
    try:
        while True:
            # 接收 A 的命令
            message = socket_from_a.recv()
            command = TorchSerializer.from_bytes(message)
            print(f"\n[线程1 A→C] 收到控制命令: {command}")
            
            # 转发给 C（C 已经连接到这个端口）
            socket_to_c.send(TorchSerializer.to_bytes(command))
            print(f"[线程1 A→C] 命令已转发给 C")
            
    except Exception as e:
        print(f"[线程1-命令] 错误: {e}")
    finally:
        socket_from_a.close()
        socket_to_c.close()
        context.term()


def thread_video_handler():
    """
    线程2：处理视频流 (C -> B -> A)
    反向模式：C 主动连接 B 并推送视频
    """
    context = zmq.Context()
    
    # 等待 C 主动连接并推送视频 (PULL socket - B 接收)
    socket_from_c = context.socket(zmq.PULL)
    socket_from_c.bind(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_FOR_C_VIDEO}")
    
    # 向 A 推送视频流 (PUB socket)
    socket_to_a = context.socket(zmq.PUB)
    socket_to_a.bind(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_FOR_A_VIDEO}")
    
    print(f"[线程2-视频] 启动")
    print(f"[线程2-视频] 等待 C 连接并推送视频: *:{SERVER_B_PORT_FOR_C_VIDEO}")
    print(f"[线程2-视频] 向 A 发布视频: *:{SERVER_B_PORT_FOR_A_VIDEO}")
    
    try:
        while True:
            # 接收 C 推送的视频帧
            video_frame = socket_from_c.recv()
            print(f"[线程2 C→A] 收到视频帧，大小: {len(video_frame)} bytes")
            
            # 转发给 A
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
    反向连接模式：适用于 C 在 NAT 后面的情况
    """
    print("=" * 60)
    print("服务器 B 启动 - 反向连接模式")
    print("适用于 C 在 NAT 后面无法被直接访问的情况")
    print("=" * 60)
    
    # 启动线程1：命令处理
    command_thread = threading.Thread(target=thread_command_handler, daemon=True)
    command_thread.start()
    
    # 启动线程2：视频流处理
    video_thread = threading.Thread(target=thread_video_handler, daemon=True)
    video_thread.start()
    
    print("\n两个线程已启动，等待 C 连接...")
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
