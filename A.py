# A.py
import time
from datetime import datetime
from zmq_base import BaseInferenceClient

# --- 配置 ---
# B 的 IP 地址和端口
SERVER_B_HOST = "localhost"  # 如果B在另一台电脑，请替换为B的IP地址
SERVER_B_PORT = 5555
# ------------

def run_client_a():
    """
    运行客户端A，每秒向服务器B发送数据并等待响应。
    """
    client = BaseInferenceClient(host=SERVER_B_HOST, port=SERVER_B_PORT)
    print(f"客户端 A 启动，将连接到服务器 B ({SERVER_B_HOST}:{SERVER_B_PORT})")

    try:
        # 检查服务器是否在线
        if not client.ping():
            print("无法连接到服务器 B。请确保服务器 B 已启动。")
            return

        print("成功连接到服务器 B。开始发送数据...")
        
        while True:
            # 准备要发送的数据
            current_time = datetime.now().isoformat()
            data_to_send = {
                "source": "Client A",
                "timestamp": current_time,
                "payload": f"来自A的数据，时间: {current_time}"
            }
            
            print(f"\n[A -> B] 发送: {data_to_send}")

            # 调用B的 'process_data' 端点，并等待B的回复
            # 这个调用会阻塞，直到B收到C的回复并将其转发回来
            response = client.call_endpoint("process_data", data=data_to_send)

            print(f"[B -> A] 收到回复: {response}")
            
            # 等待1秒
            time.sleep(1)

    except KeyboardInterrupt:
        print("\n客户端 A 正在关闭...")
    except Exception as e:
        print(f"发生错误: {e}")
    finally:
        print("客户端 A 已关闭。")


if __name__ == "__main__":
    run_client_a()