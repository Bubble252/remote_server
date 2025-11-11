# A_real_video_target.py - 连接目标服务器版本
# 直接连接目标服务器（202.112.113.74），不需要 SSH 隧道
import time
import threading
from datetime import datetime
import pickle
import zmq
import cv2
import numpy as np

# --- 配置 ---
# 直接连接目标服务器（不需要 SSH 隧道）
SERVER_B_HOST = "202.112.113.74"  # 目标服务器公网地址
SERVER_B_PORT_COMMAND = 5555      # 发送控制命令
SERVER_B_PORT_VIDEO = 5557        # 接收视频流

# 控制命令配置
COMMAND_RATE_HZ = 50              # 控制命令发送频率
ENABLE_VIDEO_DISPLAY = True       # 是否显示视频窗口
# ------------

class TorchSerializer:
    @staticmethod
    def to_bytes(obj) -> bytes:
        return pickle.dumps(obj, protocol=pickle.HIGHEST_PROTOCOL)

    @staticmethod
    def from_bytes(data: bytes):
        return pickle.loads(data)


def thread_send_commands():
    """
    线程1：持续发送控制命令（欧拉角等）到 B
    """
    context = zmq.Context()
    socket = context.socket(zmq.PUSH)
    socket.connect(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_COMMAND}")
    
    print(f"[线程1-命令] 连接到 B 的命令端口: {SERVER_B_HOST}:{SERVER_B_PORT_COMMAND}")
    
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
                "throttle": round(50 + 30 * (0.5 + 0.5 * (roll / 360)), 2)
            }
            
            socket.send(TorchSerializer.to_bytes(command))
            
            # 控制发送频率
            time.sleep(1.0 / COMMAND_RATE_HZ)
            
    except KeyboardInterrupt:
        print("\n[线程1-命令] 控制命令发送线程已停止")
    finally:
        socket.close()
        context.term()


def thread_receive_video():
    """
    线程2：接收来自 B 的视频流并显示
    包含延迟监控功能
    """
    context = zmq.Context()
    socket = context.socket(zmq.SUB)
    socket.connect(f"tcp://{SERVER_B_HOST}:{SERVER_B_PORT_VIDEO}")
    socket.setsockopt_string(zmq.SUBSCRIBE, "")
    
    # 优化：降低接收缓冲，只保留最新帧
    socket.setsockopt(zmq.RCVHWM, 1)  # 接收高水位=1
    socket.setsockopt(zmq.CONFLATE, 1)  # 只保留最新消息
    
    print(f"[线程2-视频] 连接到 B 的视频端口: {SERVER_B_HOST}:{SERVER_B_PORT_VIDEO}")
    
    # 延迟统计
    latencies = []
    frame_count = 0
    
    try:
        while True:
            # 接收视频帧
            message = socket.recv()
            receive_time = time.time()
            
            try:
                data = TorchSerializer.from_bytes(message)
            except Exception as e:
                print(f"[线程2-视频] 反序列化失败: {e}")
                continue
            
            # 检查数据格式
            if not isinstance(data, dict):
                print(f"[线程2-视频] 数据格式错误，期望字典，得到: {type(data)}")
                continue
            
            # 提取图像数据
            image_bytes = data.get("image")
            if image_bytes is None:
                print(f"[线程2-视频] 数据中缺少 'image' 字段，可用字段: {list(data.keys())}")
                continue
            
            # 计算延迟
            capture_time = data.get("capture_time", data.get("timestamp", receive_time))
            latency_ms = (receive_time - capture_time) * 1000
            latencies.append(latency_ms)
            if len(latencies) > 100:
                latencies.pop(0)
            
            # 解码 JPEG 图像
            try:
                nparr = np.frombuffer(image_bytes, np.uint8)
                frame = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
                
                if frame is None:
                    print("[线程2-视频] 图像解码失败")
                    continue
                
            except Exception as e:
                print(f"[线程2-视频] 图像解码错误: {e}")
                continue
            
            # 在图像上显示延迟信息
            if len(latencies) > 0:
                avg_latency = sum(latencies) / len(latencies)
                min_latency = min(latencies)
                max_latency = max(latencies)
                
                # 添加半透明背景
                overlay = frame.copy()
                cv2.rectangle(overlay, (10, 10), (350, 120), (0, 0, 0), -1)
                cv2.addWeighted(overlay, 0.6, frame, 0.4, 0, frame)
                
                # 显示延迟信息
                cv2.putText(frame, f"Latency: {latency_ms:.1f} ms", (20, 35),
                           cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 0), 2)
                cv2.putText(frame, f"Avg: {avg_latency:.1f} ms", (20, 65),
                           cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 255), 2)
                cv2.putText(frame, f"Min/Max: {min_latency:.1f}/{max_latency:.1f} ms", (20, 95),
                           cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 0), 2)
            
            # 显示视频
            if ENABLE_VIDEO_DISPLAY:
                cv2.imshow("Video from B (Target Server)", frame)
                if cv2.waitKey(1) & 0xFF == ord('q'):
                    print("\n[线程2-视频] 用户按下 'q'，停止视频显示")
                    break
            
            frame_count += 1
            
            # 每30帧打印一次统计信息
            if frame_count % 30 == 0 and len(latencies) > 0:
                avg_latency = sum(latencies) / len(latencies)
                min_latency = min(latencies)
                max_latency = max(latencies)
                print(f"[视频统计] 帧数: {frame_count}, "
                      f"延迟 - 当前: {latency_ms:.1f}ms, "
                      f"平均: {avg_latency:.1f}ms, "
                      f"最小/最大: {min_latency:.1f}/{max_latency:.1f}ms")
                
    except KeyboardInterrupt:
        print("\n[线程2-视频] 视频接收线程已停止")
    finally:
        cv2.destroyAllWindows()
        socket.close()
        context.term()


def main():
    print("=" * 60)
    print("客户端 A 启动 - 连接目标服务器版本")
    print("=" * 60)
    print(f"目标服务器: {SERVER_B_HOST}")
    print(f"命令端口: {SERVER_B_PORT_COMMAND}")
    print(f"视频端口: {SERVER_B_PORT_VIDEO}")
    print(f"控制命令频率: {COMMAND_RATE_HZ} Hz")
    print("=" * 60)
    print("")
    print("⚠️  重要提示:")
    print("1. 确保目标服务器 B_reverse_whole.py 已启动")
    print("2. 确保防火墙允许端口 5555 和 5557")
    print("3. 不需要 SSH 隧道（直接连接）")
    print("=" * 60)
    print("")
    
    # 启动线程1：发送控制命令
    command_thread = threading.Thread(target=thread_send_commands, daemon=True)
    command_thread.start()
    
    # 启动线程2：接收视频流
    video_thread = threading.Thread(target=thread_receive_video, daemon=True)
    video_thread.start()
    
    print("两个线程已启动")
    print("按 Ctrl+C 停止客户端\n")
    
    try:
        # 保持主线程运行
        command_thread.join()
        video_thread.join()
    except KeyboardInterrupt:
        print("\n\n客户端 A 正在关闭...")
        print("客户端 A 已关闭。")


if __name__ == "__main__":
    main()
