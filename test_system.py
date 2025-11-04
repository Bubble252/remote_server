#!/usr/bin/env python3
# test_system.py - 自动化系统测试脚本
import subprocess
import time
import sys
import signal
import os

class Colors:
    """终端颜色"""
    GREEN = '\033[92m'
    YELLOW = '\033[93m'
    RED = '\033[91m'
    BLUE = '\033[94m'
    END = '\033[0m'
    BOLD = '\033[1m'

class SystemTester:
    def __init__(self):
        self.processes = []
        self.test_duration = 30  # 测试持续时间（秒）
    
    def print_header(self, text):
        """打印标题"""
        print(f"\n{Colors.BOLD}{Colors.BLUE}{'='*60}{Colors.END}")
        print(f"{Colors.BOLD}{Colors.BLUE}{text:^60}{Colors.END}")
        print(f"{Colors.BOLD}{Colors.BLUE}{'='*60}{Colors.END}\n")
    
    def print_success(self, text):
        """打印成功信息"""
        print(f"{Colors.GREEN}✅ {text}{Colors.END}")
    
    def print_error(self, text):
        """打印错误信息"""
        print(f"{Colors.RED}❌ {text}{Colors.END}")
    
    def print_info(self, text):
        """打印信息"""
        print(f"{Colors.YELLOW}ℹ️  {text}{Colors.END}")
    
    def check_dependencies(self):
        """检查依赖"""
        self.print_header("检查依赖")
        
        # 检查文件
        required_files = ['zmq_base.py', 'A_new.py', 'B.py', 'C_new.py']
        for file in required_files:
            if os.path.exists(file):
                self.print_success(f"文件 {file} 存在")
            else:
                self.print_error(f"文件 {file} 不存在")
                return False
        
        # 检查 Python 包
        try:
            import zmq
            self.print_success(f"pyzmq 已安装 (版本: {zmq.zmq_version()})")
        except ImportError:
            self.print_error("pyzmq 未安装，请运行: pip install pyzmq")
            return False
        
        try:
            import numpy
            self.print_success(f"numpy 已安装 (版本: {numpy.__version__})")
        except ImportError:
            self.print_info("numpy 未安装（可选），视频功能可能受限")
        
        return True
    
    def start_process(self, name, command):
        """启动进程"""
        self.print_info(f"启动 {name}...")
        try:
            process = subprocess.Popen(
                [sys.executable, command],
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
                bufsize=1
            )
            self.processes.append((name, process))
            time.sleep(1)  # 等待进程启动
            
            # 检查进程是否正常启动
            if process.poll() is None:
                self.print_success(f"{name} 启动成功 (PID: {process.pid})")
                return True
            else:
                self.print_error(f"{name} 启动失败")
                return False
        except Exception as e:
            self.print_error(f"启动 {name} 时出错: {e}")
            return False
    
    def stop_all_processes(self):
        """停止所有进程"""
        self.print_header("停止所有进程")
        for name, process in self.processes:
            if process.poll() is None:
                self.print_info(f"停止 {name}...")
                process.send_signal(signal.SIGINT)
                try:
                    process.wait(timeout=5)
                    self.print_success(f"{name} 已停止")
                except subprocess.TimeoutExpired:
                    self.print_error(f"{name} 停止超时，强制终止")
                    process.kill()
        self.processes = []
    
    def run_test(self):
        """运行完整测试"""
        self.print_header("双线程架构自动化测试")
        
        # 1. 检查依赖
        if not self.check_dependencies():
            self.print_error("依赖检查失败，测试中止")
            return False
        
        # 2. 启动组件
        self.print_header("启动系统组件")
        
        # 按顺序启动
        if not self.start_process("服务器 C", "C_new.py"):
            self.stop_all_processes()
            return False
        
        time.sleep(1)
        
        if not self.start_process("中间件 B", "B.py"):
            self.stop_all_processes()
            return False
        
        time.sleep(1)
        
        if not self.start_process("客户端 A", "A_new.py"):
            self.stop_all_processes()
            return False
        
        # 3. 运行测试
        self.print_header(f"系统运行测试 ({self.test_duration}秒)")
        self.print_info("观察系统输出，检查数据流是否正常...")
        
        try:
            for i in range(self.test_duration):
                time.sleep(1)
                # 检查所有进程是否还在运行
                all_running = True
                for name, process in self.processes:
                    if process.poll() is not None:
                        self.print_error(f"{name} 意外退出")
                        all_running = False
                
                if not all_running:
                    self.print_error("有进程意外退出，测试失败")
                    self.stop_all_processes()
                    return False
                
                # 进度显示
                if (i + 1) % 5 == 0:
                    self.print_info(f"测试进行中... {i+1}/{self.test_duration}秒")
        
        except KeyboardInterrupt:
            self.print_info("测试被用户中断")
        
        # 4. 停止所有进程
        self.stop_all_processes()
        
        # 5. 测试结果
        self.print_header("测试总结")
        self.print_success("所有组件成功启动并运行")
        self.print_success("系统在测试期间保持稳定")
        self.print_info("详细性能数据请查看各组件的控制台输出")
        
        print("\n" + Colors.BOLD + "测试建议：" + Colors.END)
        print("1. 手动运行各组件以查看详细输出")
        print("2. 使用 'python C_new.py'、'python B.py'、'python A_new.py' 分别在三个终端运行")
        print("3. 观察命令频率（应为 ~50Hz）和视频帧率（应为 ~30 FPS）")
        print("4. 检查延迟是否在可接受范围内（< 5ms）\n")
        
        return True


def main():
    """主函数"""
    tester = SystemTester()
    
    try:
        success = tester.run_test()
        sys.exit(0 if success else 1)
    except KeyboardInterrupt:
        print(f"\n{Colors.YELLOW}测试被中断{Colors.END}")
        tester.stop_all_processes()
        sys.exit(1)
    except Exception as e:
        print(f"\n{Colors.RED}测试出错: {e}{Colors.END}")
        tester.stop_all_processes()
        sys.exit(1)


if __name__ == "__main__":
    main()
