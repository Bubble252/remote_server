#!/bin/bash
# 准备访问目标服务器的环境
# 将目标服务器的 SSH 密钥上传到跳板机

set -e

echo "========================================"
echo "准备目标服务器访问环境"
echo "========================================"
echo ""

# --- 配置 ---
JUMPHOST="202.112.113.78"
JUMPHOST_PORT="2258"
JUMPHOST_USER="root"
JUMPHOST_SSH_KEY="./leo_tmp_2258.txt"

TARGET_SSH_KEY="./capri_yhx_2237"
TARGET_SSH_KEY_NAME="capri_yhx_2237"
# ------------

# 1. 检查本地 SSH 密钥
echo "步骤 1: 检查本地 SSH 密钥..."
if [ ! -f "$JUMPHOST_SSH_KEY" ]; then
    echo "❌ 错误: 跳板机 SSH 密钥不存在: $JUMPHOST_SSH_KEY"
    exit 1
fi

if [ ! -f "$TARGET_SSH_KEY" ]; then
    echo "❌ 错误: 目标服务器 SSH 密钥不存在: $TARGET_SSH_KEY"
    exit 1
fi

chmod 400 "$JUMPHOST_SSH_KEY"
chmod 400 "$TARGET_SSH_KEY"
echo "✅ 本地 SSH 密钥检查完成"
echo ""

# 2. 测试跳板机连接
echo "步骤 2: 测试跳板机连接..."
if ssh -i "$JUMPHOST_SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    "$JUMPHOST_USER@$JUMPHOST" "echo '连接成功'" > /dev/null 2>&1; then
    echo "✅ 跳板机连接正常"
else
    echo "❌ 错误: 无法连接到跳板机"
    exit 1
fi
echo ""

# 3. 在跳板机上创建 .ssh 目录
echo "步骤 3: 在跳板机上准备 .ssh 目录..."
ssh -i "$JUMPHOST_SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    "$JUMPHOST_USER@$JUMPHOST" "mkdir -p /root/.ssh && chmod 700 /root/.ssh"
echo "✅ .ssh 目录已准备"
echo ""

# 4. 上传目标服务器 SSH 密钥到跳板机
echo "步骤 4: 上传目标服务器 SSH 密钥到跳板机..."
scp -i "$JUMPHOST_SSH_KEY" -P "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    "$TARGET_SSH_KEY" "$JUMPHOST_USER@$JUMPHOST:/root/.ssh/$TARGET_SSH_KEY_NAME"

if [ $? -eq 0 ]; then
    echo "✅ SSH 密钥上传成功"
else
    echo "❌ SSH 密钥上传失败"
    exit 1
fi
echo ""

# 5. 设置密钥权限
echo "步骤 5: 在跳板机上设置密钥权限..."
ssh -i "$JUMPHOST_SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    "$JUMPHOST_USER@$JUMPHOST" "chmod 400 /root/.ssh/$TARGET_SSH_KEY_NAME"
echo "✅ 密钥权限设置完成"
echo ""

# 6. 测试从跳板机到目标服务器的连接
echo "步骤 6: 测试从跳板机到目标服务器的连接..."
test_result=$(ssh -i "$JUMPHOST_SSH_KEY" -p "$JUMPHOST_PORT" -o StrictHostKeyChecking=no \
    "$JUMPHOST_USER@$JUMPHOST" \
    "ssh -i /root/.ssh/$TARGET_SSH_KEY_NAME -p 2237 -o StrictHostKeyChecking=no root@202.112.113.74 'echo SUCCESS' 2>&1")

if echo "$test_result" | grep -q "SUCCESS"; then
    echo "✅ 目标服务器连接测试成功"
else
    echo "❌ 目标服务器连接测试失败"
    echo "错误信息: $test_result"
    echo ""
    echo "可能的原因："
    echo "1. 目标服务器的 SSH 密钥不正确"
    echo "2. 目标服务器的 SSH 端口或地址不正确"
    echo "3. 目标服务器的防火墙阻止了 SSH 连接"
    exit 1
fi
echo ""

# 7. 完成
echo "========================================"
echo "✅ 准备工作完成！"
echo "========================================"
echo ""
echo "现在你可以："
echo ""
echo "1. 检测目标服务器环境："
echo "   ./check_server_environment.sh"
echo "   选择: 2) 目标服务器"
echo ""
echo "2. 或者同时检测两个服务器："
echo "   ./check_server_environment.sh"
echo "   选择: 3) 两者都检测"
echo ""
echo "3. 根据检测结果部署："
echo "   - 如果目标服务器在 Docker 中: 使用 SSH 隧道方案"
echo "   - 如果目标服务器是独立主机: 运行 ./deploy_to_target_server.sh"
echo ""
