#!/usr/bin/env bash
# 官方 H1 环境就绪后，拉取 xr-h1-lerobot 最新源码并装进同一个 Python。
# 不使用发布标签。重复执行时只更新已跟踪文件，保留 config/local.json 与 var/。
set -euo pipefail

if [[ "${SKIP_XR:-0}" == "1" ]]; then
    printf '[xr-h1] 已跳过 xr-h1-lerobot（SKIP_XR=1）\n'
    exit 0
fi

REPO_URL="${XR_H1_REPO_URL:-https://github.com/xr-esp-private/xr-h1-lerobot.git}"
BRANCH="${XR_H1_BRANCH:-main}"
DEST="${XR_H1_ROOT:-$HOME/xr-h1-lerobot}"
EXPECTED_REPO="xr-esp-private/xr-h1-lerobot"

log() { printf '[xr-h1] %s\n' "$*"; }
die() { printf '[xr-h1] 错误：%s\n' "$*" >&2; exit 1; }

repo_name() {
    local url="$1"
    url="${url%.git}"
    url="${url#git@github.com:}"
    url="${url#https://github.com/}"
    url="${url#http://github.com/}"
    printf '%s\n' "$url"
}

ensure_apt() {
    local missing=() cmd
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
    done
    if ((${#missing[@]} == 0)); then
        return 0
    fi
    log "安装缺少的命令：${missing[*]}"
    sudo apt-get update -qq
    if [[ " ${missing[*]} " == *" g++ "* ]]; then
        sudo apt-get install -y build-essential
    fi
    if [[ " ${missing[*]} " == *" node "* || " ${missing[*]} " == *" npm "* ]]; then
        sudo apt-get install -y nodejs npm
    fi
}

ensure_apt g++ node npm
node_major="$(node -p 'process.versions.node.split(".")[0]')"
if [[ "$node_major" -lt 18 ]]; then
    die "构建网页需要 Node.js 18 或更新版本，当前是 $(node -v)。"
fi

if [[ ! -e "$DEST" ]]; then
    log "克隆 ${BRANCH} 最新源码到 ${DEST}"
    git clone --depth 1 --branch "$BRANCH" "$REPO_URL" "$DEST"
elif [[ ! -d "$DEST/.git" ]]; then
    die "目录已存在且不是 git 仓库，未覆盖：${DEST}"
else
    origin="$(git -C "$DEST" remote get-url origin)"
    if [[ "$(repo_name "$origin")" != "$EXPECTED_REPO" ]]; then
        die "目录已存在，远程不是 ${EXPECTED_REPO}（${origin}），未覆盖：${DEST}"
    fi
    log "更新到 ${BRANCH} 最新提交。未跟踪的配置和数据会保留。"
    git -C "$DEST" fetch --depth 1 origin "$BRANCH"
    git -C "$DEST" checkout -f -B "$BRANCH" FETCH_HEAD
fi

if [[ ! -f "$DEST/frontend/package-lock.json" ]]; then
    die "源码里没有 frontend/package-lock.json，无法构建网页。"
fi

log "构建网页"
npm ci --prefix "$DEST/frontend"
npm run build --prefix "$DEST/frontend"

args=(--local)
if [[ "${XR_H1_NO_SERVICE:-0}" == "1" ]]; then
    args+=(--no-service)
else
    log "允许用户服务在注销或重启后继续运行"
    sudo loginctl enable-linger "${USER}"
fi

bash "$DEST/install.sh" "${args[@]}"
