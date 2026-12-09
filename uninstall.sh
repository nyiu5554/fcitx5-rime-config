#!/usr/bin/env bash
# 卸载/恢复 fcitx5 + Rime 配置
set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
FCITX_DST="$CONFIG_HOME/fcitx5"
RIME_DST="$DATA_HOME/fcitx5/rime"
CONFIG_HOME_AUTOSTART="$CONFIG_HOME/autostart"
BIN="$HOME/.local/bin/fcitx-start.sh"
NIRI="$CONFIG_HOME/niri/fcitx.kdl"

RESTORE=0
PURGE=0

usage() {
    cat <<'EOF'
用法: ./uninstall.sh [选项]

  --restore   从最近的 .bak-时间戳 备份恢复 fcitx5 / rime 配置
  --purge     同时删除本仓库部署的 Rime 补丁文件
  -h, --help  显示帮助
EOF
}

for arg in "$@"; do
    case "$arg" in
        --restore) RESTORE=1 ;;
        --purge) PURGE=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "未知参数: $arg" >&2; usage; exit 1 ;;
    esac
done

pkill -x fcitx5 2>/dev/null || true

rm -f "$BIN" "$CONFIG_HOME_AUTOSTART/org.fcitx.Fcitx5.desktop" "$NIRI"

if ((PURGE)); then
    for f in default.custom.yaml rime_ice.custom.yaml luna_pinyin.custom.yaml \
             luna_pinyin_simp.custom.yaml double_pinyin_flypy.custom.yaml \
             wubi86.custom.yaml bopomofo.custom.yaml switches.custom.yaml rime.lua; do
        rm -f "$RIME_DST/$f"
    done
fi

if ((RESTORE)); then
    for d in "$FCITX_DST" "$RIME_DST"; do
        latest="$(ls -d "$d".bak-* 2>/dev/null | sort | tail -1 || true)"
        if [[ -n "$latest" ]]; then
            echo "恢复 $d <- $latest"
            rm -rf "$d"
            cp -a "$latest" "$d"
        fi
    done
fi

echo "完成。重新登录或手动运行 fcitx5 生效。"
