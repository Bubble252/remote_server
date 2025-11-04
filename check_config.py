#!/usr/bin/env python3
# check_config.py - 检查配置和环境

import sys
import os

class Colors:
    GREEN = '\033[92m'
    YELLOW = '\033[93m'
    RED = '\033[91m'
    BLUE = '\033[94m'
    END = '\033[0m'
    BOLD = '\033[1m'

def print_header(text):
    print(f"\n{Colors.BOLD}{Colors.BLUE}{'='*60}{Colors.END}")
    print(f"{Colors.BOLD}{Colors.BLUE}{text:^60}{Colors.END}")
    print(f"{Colors.BOLD}{Colors.BLUE}{'='*60}{Colors.END}\n")

def print_success(text):
    print(f"{Colors.GREEN}✅ {text}{Colors.END}")

def print_error(text):
    print(f"{Colors.RED}❌ {text}{Colors.END}")

def print_warning(text):
    print(f"{Colors.YELLOW}⚠️  {text}{Colors.END}")

def print_info(text):
    print(f"{Colors.BLUE}ℹ️  {text}{Colors.END}")

def check_python_packages():
    """检查 Python 包"""
    print_header("检查 Python 依赖包")
    
    packages = {
        'zmq': 'pyzmq',
        'cv2': 'opencv-python',
        'numpy': 'numpy'
    }
    
    all_ok = True
    for module, package in packages.items():
        try:
            mod = __import__(module)
            version = getattr(mod, '__version__', '未知')
            print_success(f"{package:20} 已安装 (版本: {version})")
        except ImportError:
            print_error(f"{package:20} 未安装")
            print_info(f"    安装命令: pip install {package}")
            all_ok = False
    
    return all_ok

def check_camera():
    """检查摄像头"""
    print_header("检查摄像头")
    
    try:
        import cv2
        
        for camera_id in range(3):  # 尝试 0, 1, 2
            cap = cv2.VideoCapture(camera_id)
            if cap.isOpened():
                width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
                height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
                fps = cap.get(cv2.CAP_PROP_FPS)
                cap.release()
                print_success(f"摄像头 {camera_id} 可用 ({width}x{height} @ {fps} FPS)")
                return True
        
        print_error("未找到可用摄像头")
        print_info("    你可以使用视频文件代替摄像头")
        print_info("    修改 C_real_video.py 中的 CAMERA_ID = '你的视频.mp4'")
        return False
        
    except Exception as e:
        print_error(f"检查摄像头时出错: {e}")
        return False

def check_files():
    """检查必要文件"""
    print_header("检查项目文件")
    
    required_files = {
        'zmq_base.py': '基础工具类',
        'B.py': '中间件服务器',
        'A_real_video.py': '客户端（视频显示）',
        'C_real_video.py': '服务器（视频采集）',
        'upload_to_server.sh': '上传脚本',
        'connect.sh': 'SSH 连接脚本',
    }
    
    all_ok = True
    for file, desc in required_files.items():
        if os.path.exists(file):
            print_success(f"{file:25} 存在 - {desc}")
        else:
            print_error(f"{file:25} 缺失 - {desc}")
            all_ok = False
    
    return all_ok

def check_config_files():
    """检查配置"""
    print_header("检查配置文件")
    
    # 检查 A_real_video.py 配置
    try:
        with open('A_real_video.py', 'r') as f:
            content = f.read()
            if 'SERVER_B_HOST = "localhost"' in content:
                print_warning("A_real_video.py: SERVER_B_HOST 仍为 localhost")
                print_info("    需要修改为 B 服务器的实际 IP")
            else:
                print_success("A_real_video.py: SERVER_B_HOST 已配置")
    except:
        pass
    
    # 检查 SSH 密钥
    if os.path.exists('capri_yhx_2237'):
        print_success("SSH 密钥文件存在: capri_yhx_2237")
        # 检查权限
        import stat
        mode = os.stat('capri_yhx_2237').st_mode
        if stat.S_IMODE(mode) == 0o600:
            print_success("SSH 密钥权限正确 (600)")
        else:
            print_warning(f"SSH 密钥权限不正确: {oct(stat.S_IMODE(mode))}")
            print_info("    运行: chmod 600 capri_yhx_2237")
    else:
        print_error("SSH 密钥文件不存在: capri_yhx_2237")

def check_network():
    """检查网络"""
    print_header("检查网络配置")
    
    try:
        import socket
        
        # 获取本地 IP
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        try:
            s.connect(('8.8.8.8', 80))
            local_ip = s.getsockname()[0]
            print_success(f"本地 IP: {local_ip}")
            print_info("    这是 C 服务器的地址，需要配置到 B.py 的 SERVER_C_HOST")
        except:
            print_warning("无法获取本地 IP")
        finally:
            s.close()
        
        # 检查端口是否被占用
        ports = [5555, 5556, 5557, 5558]
        for port in ports:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(1)
            result = sock.connect_ex(('localhost', port))
            if result == 0:
                print_warning(f"端口 {port} 已被占用")
            else:
                print_success(f"端口 {port} 可用")
            sock.close()
            
    except Exception as e:
        print_error(f"网络检查出错: {e}")

def print_next_steps():
    """打印下一步操作"""
    print_header("下一步操作")
    
    print(f"{Colors.BOLD}准备工作：{Colors.END}")
    print("1. 确保所有依赖已安装")
    print("2. 确保摄像头可用（或准备视频文件）")
    print("3. 确保网络连通\n")
    
    print(f"{Colors.BOLD}部署 B 到服务器：{Colors.END}")
    print("1. ./upload_to_server.sh")
    print("2. ./connect.sh")
    print("3. 在服务器上: pip3 install pyzmq")
    print("4. 修改 B.py 中的 SERVER_C_HOST 为你的本地 IP")
    print("5. screen -S zmq_b && python3 B.py\n")
    
    print(f"{Colors.BOLD}本地运行：{Colors.END}")
    print("1. 修改 A_real_video.py 中的 SERVER_B_HOST 为服务器 IP")
    print("2. 终端 1: python C_real_video.py")
    print("3. 终端 2: python A_real_video.py\n")
    
    print(f"{Colors.BOLD}测试顺序：{Colors.END}")
    print("C → B → A\n")

def main():
    print_header("配置和环境检查工具")
    
    results = {
        '依赖包': check_python_packages(),
        '摄像头': check_camera(),
        '项目文件': check_files(),
    }
    
    check_config_files()
    check_network()
    
    print_header("检查结果总结")
    
    for item, result in results.items():
        if result:
            print_success(f"{item}: 通过")
        else:
            print_error(f"{item}: 失败")
    
    all_passed = all(results.values())
    
    if all_passed:
        print(f"\n{Colors.GREEN}{Colors.BOLD}✅ 所有检查通过！可以开始部署{Colors.END}\n")
    else:
        print(f"\n{Colors.YELLOW}{Colors.BOLD}⚠️  部分检查未通过，请先解决问题{Colors.END}\n")
    
    print_next_steps()
    
    return 0 if all_passed else 1

if __name__ == "__main__":
    sys.exit(main())
