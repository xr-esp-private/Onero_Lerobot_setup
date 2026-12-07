#!/usr/bin/env bash
# 官方 H1 环境就绪后，按 xr-h1-lerobot README 安装最新 Release。
# 发布包已含构建好的网页；本脚本不装 Node/npm，也不克隆源码。
set -euo pipefail

if [[ "${SKIP_XR:-0}" == "1" ]]; then
    printf '[xr-h1] 已跳过 xr-h1-lerobot（SKIP_XR=1）\n'
    exit 0
fi

printf '[xr-h1] 安装最新 Release\n'
curl -fsSL https://github.com/xr-esp-private/xr-h1-lerobot/releases/latest/download/install.sh | bash
