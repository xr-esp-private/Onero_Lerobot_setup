#!/usr/bin/env bash
# 官方 H1 环境就绪后，安装已发布的 xr-h1-lerobot。
# 默认拉取 GitHub 最新 Release（含已构建网页），不装 Node/npm，不克隆源码。
set -euo pipefail

if [[ "${SKIP_XR:-0}" == "1" ]]; then
    printf '[xr-h1] 已跳过 xr-h1-lerobot（SKIP_XR=1）\n'
    exit 0
fi

REPO="${XR_H1_REPO:-xr-esp-private/xr-h1-lerobot}"
DEST="${XR_H1_ROOT:-$HOME/xr-h1-lerobot}"

log() { printf '[xr-h1] %s\n' "$*"; }
die() { printf '[xr-h1] 错误：%s\n' "$*" >&2; exit 1; }

if [[ -e "$DEST" ]]; then
    die "目录已存在：${DEST}。换 XR_H1_ROOT，或按 DEPLOY.md 升级；未覆盖。"
fi

if ! command -v g++ >/dev/null 2>&1; then
    log "安装 g++（示教臂协议库需要本机编译）"
    sudo apt-get update -qq
    sudo apt-get install -y build-essential
fi

if [[ "${XR_H1_NO_SERVICE:-0}" != "1" ]]; then
    log "允许用户服务在注销或重启后继续运行"
    sudo loginctl enable-linger "${USER}"
fi

args=()
if [[ -n "${XR_H1_TAG:-}" ]]; then
    args+=(--tag "$XR_H1_TAG")
    install_url="https://github.com/${REPO}/releases/download/${XR_H1_TAG}/install.sh"
    log "安装 Release ${XR_H1_TAG}"
else
    install_url="https://github.com/${REPO}/releases/latest/download/install.sh"
    log "安装最新 Release"
fi
if [[ -n "${XR_H1_ROOT:-}" ]]; then
    args+=(--dest "$XR_H1_ROOT")
fi
if [[ "${XR_H1_NO_SERVICE:-0}" == "1" ]]; then
    args+=(--no-service)
fi

curl -fsSL "$install_url" | bash -s -- "${args[@]}"
