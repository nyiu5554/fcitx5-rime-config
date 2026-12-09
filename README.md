# fcitx5 + Rime 输入法配置（Arch Linux / Wayland）

一套开箱即用的 **fcitx5 + Rime（中州韵）** 配置，主要针对 **Arch Linux + Wayland（niri）**，
解决「开机后 Rime 切得过去却打不出中文，重启 fcitx 才好」这类常见问题。

> 配置本身跨桌面可用；只有 niri 的环境变量片段和 matugen 主题联动是可选增强。

## 功能

- **单实例启动**：`fcitx-start.sh` 启动前清理残留进程（含不响应 SIGTERM 的孤儿），
  避免多个 fcitx5 抢 `org.fcitx.Fcitx5` D-Bus 名字，导致输的实例半残、Rime 部署被打断。
- **抑制重复自启**：`~/.config/autostart/org.fcitx.Fcitx5.desktop` 设为 `Hidden=true`，
  阻止 systemd xdg-autostart 再拉起第二个 fcitx5。
- **默认西文**：所有中文方案的 `ascii_mode` 默认开启（`switches/@0/reset: 1`），
  且不写入 `save_options`，每次启动都从西文状态开始。
- **简繁切换**：`Ctrl+Alt+J`，按方案分别绑定到 `traditionalization` / `simplification` /
  `zh_simp` / `zh_hans`。
- **多方案**：雾凇拼音（rime_ice）、朙月拼音（繁/简）、小鹤双拼、五笔 86、注音。
- **主题热重载**：matugen 生成主题后执行 `fcitx5-remote -r`，
  只重载配置、不重启进程，不会打断 Rime 部署。
- **可回滚**：安装前自动备份 `~/.config/fcitx5` 与 `~/.local/share/fcitx5/rime`。

## 系统需求

| 依赖 | 说明 |
|---|---|
| Arch Linux | 安装脚本使用 pacman；其他发行版可手动部署配置 |
| fcitx5、fcitx5-rime、fcitx5-qt、fcitx5-gtk | 输入法框架与 Rime 引擎 |
| `rime-ice-git`（AUR） | 雾凇拼音方案，`rime_ice` 依赖它 |
| `rime-llm-translator-git`（AUR，可选） | `rime.lua` 中的 `llm_translator` 需要 |
| niri（可选） | 使用 `niri/fcitx.kdl` 片段 |
| matugen（可选） | 使用主题热重载片段 |

## 安装

```bash
git clone https://github.com/nyiu5554/fcitx5-rime-config.git
cd fcitx5-rime-config
./install.sh --niri
```

`install.sh` 会：

1. 用 pacman 安装 fcitx5 / rime 相关包（`--no-packages` 可跳过）
2. 备份现有 `~/.config/fcitx5` 与 `~/.local/share/fcitx5/rime`
3. 部署配置、启动器、autostart 抑制项
4. `--niri` 时额外写入 `~/.config/niri/fcitx.kdl`
5. 重启 fcitx5（首次启动会部署 Rime，等待几秒）

先看要做什么、不动文件：

```bash
./install.sh --dry-run
```

### 手动部署

```bash
cp config/fcitx5/config            ~/.config/fcitx5/config
cp config/fcitx5/profile           ~/.config/fcitx5/profile
cp config/fcitx5/conf/rime.conf    ~/.config/fcitx5/conf/rime.conf
cp config/rime/*.yaml config/rime/rime.lua ~/.local/share/fcitx5/rime/
install -Dm755 bin/fcitx-start.sh  ~/.local/bin/fcitx-start.sh
install -Dm644 config/autostart/org.fcitx.Fcitx5.desktop \
               ~/.config/autostart/org.fcitx.Fcitx5.desktop
```

niri 用户在 `~/.config/niri/config.kdl` 加入：

```kdl
include "fcitx.kdl"
```

## 快捷键

| 快捷键 | 作用 |
|---|---|
| `Ctrl+Shift+2` | Rime 中/西模式切换（`ascii_mode`） |
| `Ctrl+Alt+J` | 简繁切换（按当前方案） |
| `Ctrl+~` | 打开 Rime 菜单 / 切换方案 |
| `Ctrl+Space` | fcitx 启用 / 关闭 |
| `Shift+Space` | 向后切换输入法组 |

> 本配置没有把 Shift 单键绑成切换（在 Rime 里裸修饰键会按下/放开发各触发一次，
> 打大写也容易误触）。默认西文后，用 `Ctrl+Shift+2` 或 `Ctrl+~` 切回中文。

## 目录结构

```
config/fcitx5/config                 fcitx5 主配置（含 ActiveByDefault/PreloadInputMethod）
config/fcitx5/profile                输入法组：wold(rime) / game(keyboard-us)
config/fcitx5/conf/rime.conf         Rime 前端选项
config/rime/default.custom.yaml      方案列表、菜单、保存项
config/rime/*.custom.yaml            各方案补丁（默认西文、简繁快捷键）
config/rime/switches.custom.yaml     开关显示
config/rime/rime.lua                 llm_translator 入口（可选）
config/autostart/...                 Hidden=true，抑制重复自启
bin/fcitx-start.sh                   单实例启动器
niri/fcitx.kdl                       niri 环境变量与启动
matugen/fcitx5.toml.snippet          主题热重载
```

## 常见问题

**开机后打不出中文？**

```bash
pgrep -ax fcitx5                              # 应只有一个
journalctl --user -b | grep -i 'dbus name'    # 应为空
fcitx5-remote -n                              # 应输出 rime
```

**Rime 刚部署完不能输入？** 首次启动需要几秒部署，等候选栏出现即可。

**主题更新后输入法卡住？** 确保 matugen 的 `post_hook` 是
`fcitx5-remote -r`，而不是 `fcitx5 -r`。

**想改中/西切换键？** 编辑 `config/rime/default.custom.yaml` 的 `key_binder/bindings`，
或在 fcitx5 设置里改触发键。

## 卸载

```bash
./uninstall.sh            # 移除启动器、autostart 抑制项、niri 片段
./uninstall.sh --restore  # 额外从最近备份恢复 fcitx5 / rime 配置
./uninstall.sh --purge    # 额外删除部署的 Rime 补丁文件
```

## 不包含的内容

- `*.userdb/`（词频与用户词典）、`build/`、`sync/`：属于本机运行数据，不随仓库分发
- `installation.yaml` / `user.yaml`：包含机器标识与上次状态

## 许可

MIT
