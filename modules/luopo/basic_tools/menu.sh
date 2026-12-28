#!/usr/bin/env bash
set -euo pipefail

LUOPO_BASIC_TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_BASIC_TOOLS_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_BASIC_TOOLS_DIR/registry.sh"
# shellcheck disable=SC1091
source "$LUOPO_BASIC_TOOLS_DIR/actions.sh"

luopo_basic_tools_render_banner() {
  echo "使用包管理器: $(luopo_basic_tools_detect_package_manager)"
  luopo_basic_tools_print_status_table
  ui_sep_line "${gl_kjlan:-}"
}

luopo_render_basic_tools_menu() {
  ui_frame_line
  echo "基础工具"
  ui_frame_line
  luopo_basic_tools_render_banner
  render_grouped_menu_rows "${gl_kjlan:-}" "${LUOPO_BASIC_TOOLS_ITEMS[@]}"
  ui_sep_line "${gl_kjlan:-}"
  printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回主菜单" "${gl_bai:-}"
  ui_frame_line
}

luopo_dispatch_basic_tools_action() {
  ui_dispatch_grouped_rows "$1" LUOPO_BASIC_TOOLS_ITEMS
}

luopo_basic_tools_menu() {
  local sub_choice=""
  luopo_basic_tools_bootstrap || return 1

  while true; do
    clear
    luopo_render_basic_tools_menu
    read -r -p "请输入你的选择: " sub_choice || return 0

    if ! luopo_dispatch_basic_tools_action "$sub_choice"; then
      return 0
    fi
  done
}
