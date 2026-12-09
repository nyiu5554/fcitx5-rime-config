#!/bin/sh
# 確保 fcitx5 只有一個實例：先清掉殘留（含不理會 SIGTERM 的孤兒），再啟動
pkill -x fcitx5 2>/dev/null
for _ in 1 2 3 4 5; do
    pgrep -x fcitx5 >/dev/null 2>&1 || break
    sleep 0.2
done
pkill -9 -x fcitx5 2>/dev/null
exec fcitx5 -d
