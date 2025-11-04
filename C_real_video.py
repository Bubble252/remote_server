# C_real_video.py - 真实视频流服务器
import time
import threading
from datetime import datetime
from zmq_base import TorchSerializer
import zmq
import cv2
import numpy as np

# --- 配置 ---
SERVER_C_HOST = "0.0.0.0"
SERVER_C_PORT_COMMAND = 5556  # 接收来自B的控制命令
SERVER_C_PORT_VIDEO = 5558    # 发送视频流给B

# 摄像头配置
CAMERA_ID = 0  # 默认摄像头，可以改为视频文件路径
VIDEO_FPS = 30  # 目标帧率
VIDEO_WIDTH = 640  # 视频宽度（降低以减少带宽）
VIDEO_HEIGHT = 480  # 视频高度
JPEG_QUALITY = 80  # JPEG 压缩质量 (1-100)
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
            
            if 'euler_angles' in command:
                print(f"\n[线程1 B→C] 收到命令: 欧拉角({command['euler_angles']['roll']:.2f}, "
                      f"{command['euler_angles']['pitch']:.2f}, {command['euler_angles']['yaw']:.2f})")
            else:
                print(f"\n[线程1 B→C] 收到命令: {command}")
            
            # 这里可以根据命令控制无人机、机器人等
            # simulate_drone_control(command)
            
    except KeyboardInterrupt:
        pass
    finally:
        socket.close()
        context.term()


def thread_send_video():
    """
    线程2：采集并发送真实视频流给 B
    """
    context = zmq.Context()
    socket = context.socket(zmq.PUB)
    socket.bind(f"tcp://{SERVER_C_HOST}:{SERVER_C_PORT_VIDEO}")
    
    print(f"[线程2-视频] 发布视频流: {SERVER_C_PORT_VIDEO}")
    
    # 等待订阅者连接
    time.sleep(0.5)
    
    # 打开摄像头
    print(f"[线程2-视频] 正在打开摄像头 {CAMERA_ID}...")
    cap = cv2.VideoCapture(CAMERA_ID)
    
    if not cap.isOpened():
        print(f"[线程2-视频] ❌ 无法打开摄像头 {CAMERA_ID}")
        print("[线程2-视频] 尝试使用测试图像...")
        use_camera = False
    else:
        # 设置摄像头参数
        cap.set(cv2.CAP_PROP_FRAME_WIDTH, VIDEO_WIDTH)
        cap.set(cv2.CAP_PROP_FRAME_HEIGHT, VIDEO_HEIGHT)
        cap.set(cv2.CAP_PROP_FPS, VIDEO_FPS)
        
        actual_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
        actual_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
        actual_fps = cap.get(cv2.CAP_PROP_FPS)
        
        print(f"[线程2-视频] ✅ 摄像头已打开")
        print(f"[线程2-视频] 分辨率: {actual_width}x{actual_height}, FPS: {actual_fps}")
        use_camera = True
    
    frame_number = 0
    encode_params = [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY]
    
    try:
        while True:
            start_time = time.time()
            
            if use_camera:
                # 从摄像头读取帧
                ret, frame = cap.read()
                
                if not ret:
                    print("[线程2-视频] ⚠️ 读取帧失败，跳过")
                    time.sleep(0.033)
                    continue
            else:
                # 生成测试图像
                frame = np.random.randint(0, 255, (VIDEO_HEIGHT, VIDEO_WIDTH, 3), dtype=np.uint8)
                cv2.putText(frame, f"Test Frame {frame_number}", (50, 50),
                           cv2.FONT_HERSHEY_SIMPLEX, 1, (255, 255, 255), 2)
            
            frame_number += 1
            
            # 添加 OSD（在屏幕上显示信息）
            with command_lock:
                euler = latest_command.get("euler_angles", {})
                throttle = latest_command.get("throttle", 0)
            
            # 绘制 OSD
            osd_text = f"Frame: {frame_number} | Roll: {euler.get('roll', 0):.1f} Pitch: {euler.get('pitch', 0):.1f} Yaw: {euler.get('yaw', 0):.1f}"
            cv2.putText(frame, osd_text, (10, 30),
                       cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 0), 1)
            cv2.putText(frame, f"Throttle: {throttle}", (10, 60),
                       cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 0), 1)
            
            # 压缩为 JPEG
            _, encoded = cv2.imencode('.jpg', frame, encode_params)
            compressed_data = encoded.tobytes()
            
            # 准备视频帧数据
            frame_data = {
                "type": "video_frame",
                "frame_number": frame_number,
                "timestamp": datetime.now().isoformat(),
                "resolution": f"{frame.shape[1]}x{frame.shape[0]}",
                "encoding": "jpeg",
                "image": compressed_data,
                "osd": {
                    "euler": euler,
                    "throttle": throttle
                }
            }
            
            # 发送视频帧
            socket.send(TorchSerializer.to_bytes(frame_data))
            
            if frame_number % 30 == 0:
                print(f"[线程2 C→B] 发送视频帧 #{frame_number}, 大小: {len(compressed_data)/1024:.1f} KB")
            
            # 控制帧率
            elapsed = time.time() - start_time
            sleep_time = max(0, 1.0/VIDEO_FPS - elapsed)
            if sleep_time > 0:
                time.sleep(sleep_time)
            
    except KeyboardInterrupt:
        pass
    finally:
        if use_camera:
            cap.release()
        socket.close()
        context.term()
        print("[线程2-视频] 摄像头已释放")


def run_server_c():
    """
    主函数：启动双线程服务器
    """
    print("=" * 60)
    print("服务器 C 启动 - 真实视频流模式")
    print("=" * 60)
    print("线程1: 接收控制命令")
    print("线程2: 采集并发送真实视频流")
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
