# C_real_video_reverse_target.py - 连接目标服务器版本
# 反向连接：C 主动连接目标服务器 B（202.112.113.74）
import time
import threading
from datetime import datetime
import pickle
import zmq
import cv2
import numpy as np

# --- 配置 ---
# 目标服务器的地址（C 需要主动连接）
SERVER_B_HOST = "202.112.113.74"  # 目标服务器公网地址
SERVER_B_PORT_COMMAND = 5556      # 连接到 B 接收控制命令
SERVER_B_PORT_VIDEO = 5558        # 连接到 B 推送视频流和数据

# 摄像头配置
CAMERA_ID = 0           # 默认摄像头，可以改为视频文件路径
VIDEO_FPS = 30          # 目标帧率
VIDEO_WIDTH = 640       # 视频宽度
VIDEO_HEIGHT = 480      # 视频高度
JPEG_QUALITY = 65       # JPEG 压缩质量 (1-100)，降低以减少延迟

# 机器人数据配置（示例）
STATE_DIM = 13          # 状态维度
ACTION_DIM = 13         # 动作维度
# ------------

class TorchSerializer:
    @staticmethod
    def to_bytes(obj) -> bytes:
        return pickle.dumps(obj, protocol=pickle.HIGHEST_PROTOCOL)

    @staticmethod
    def from_bytes(data: bytes):
        return pickle.loads(data)


# 全局状态：存储最新的控制命令
latest_command = {
    "euler_angles": {"roll": 0, "pitch": 0, "yaw": 0},
    "throttle": 0,
    "timestamp": time.time()
}
command_lock = threading.Lock()


def thread_receive_commands():
    """
    线程1：接收来自 B 的控制命令
    反向模式：C 主动连接到 B
    """
    context = zmq.Context()
    
    # 主动连接到 B（PULL socket - 拉取命令）
    socket = context.socket(zmq.PULL)
    socket.connect(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_COMMAND}")
    
    print(f"[命令线程] 已连接到 B: {SERVER_B_HOST}:{SERVER_B_PORT_COMMAND}")
    print(f"[命令线程] 等待接收控制命令...")
    
    try:
        while True:
            # 接收命令
            message = socket.recv()
            command = TorchSerializer.from_bytes(message)
            
            # 更新全局状态
            with command_lock:
                latest_command.update(command)
                latest_command["timestamp"] = time.time()
            
            print(f"[命令线程] 收到控制命令: {command}")
            
    except KeyboardInterrupt:
        print("\n[命令线程] 控制命令接收线程已停止")
    finally:
        socket.close()
        context.term()


def generate_robot_state():
    """
    生成机器人状态数据（示例）
    实际使用时，这里应该从真实的机器人获取状态
    
    Returns:
        numpy.ndarray: 状态向量 (STATE_DIM,)
    """
    with command_lock:
        euler = latest_command.get("euler_angles", {"roll": 0, "pitch": 0, "yaw": 0})
        throttle = latest_command.get("throttle", 0)
    
    # 示例：构建13维状态向量
    # 实际应用中，这里应该是真实的机器人关节角度、位置等
    state = np.array([
        euler["roll"] / 360.0,      # 归一化的roll
        euler["pitch"] / 360.0,     # 归一化的pitch
        euler["yaw"] / 360.0,       # 归一化的yaw
        throttle / 100.0,           # 归一化的throttle
        0.0, 0.0, 0.0,              # 额外的状态维度（根据实际情况填充）
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0
    ], dtype=np.float32)
    
    return state


def generate_robot_action():
    """
    生成机器人动作数据（示例）
    实际使用时，这里应该从真实的机器人执行器获取动作
    
    Returns:
        numpy.ndarray: 动作向量 (ACTION_DIM,)
    """
    # 示例：构建13维动作向量
    # 实际应用中，这里应该是真实的机器人关节目标位置、力矩等
    with command_lock:
        euler = latest_command.get("euler_angles", {"roll": 0, "pitch": 0, "yaw": 0})
        throttle = latest_command.get("throttle", 0)
    
    action = np.array([
        euler["roll"] / 360.0,
        euler["pitch"] / 360.0,
        euler["yaw"] / 360.0,
        throttle / 100.0,
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0
    ], dtype=np.float32)
    
    return action


def thread_capture_and_send():
    """
    线程2：采集摄像头视频和机器人数据，发送到 B
    反向模式：C 主动连接到 B 并推送数据
    """
    # 打开摄像头
    cap = cv2.VideoCapture(CAMERA_ID)
    if not cap.isOpened():
        print(f"❌ 错误: 无法打开摄像头 {CAMERA_ID}")
        return
    
    # 设置摄像头参数
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, VIDEO_WIDTH)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, VIDEO_HEIGHT)
    cap.set(cv2.CAP_PROP_FPS, VIDEO_FPS)
    
    actual_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    actual_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    actual_fps = cap.get(cv2.CAP_PROP_FPS)
    
    print(f"[视频线程] 摄像头已打开")
    print(f"[视频线程] 分辨率: {actual_width}x{actual_height}")
    print(f"[视频线程] 帧率: {actual_fps} FPS")
    print(f"[视频线程] JPEG 质量: {JPEG_QUALITY}")
    
    # ZMQ 连接
    context = zmq.Context()
    
    # 主动连接到 B（PUSH socket - 推送数据）
    socket = context.socket(zmq.PUSH)
    socket.connect(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_VIDEO}")
    
    # 优化：降低发送缓冲，避免积压
    socket.setsockopt(zmq.SNDHWM, 1)  # 发送高水位=1
    socket.setsockopt(zmq.LINGER, 0)  # 关闭时不等待
    
    print(f"[视频线程] 已连接到 B: {SERVER_B_HOST}:{SERVER_B_PORT_VIDEO}")
    print(f"[视频线程] 开始采集和发送数据...")
    
    frame_interval = 1.0 / VIDEO_FPS
    frame_count = 0
    
    try:
        while True:
            loop_start = time.time()
            
            # 读取摄像头帧
            ret, frame = cap.read()
            if not ret:
                print("[视频线程] 无法读取摄像头帧")
                time.sleep(0.1)
                continue
            
            capture_time = time.time()
            
            # JPEG 编码
            encode_param = [int(cv2.IMWRITE_JPEG_QUALITY), JPEG_QUALITY]
            result, encoded_frame = cv2.imencode('.jpg', frame, encode_param)
            
            if not result:
                print("[视频线程] 图像编码失败")
                continue
            
            frame_bytes = encoded_frame.tobytes()
            
            # 获取机器人状态和动作
            state = generate_robot_state()
            action = generate_robot_action()
            
            # 准备发送的数据（包含视频和机器人数据）
            data = {
                "image": frame_bytes,
                "encoding": "jpeg",
                "resolution": f"{actual_width}x{actual_height}",
                "timestamp": capture_time,
                "capture_time": capture_time,
                "frame_count": frame_count,
                "state": state.tolist(),              # 转换为列表以便JSON序列化
                "action": action.tolist(),            # 转换为列表以便JSON序列化
                "observation.state": state.tolist(),  # LeRobot格式（备用字段名）
                "episode_end": False,                 # episode结束标志
            }
            
            # 发送数据
            try:
                socket.send(TorchSerializer.to_bytes(data), zmq.NOBLOCK)
            except zmq.Again:
                print("[视频线程] ⚠️ 发送缓冲区满，跳过此帧")
            
            frame_count += 1
            
            # 每30帧打印一次统计
            if frame_count % 30 == 0:
                data_size = len(frame_bytes)
                print(f"[视频线程] 已发送 {frame_count} 帧，"
                      f"最新帧大小: {data_size/1024:.1f} KB，"
                      f"状态维度: {len(state)}，动作维度: {len(action)}")
            
            # 控制帧率
            elapsed = time.time() - loop_start
            sleep_time = frame_interval - elapsed
            if sleep_time > 0:
                time.sleep(sleep_time)
                
    except KeyboardInterrupt:
        print("\n[视频线程] 视频采集和发送线程已停止")
    finally:
        cap.release()
        socket.close()
        context.term()


def main():
    print("=" * 60)
    print("客户端 C 启动 - 反向连接目标服务器版本")
    print("=" * 60)
    print(f"目标服务器: {SERVER_B_HOST}")
    print(f"命令端口: {SERVER_B_PORT_COMMAND}")
    print(f"数据端口: {SERVER_B_PORT_VIDEO}")
    print(f"摄像头ID: {CAMERA_ID}")
    print(f"视频配置: {VIDEO_WIDTH}x{VIDEO_HEIGHT} @ {VIDEO_FPS} FPS")
    print(f"JPEG质量: {JPEG_QUALITY}")
    print(f"状态维度: {STATE_DIM}, 动作维度: {ACTION_DIM}")
    print("=" * 60)
    print("")
    print("⚠️  重要提示:")
    print("1. 确保目标服务器 B_reverse_whole.py 已启动")
    print("2. 确保防火墙允许端口 5556 和 5558")
    print("3. 不需要 SSH 隧道（直接连接）")
    print("4. 数据将被保存为 LeRobot 格式")
    print("=" * 60)
    print("")
    
    # 启动线程1：接收控制命令
    command_thread = threading.Thread(target=thread_receive_commands, daemon=True)
    command_thread.start()
    
    # 启动线程2：采集和发送视频+数据
    video_thread = threading.Thread(target=thread_capture_and_send, daemon=True)
    video_thread.start()
    
    print("两个线程已启动")
    print("按 Ctrl+C 停止客户端\n")
    
    try:
        # 保持主线程运行
        command_thread.join()
        video_thread.join()
    except KeyboardInterrupt:
        print("\n\n客户端 C 正在关闭...")
        print("客户端 C 已关闭。")


if __name__ == "__main__":
    main()
