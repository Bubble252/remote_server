#!/usr/bin/env python3
"""
LeRobot数据集查看工具
用于快速查看和验证保存的数据集
"""

import argparse
from pathlib import Path
import json
import pandas as pd

def show_dataset_info(data_root: str, repo_id: str):
    """显示数据集基本信息"""
    dataset_path = Path(data_root) / repo_id
    
    if not dataset_path.exists():
        print(f"❌ 数据集不存在: {dataset_path}")
        return
    
    print("=" * 60)
    print(f"📦 LeRobot数据集信息")
    print("=" * 60)
    print(f"路径: {dataset_path}")
    print()
    
    # 读取info.json
    info_file = dataset_path / "meta" / "info.json"
    if info_file.exists():
        with open(info_file, 'r') as f:
            info = json.load(f)
        
        print("📊 基本信息:")
        print(f"  - 机器人类型: {info.get('robot_type', 'N/A')}")
        print(f"  - 总episode数: {info.get('total_episodes', 0)}")
        print(f"  - 总帧数: {info.get('total_frames', 0)}")
        print(f"  - FPS: {info.get('fps', 30)}")
        print(f"  - Chunk数量: {info.get('total_chunks', 0)}")
        print()
        
        print("🎬 特征信息:")
        features = info.get('features', {})
        for name, feat in features.items():
            print(f"  {name}:")
            print(f"    - 类型: {feat.get('dtype', 'N/A')}")
            print(f"    - 形状: {feat.get('shape', 'N/A')}")
    
    # 读取stats.json
    stats_file = dataset_path / "meta" / "stats.json"
    if stats_file.exists():
        with open(stats_file, 'r') as f:
            stats = json.load(f)
        
        print()
        print("📈 统计信息:")
        for name, stat in stats.items():
            print(f"  {name}:")
            if isinstance(stat, dict):
                print(f"    - 均值范围: [{min(stat.get('mean', [])):.3f}, {max(stat.get('mean', [])):.3f}]")
                print(f"    - 标准差范围: [{min(stat.get('std', [])):.3f}, {max(stat.get('std', [])):.3f}]")
    
    # 统计文件大小
    print()
    print("💾 存储空间:")
    
    videos_path = dataset_path / "videos"
    if videos_path.exists():
        video_size = sum(f.stat().st_size for f in videos_path.rglob("*.mp4"))
        print(f"  - 视频文件: {video_size / 1024 / 1024:.2f} MB")
    
    data_path = dataset_path / "data"
    if data_path.exists():
        data_size = sum(f.stat().st_size for f in data_path.rglob("*.parquet"))
        print(f"  - 数据文件: {data_size / 1024:.2f} KB")
    
    meta_path = dataset_path / "meta"
    if meta_path.exists():
        meta_size = sum(f.stat().st_size for f in meta_path.rglob("*.json"))
        print(f"  - 元数据文件: {meta_size / 1024:.2f} KB")
    
    total_size = (video_size if videos_path.exists() else 0) + \
                 (data_size if data_path.exists() else 0) + \
                 (meta_size if meta_path.exists() else 0)
    print(f"  - 总大小: {total_size / 1024 / 1024:.2f} MB")
    print()


def show_episode_data(data_root: str, repo_id: str, episode_idx: int):
    """显示单个episode的详细数据"""
    dataset_path = Path(data_root) / repo_id
    
    print("=" * 60)
    print(f"📋 Episode {episode_idx} 详细信息")
    print("=" * 60)
    
    # 查找episode的parquet文件
    data_path = dataset_path / "data"
    state_files = list(data_path.rglob(f"observation_state_episode_{episode_idx:06d}.parquet"))
    action_files = list(data_path.rglob(f"action_episode_{episode_idx:06d}.parquet"))
    
    if not state_files:
        print(f"❌ 找不到Episode {episode_idx}的数据")
        return
    
    # 读取状态数据
    state_df = pd.read_parquet(state_files[0])
    print(f"\n📊 状态数据 (observation.state):")
    print(f"  文件: {state_files[0].name}")
    print(f"  形状: {state_df.shape} (帧数×维度)")
    print(f"  前5帧:")
    print(state_df.head().to_string(index=True))
    
    # 读取动作数据
    if action_files:
        action_df = pd.read_parquet(action_files[0])
        print(f"\n🎮 动作数据 (action):")
        print(f"  文件: {action_files[0].name}")
        print(f"  形状: {action_df.shape} (帧数×维度)")
        print(f"  前5帧:")
        print(action_df.head().to_string(index=True))
    
    # 显示统计信息
    print(f"\n📈 状态统计:")
    print(state_df.describe().to_string())
    
    # 查找视频文件
    video_path = dataset_path / "videos"
    video_files = list(video_path.rglob(f"*episode_{episode_idx:06d}.mp4"))
    if video_files:
        video_size = video_files[0].stat().st_size
        print(f"\n🎬 视频信息:")
        print(f"  文件: {video_files[0].name}")
        print(f"  大小: {video_size / 1024:.2f} KB")
        
        # 尝试读取视频帧数
        try:
            import cv2
            cap = cv2.VideoCapture(str(video_files[0]))
            frame_count = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
            fps = cap.get(cv2.CAP_PROP_FPS)
            width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
            height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
            cap.release()
            
            print(f"  分辨率: {width}x{height}")
            print(f"  帧数: {frame_count}")
            print(f"  FPS: {fps:.1f}")
            print(f"  时长: {frame_count / fps:.2f} 秒")
        except:
            print("  (无法读取视频详情)")
    
    print()


def list_episodes(data_root: str, repo_id: str):
    """列出所有episode"""
    dataset_path = Path(data_root) / repo_id
    data_path = dataset_path / "data"
    
    if not data_path.exists():
        print(f"❌ 数据目录不存在: {data_path}")
        return
    
    # 查找所有episode文件
    state_files = sorted(data_path.rglob("observation_state_episode_*.parquet"))
    
    print("=" * 60)
    print(f"📑 Episodes列表")
    print("=" * 60)
    print(f"总共 {len(state_files)} 个episodes\n")
    
    for i, file in enumerate(state_files):
        # 提取episode编号
        episode_idx = int(file.stem.split('_')[-1])
        
        # 读取帧数
        df = pd.read_parquet(file)
        frame_count = len(df)
        
        # 查找对应视频
        video_path = dataset_path / "videos"
        video_files = list(video_path.rglob(f"*episode_{episode_idx:06d}.mp4"))
        video_size = video_files[0].stat().st_size / 1024 if video_files else 0
        
        print(f"Episode {episode_idx:3d}: {frame_count:5d}帧, 视频大小: {video_size:6.1f}KB")


def main():
    parser = argparse.ArgumentParser(description="LeRobot数据集查看工具")
    parser.add_argument("--data-root", type=str, default="real_robot_data",
                       help="数据根目录")
    parser.add_argument("--repo-id", type=str, default="real_robot_online_data",
                       help="数据集ID")
    parser.add_argument("--action", type=str, choices=["info", "list", "show"],
                       default="info", help="操作: info(信息), list(列表), show(详情)")
    parser.add_argument("--episode", type=int, default=0,
                       help="要查看的episode编号 (配合--action show使用)")
    
    args = parser.parse_args()
    
    if args.action == "info":
        show_dataset_info(args.data_root, args.repo_id)
    elif args.action == "list":
        list_episodes(args.data_root, args.repo_id)
    elif args.action == "show":
        show_episode_data(args.data_root, args.repo_id, args.episode)


if __name__ == "__main__":
    main()
