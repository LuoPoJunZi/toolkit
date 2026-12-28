#!/usr/bin/env bash
set -euo pipefail

LUOPO_BASIC_TOOLS=(
  curl wget sudo socat htop iftop unzip tar tmux ffmpeg
  btop ranger ncdu fzf cmatrix sl bastet nsnake ninvaders
  vim nano git
)

luopo_basic_tools_bootstrap() {
  return 0
}

luopo_basic_tools_finish() {
  break_end
}

luopo_basic_tools_detect_package_manager() {
  luopo_detect_pkg_mgr
}

luopo_basic_tools_print_status_table() {
  local left right i

  for ((i = 0; i < ${#LUOPO_BASIC_TOOLS[@]}; i += 2)); do
    if command -v "${LUOPO_BASIC_TOOLS[i]}" >/dev/null 2>&1; then
      printf -v left '已安装 %-12s' "${LUOPO_BASIC_TOOLS[i]}"
    else
      printf -v left '未安装 %-12s' "${LUOPO_BASIC_TOOLS[i]}"
    fi

    if [[ -n "${LUOPO_BASIC_TOOLS[i + 1]:-}" ]]; then
      if command -v "${LUOPO_BASIC_TOOLS[i + 1]}" >/dev/null 2>&1; then
        printf -v right '已安装 %-12s' "${LUOPO_BASIC_TOOLS[i + 1]}"
      else
        printf -v right '未安装 %-12s' "${LUOPO_BASIC_TOOLS[i + 1]}"
      fi
      printf '%-32s %s\n' "$left" "$right"
    else
      printf '%s\n' "$left"
    fi
  done
}

luopo_basic_tools_invalid_choice() {
  echo "无效的输入!"
  press_enter
}

luopo_basic_tools_install_help_tool() {
  local pkg="$1"
  local stat_name="$2"
  local help_arg="${3:-}"

  clear
  send_stats "$stat_name"
  if install "$pkg"; then
    clear
    echo "工具已安装，使用方法如下："
    if [[ -n "$help_arg" ]]; then
      "$pkg" "$help_arg" || true
    else
      "$pkg" || true
    fi
  fi
  luopo_basic_tools_finish
  return 0
}

luopo_basic_tools_install_tui_tool() {
  local pkg="$1"
  local stat_name="$2"
  local workdir="${3:-}"

  clear
  send_stats "$stat_name"
  if install "$pkg"; then
    clear
    if [[ -n "$workdir" ]]; then
      (cd "$workdir" && "$pkg") || true
    else
      "$pkg" || true
    fi
  fi
  luopo_basic_tools_finish
  return 0
}
