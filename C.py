# C.py
from datetime import datetime
from zmq_base import BaseInferenceServer

# --- 配置 ---
# C 监听的 IP 和端口，供 B 来连接
SERVER_C_HOST = "0.0.0.0"  # 监听所有网络接口
SERVER_C_PORT = 5556
# ------------

def handle_data_from_b(data: dict) -> dict:
    """
    这是C服务器上的处理函数。
    当B发送数据过来时，这个函数会被调用。
    """
    print(f"[B -> C] 收到数据: {data}")
    
    # 准备回复给B的数据
    response = {
        "status": "ok",
        "message": "数据已收到并处理",
        "source": "Server C",
        "received_at": datetime.now().isoformat()
    }
    
    print(f"[C -> B] 发送回复: {response}")
    return response

def run_server_c():
    """
    运行服务器C，监听来自B的请求。
    """
    server = BaseInferenceServer(host=SERVER_C_HOST, port=SERVER_C_PORT)
    
    # 注册一个名为 'forward_data' 的端点
    # B 将会调用这个端点
    server.register_endpoint("forward_data", handle_data_from_b)
    
    print(f"服务器 C 启动，监听在 tcp://{SERVER_C_HOST}:{SERVER_C_PORT}")
    server.run()
    print("服务器 C 已关闭。")


if __name__ == "__main__":
    run_server_c()