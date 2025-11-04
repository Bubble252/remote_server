#!/bin/bash
# test_connection.sh - 测试 SSH 连接和密钥

echo "=========================================="
echo "  SSH 连接测试"
echo "=========================================="
echo ""

# 检查密钥文件
echo "1️⃣ 检查密钥文件..."
echo ""

if [ -f "./capri_yhx_2237" ]; then
    perm=$(stat -c "%a" ./capri_yhx_2237)
    echo "✅ capri_yhx_2237 存在，权限: $perm"
    if [ "$perm" != "400" ] && [ "$perm" != "600" ]; then
        echo "   ⚠️  建议权限为 400 或 600"
        echo "   修复: chmod 400 ./capri_yhx_2237"
    fi
else
    echo "❌ capri_yhx_2237 不存在"
    exit 1
fi

echo ""

if [ -f "./leo_tmp_2258.txt" ]; then
    perm=$(stat -c "%a" ./leo_tmp_2258.txt)
    echo "✅ leo_tmp_2258.txt 存在，权限: $perm"
    if [ "$perm" != "400" ] && [ "$perm" != "600" ]; then
        echo "   ⚠️  建议权限为 400 或 600"
        echo "   修复: chmod 400 ./leo_tmp_2258.txt"
    fi
else
    echo "❌ leo_tmp_2258.txt 不存在"
    exit 1
fi

echo ""
echo "2️⃣ 测试代理服务器连接..."
echo ""
echo "连接到: 202.112.113.78:2258"

ssh -i ./leo_tmp_2258.txt -p 2258 \
    -o ConnectTimeout=10 \
    -o StrictHostKeyChecking=no \
    -o BatchMode=yes \
    root@202.112.113.78 "echo '✅ 代理服务器连接成功'" 2>/dev/null

if [ $? -eq 0 ]; then
    echo "✅ 代理服务器可达"
else
    echo "❌ 代理服务器连接失败"
    echo "   请检查："
    echo "   - 网络连接"
    echo "   - 密钥文件 leo_tmp_2258.txt 是否正确"
    echo "   - 服务器 202.112.113.78:2258 是否可访问"
    exit 1
fi

echo ""
echo "3️⃣ 测试目标服务器连接（通过代理）..."
echo ""
echo "连接到: 202.112.113.74:2237"

ssh -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    -o ConnectTimeout=10 \
    -o StrictHostKeyChecking=no \
    -o BatchMode=yes \
    root@202.112.113.74 "echo '✅ 目标服务器连接成功'" 2>/dev/null

if [ $? -eq 0 ]; then
    echo "✅ 目标服务器可达"
else
    echo "❌ 目标服务器连接失败"
    echo "   请检查："
    echo "   - 代理是否正确配置"
    echo "   - 密钥文件 capri_yhx_2237 是否正确"
    echo "   - 服务器 202.112.113.74:2237 是否可访问"
    exit 1
fi

echo ""
echo "4️⃣ 测试目标目录..."
echo ""

ssh -i ./capri_yhx_2237 -p 2237 \
    -o "ProxyCommand ssh -i ./leo_tmp_2258.txt -p 2258 -W %h:%p root@202.112.113.78" \
    root@202.112.113.74 "ls -la /data7/yhx/zmq_middleware" 2>/dev/null

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ 目标目录 /data7/yhx/zmq_middleware 可访问"
else
    echo "⚠️  目标目录可能不存在，将在上传时自动创建"
fi

echo ""
echo "=========================================="
echo "  测试完成！"
echo "=========================================="
echo ""
echo "✅ 所有连接测试通过"
echo ""
echo "下一步："
echo "  - 部署原始版本: ./upload_to_server.sh"
echo "  - 部署反向版本: ./deploy_reverse.sh"
echo "  - SSH 连接: ./connect.sh"
echo ""
