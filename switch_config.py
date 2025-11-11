#!/usr/bin/env python3
# 快速配置切换工具
"""
使用方法:
  python switch_config.py high      # 高质量模式
  python switch_config.py balanced  # 平衡模式
  python switch_config.py fast      # 低延迟模式
  python switch_config.py ultra     # 极速模式
"""

import sys
import re

CONFIGS = {
    "high": {
        "width": 640,
        "height": 480,
        "fps": 30,
        "quality": 80,
        "desc": "高质量 (预期延迟: 80-150ms)"
    },
    "balanced": {
        "width": 480,
        "height": 360,
        "fps": 30,
        "quality": 70,
        "desc": "平衡模式 (预期延迟: 60-110ms)"
    },
    "fast": {
        "width": 480,
        "height": 360,
        "fps": 25,
        "quality": 60,
        "desc": "低延迟 (预期延迟: 50-100ms)"
    },
    "ultra": {
        "width": 320,
        "height": 240,
        "fps": 25,
        "quality": 50,
        "desc": "极速模式 (预期延迟: 40-80ms)"
    }
}

def update_config_file(filename, config):
    """更新配置文件中的参数"""
    with open(filename, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # 替换分辨率
    content = re.sub(
        r'VIDEO_WIDTH = \d+',
        f'VIDEO_WIDTH = {config["width"]}',
        content
    )
    content = re.sub(
        r'VIDEO_HEIGHT = \d+',
        f'VIDEO_HEIGHT = {config["height"]}',
        content
    )
    
    # 替换帧率
    content = re.sub(
        r'VIDEO_FPS = \d+',
        f'VIDEO_FPS = {config["fps"]}',
        content
    )
    
    # 替换质量
    content = re.sub(
        r'JPEG_QUALITY = \d+',
        f'JPEG_QUALITY = {config["quality"]}',
        content
    )
    
    with open(filename, 'w', encoding='utf-8') as f:
        f.write(content)
    
    print(f"✅ 已更新 {filename}")

def main():
    if len(sys.argv) != 2 or sys.argv[1] not in CONFIGS:
        print("使用方法:")
        print("  python switch_config.py <模式>")
        print("\n可用模式:")
        for mode, cfg in CONFIGS.items():
            print(f"  {mode:10s} - {cfg['desc']}")
        sys.exit(1)
    
    mode = sys.argv[1]
    config = CONFIGS[mode]
    
    print("=" * 60)
    print(f"切换到: {config['desc']}")
    print("=" * 60)
    print(f"分辨率: {config['width']}x{config['height']}")
    print(f"帧率: {config['fps']} FPS")
    print(f"JPEG质量: {config['quality']}")
    print("=" * 60)
    
    # 更新C的配置
    try:
        update_config_file('C_real_video_reverse.py', config)
        print("\n✅ 配置已更新！")
        print("\n下一步:")
        print("  1. 重启 C: python C_real_video_reverse.py")
        print("  2. 观察延迟变化")
    except FileNotFoundError:
        print("❌ 错误: 找不到 C_real_video_reverse.py")
        print("   请在项目目录下运行此脚本")
        sys.exit(1)

if __name__ == "__main__":
    main()
