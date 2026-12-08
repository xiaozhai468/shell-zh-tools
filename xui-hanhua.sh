#!/bin/bash
# 3x-ui 命令行菜单一键汉化 / 升级后重新汉化
# 用法：
#   bash xui-hanhua.sh            下载与已安装面板版本匹配的官方 x-ui.sh，汉化并安装
#   bash xui-hanhua.sh --restore  还原为英文原版菜单
#   XUI_SRC=/path/x-ui.sh bash xui-hanhua.sh   使用本地 x-ui.sh 作为汉化源（服务器连不上 GitHub 时用）
set -u
red='\033[0;31m'; green='\033[0;32m'; yellow='\033[0;33m'; plain='\033[0m'
BIN="${XUI_BIN:-/usr/bin/x-ui}"
FOLDER="${XUI_FOLDER:-/usr/local/x-ui}"
BAK="${BIN}.en.bak"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TRANS="$HERE/xui_zh.py"

[[ $EUID -ne 0 && -z "${XUI_BIN:-}" ]] && { echo -e "${red}请使用 root 运行${plain}"; exit 1; }

if [[ "${1:-}" == "--restore" ]]; then
    [[ -f "$BAK" ]] || { echo -e "${red}没有找到英文备份 $BAK${plain}"; exit 1; }
    cp -f "$BAK" "$BIN" && chmod +x "$BIN"
    [[ -d "$FOLDER" ]] && cp -f "$BAK" "$FOLDER/x-ui.sh" && chmod +x "$FOLDER/x-ui.sh"
    echo -e "${green}已还原为英文菜单${plain}"; exit 0
fi

[[ -f "$TRANS" ]] || { echo -e "${red}缺少 $TRANS，请把 xui_zh.py 和本脚本放在同一目录${plain}"; exit 1; }

if ! command -v python3 >/dev/null 2>&1; then
    echo -e "${yellow}未找到 python3，尝试安装...${plain}"
    if command -v apt-get >/dev/null 2>&1; then apt-get update -y && apt-get install -y python3
    elif command -v dnf >/dev/null 2>&1; then dnf install -y python3
    elif command -v yum >/dev/null 2>&1; then yum install -y python3
    elif command -v apk >/dev/null 2>&1; then apk add --no-cache python3
    elif command -v pacman >/dev/null 2>&1; then pacman -Sy --noconfirm python
    fi
    command -v python3 >/dev/null 2>&1 || { echo -e "${red}python3 安装失败，请手动安装后重试${plain}"; exit 1; }
fi

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
if [[ -n "${XUI_SRC:-}" ]]; then
    cp -f "$XUI_SRC" "$TMP/x-ui.sh" || exit 1
else
    ver=$("$FOLDER/x-ui" -v 2>/dev/null | tr -d '[:space:]')
    url="https://raw.githubusercontent.com/MHSanaei/3x-ui/main/x-ui.sh"
    if [[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && curl -fsIL -o /dev/null "https://raw.githubusercontent.com/MHSanaei/3x-ui/v${ver}/x-ui.sh"; then
        url="https://raw.githubusercontent.com/MHSanaei/3x-ui/v${ver}/x-ui.sh"
        echo -e "${green}已安装面板版本 v${ver}，下载对应版本的菜单脚本${plain}"
    else
        echo -e "${yellow}未能匹配版本（${ver:-未知}），改用 main 分支的菜单脚本${plain}"
    fi
    curl -fLo "$TMP/x-ui.sh" "$url" || { echo -e "${red}下载失败，请检查能否访问 GitHub（或用 XUI_SRC 指定本地文件）${plain}"; exit 1; }
fi
[[ -s "$TMP/x-ui.sh" ]] || { echo -e "${red}下载的脚本为空${plain}"; exit 1; }

# 备份英文原版（只在当前文件还是英文时备份，避免把汉化版当成原版）
if [[ -f "$BIN" ]] && ! grep -q '面板管理脚本' "$BIN" 2>/dev/null; then cp -f "$BIN" "$BAK"; fi

python3 "$TRANS" "$TMP/x-ui.sh" "$TMP/x-ui.zh.sh" || { echo -e "${red}汉化失败${plain}"; exit 1; }
bash -n "$TMP/x-ui.zh.sh" || { echo -e "${red}汉化后的脚本语法检查未通过，已放弃安装（原菜单未改动）${plain}"; exit 1; }

install -m 755 "$TMP/x-ui.zh.sh" "$BIN" || exit 1
[[ -d "$FOLDER" ]] && install -m 755 "$TMP/x-ui.zh.sh" "$FOLDER/x-ui.sh"
echo -e "${green}汉化完成！现在输入 x-ui 即可看到中文菜单。${plain}"
echo -e "升级面板后菜单会变回英文，再运行一次：${green}bash $HERE/xui-hanhua.sh${plain}"
