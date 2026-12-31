#!/usr/bin/env bash
set -euo pipefail

luopo_basic_tools_install_curl() { luopo_basic_tools_install_help_tool "curl" "安装curl" "--help"; }
luopo_basic_tools_install_wget() { luopo_basic_tools_install_help_tool "wget" "安装wget" "--help"; }
luopo_basic_tools_install_sudo() { luopo_basic_tools_install_help_tool "sudo" "安装sudo" "--help"; }
luopo_basic_tools_install_socat() { luopo_basic_tools_install_help_tool "socat" "安装socat" "-h"; }
luopo_basic_tools_install_htop() { luopo_basic_tools_install_tui_tool "htop" "安装htop"; }
luopo_basic_tools_install_iftop() { luopo_basic_tools_install_tui_tool "iftop" "安装iftop"; }
luopo_basic_tools_install_unzip() { luopo_basic_tools_install_help_tool "unzip" "安装unzip"; }
luopo_basic_tools_install_tar() { luopo_basic_tools_install_help_tool "tar" "安装tar" "--help"; }
luopo_basic_tools_install_tmux() { luopo_basic_tools_install_help_tool "tmux" "安装tmux" "--help"; }
luopo_basic_tools_install_ffmpeg() { luopo_basic_tools_install_help_tool "ffmpeg" "安装ffmpeg" "--help"; }
luopo_basic_tools_install_btop() { luopo_basic_tools_install_tui_tool "btop" "安装btop"; }
luopo_basic_tools_install_ranger() { luopo_basic_tools_install_tui_tool "ranger" "安装ranger" "/"; }
luopo_basic_tools_install_ncdu() { luopo_basic_tools_install_tui_tool "ncdu" "安装ncdu" "/"; }
luopo_basic_tools_install_fzf() { luopo_basic_tools_install_tui_tool "fzf" "安装fzf" "/"; }
luopo_basic_tools_install_vim() { luopo_basic_tools_install_help_tool "vim" "安装vim" "-h"; }
luopo_basic_tools_install_nano() { luopo_basic_tools_install_help_tool "nano" "安装nano" "-h"; }
luopo_basic_tools_install_git() { luopo_basic_tools_install_help_tool "git" "安装git" "--help"; }
luopo_basic_tools_install_cmatrix() { luopo_basic_tools_install_tui_tool "cmatrix" "安装cmatrix"; }
luopo_basic_tools_install_sl() { luopo_basic_tools_install_tui_tool "sl" "安装sl"; }
luopo_basic_tools_install_bastet() { luopo_basic_tools_install_tui_tool "bastet" "安装bastet"; }
luopo_basic_tools_install_nsnake() { luopo_basic_tools_install_tui_tool "nsnake" "安装nsnake"; }
luopo_basic_tools_install_ninvaders() { luopo_basic_tools_install_tui_tool "ninvaders" "安装ninvaders"; }

luopo_basic_tools_install_opencode() {
  local tmp_script=""
  local status=0
  clear
  send_stats "安装opencode"
  if ! luopo_install_package curl; then
    luopo_basic_tools_finish
    return 1
  fi

  tmp_script="$(mktemp)" || return 1
  if curl -fsSL --connect-timeout 10 https://opencode.ai/install -o "$tmp_script"; then
    (
      cd "$HOME" || exit 1
      bash "$tmp_script"
    ) || status=1
  else
    echo "opencode 安装脚本下载失败。" >&2
    status=1
  fi
  rm -f -- "$tmp_script"
  luopo_basic_tools_finish
  return "$status"
}

luopo_basic_tools_install_all() {
  clear
  send_stats "全部安装"
  if ! luopo_pkg_install curl wget sudo socat htop iftop unzip tar tmux ffmpeg btop ranger ncdu fzf cmatrix sl bastet nsnake ninvaders vim nano git; then
    echo "部分工具安装失败，请检查上方输出。" >&2
  fi
  luopo_basic_tools_finish
  return 0
}

luopo_basic_tools_install_all_core() {
  clear
  send_stats "全部安装（不含游戏和屏保）"
  if ! luopo_pkg_install curl wget sudo socat htop iftop unzip tar tmux ffmpeg btop ranger ncdu fzf vim nano git; then
    echo "部分工具安装失败，请检查上方输出。" >&2
  fi
  luopo_basic_tools_finish
  return 0
}

luopo_basic_tools_remove_all() {
  if ! ui_confirm_yn "确认卸载全部扩展基础工具？"; then
    echo "已取消"
    return 0
  fi
  clear
  send_stats "全部卸载"
  if ! luopo_pkg_remove htop iftop tmux ffmpeg btop ranger ncdu fzf cmatrix sl bastet nsnake ninvaders vim nano git; then
    echo "部分工具卸载失败，请检查上方输出。" >&2
  fi
  if command -v opencode >/dev/null 2>&1; then
    opencode uninstall >/dev/null 2>&1 || true
  fi
  rm -rf -- "$HOME/.opencode"
  luopo_basic_tools_finish
  return 0
}

luopo_basic_tools_install_custom() {
  local installname=""
  read -r -p "请输入安装的工具名（如 wget curl sudo htop，输入0取消）: " installname || return 0
  if [[ "$installname" == "0" ]]; then
    return 0
  fi
  if [[ -z "$installname" ]]; then
    echo "未输入工具名"
    luopo_basic_tools_finish
    return 0
  fi
  clear
  send_stats "安装指定软件"
  if ! luopo_pkg_install "$installname"; then
    echo "指定工具安装失败，请检查名称或输出。" >&2
  fi
  luopo_basic_tools_finish
  return 0
}

luopo_basic_tools_remove_custom() {
  local removename=""
  read -r -p "请输入卸载的工具名（如 htop ufw tmux cmatrix，输入0取消）: " removename || return 0
  if [[ "$removename" == "0" ]]; then
    return 0
  fi
  if [[ -z "$removename" ]]; then
    echo "未输入工具名"
    luopo_basic_tools_finish
    return 0
  fi
  clear
  send_stats "卸载指定软件"
  if ! luopo_pkg_remove "$removename"; then
    echo "指定工具卸载失败，请检查名称或输出。" >&2
  fi
  luopo_basic_tools_finish
  return 0
}
