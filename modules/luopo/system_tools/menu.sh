#!/usr/bin/env bash
set -euo pipefail

LUOPO_SYSTEM_TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_SYSTEM_TOOLS_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_SYSTEM_TOOLS_DIR/registry.sh"
# shellcheck disable=SC1091
source "$LUOPO_SYSTEM_TOOLS_DIR/actions.sh"

luopo_render_system_tools_menu() {
  echo "========================================"
  echo "系统工具"
  echo "========================================"

  render_grouped_menu_rows "$gl_kjlan" "${LUOPO_SYSTEM_TOOLS_ITEMS[@]}"

  echo -e "${gl_kjlan}----------------------------------------${gl_bai}"
  echo -e "${gl_kjlan}0.   ${gl_bai}返回主菜单"
  echo "========================================"
}

luopo_system_tools_menu() {
  local sub_choice
  luopo_system_tools_bootstrap || return 1

  while true; do
    clear
    luopo_render_system_tools_menu
    read -r -p "请输入你的选择: " sub_choice || return 0
    if ! luopo_system_tools_dispatch_choice "$sub_choice"; then
      return 0
    fi
  done
}
