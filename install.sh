#!/usr/bin/env bash
# fcitx5 + Rime 配置安装脚本（Arch Linux / Wayland）
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
FCITX_DST="$CONFIG_HOME/fcitx5"
RIME_DST="$DATA_HOME/fcitx5/rime"
AUTOSTART_DST="$CONFIG_HOME/autostart"
BIN_DST="$HOME/.local/bin"
NIRI_DST="$CONFIG_HOME/niri"
TS="$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
WITH_PACKAGES=1
WITH_NIRI=0
DO_RESTART=1

usage() {
    cat <<'EOF'
用法: ./install.sh [选项]

选项:
  --dry-run       只打印要执行的操作，不修改任何文件
  --no-packages   跳过安装系统包（只部署配置）
  --niri          同时安装 niri 配置片段 (~/.config/niri/fcitx.kdl)
  --no-restart    安装后不重启 fcitx5
  -h, --help      显示帮助

安装内容:
  ~/.config/fcitx5/config, profile, conf/rime.conf
  ~/.local/share/fcitx5/rime/*.custom.yaml, rime.lua
  ~/.config/autostart/org.fcitx.Fcitx5.desktop   (阻止重复自启)
  ~/.local/bin/fcitx-start.sh                     (单实例启动器)
EOF
}

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        --no-packages) WITH_PACKAGES=0 ;;
        --niri) WITH_NIRI=1 ;;
        --no-restart) DO_RESTART=0 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "未知参数: $arg" >&2; usage; exit 1 ;;
    esac
done

run() {
    if ((DRY_RUN)); then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[警告]\033[0m %s\n' "$*"; }

backup_dir() {
    local d="$1"
    if [[ -e "$d" ]]; then
        info "备份 $d -> $d.bak-$TS"
        run cp -a "$d" "$d.bak-$TS"
    fi
}

info "仓库目录: $REPO_DIR"

# ---------- 1. 依赖 ----------
if ((WITH_PACKAGES)); then
    if command -v pacman >/dev/null 2>&1; then
        info "安装 fcitx5 / rime 相关软件包"
        run sudo pacman -S --needed --noconfirm fcitx5 fcitx5-rime fcitx5-qt fcitx5-gtk
    else
        warn "未检测到 pacman（非 Arch），请手动安装 fcitx5 fcitx5-rime fcitx5-qt fcitx5-gtk"
    fi

    if ((!DRY_RUN)) && command -v pacman >/dev/null 2>&1; then
        if ! pacman -Q rime-ice-git >/dev/null 2>&1; then
            warn "未安装 rime-ice-git（雾凇拼音，AUR）。请先执行: yay -S rime-ice-git"
        fi
        if ! pacman -Q rime-llm-translator-git >/dev/null 2>&1; then
            warn "未安装 rime-llm-translator-git（可选，rime.lua 需要它）。可执行: yay -S rime-llm-translator-git"
        fi
    fi
fi

# ---------- 2. 备份 ----------
backup_dir "$FCITX_DST"
backup_dir "$RIME_DST"
[[ -e "$AUTOSTART_DST/org.fcitx.Fcitx5.desktop" ]] && run cp -a "$AUTOSTART_DST/org.fcitx.Fcitx5.desktop" "$AUTOSTART_DST/org.fcitx.Fcitx5.desktop.bak-$TS"

# ---------- 3. 部署配置 ----------
info "部署 fcitx5 配置"
run mkdir -p "$FCITX_DST/conf" "$RIME_DST" "$AUTOSTART_DST" "$BIN_DST"
run install -m 644 "$REPO_DIR/config/fcitx5/config" "$FCITX_DST/config"
run install -m 644 "$REPO_DIR/config/fcitx5/profile" "$FCITX_DST/profile"
run install -m 644 "$REPO_DIR/config/fcitx5/conf/rime.conf" "$FCITX_DST/conf/rime.conf"

info "部署 Rime 方案补丁"
for f in "$REPO_DIR"/config/rime/*.yaml "$REPO_DIR"/config/rime/rime.lua; do
    run install -m 644 "$f" "$RIME_DST/$(basename "$f")"
done

info "安装单实例启动器"
run install -m 755 "$REPO_DIR/bin/fcitx-start.sh" "$BIN_DST/fcitx-start.sh"

info "安装 autostart 抑制项"
run install -m 644 "$REPO_DIR/config/autostart/org.fcitx.Fcitx5.desktop" "$AUTOSTART_DST/org.fcitx.Fcitx5.desktop"

# ---------- 4. niri ----------
if ((WITH_NIRI)); then
    info "安装 niri 配置片段"
    run mkdir -p "$NIRI_DST"
    run install -m 644 "$REPO_DIR/niri/fcitx.kdl" "$NIRI_DST/fcitx.kdl"
    echo
    echo "请在你的 ~/.config/niri/config.kdl 中加入:"
    echo '    include "fcitx.kdl"'
fi

# ---------- 5. 重启输入法 ----------
if ((DRY_RUN)); then
    echo
    echo "[dry-run] 未修改任何文件。"
elif ((DO_RESTART)); then
    info "重启 fcitx5（首次启动会部署 Rime，可能需要几秒）"
    if command -v fcitx5-remote >/dev/null 2>&1; then
        "$BIN_DST/fcitx-start.sh" >/dev/null 2>&1 || true
        sleep 2
        echo "状态: fcitx5-remote = $(fcitx5-remote 2>/dev/null || echo '未运行')  (2=已启用)"
        echo "当前输入法: $(fcitx5-remote -n 2>/dev/null || echo '无')"
    else
        warn "找不到 fcitx5-remote，跳过重启"
    fi
    echo
    echo "完成。若中文无法输入，注销重登一次，或在应用里按 Ctrl+~ 打开 Rime 菜单选择方案。"
else
    echo
    echo "完成（按要求未重启 fcitx5，重新登录后生效）。"
fi
