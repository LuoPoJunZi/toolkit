#!/usr/bin/env bash
set -euo pipefail

LUOPO_NETWORK_TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_NETWORK_TEST_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_NETWORK_TEST_DIR/registry.sh"
# shellcheck disable=SC1091
source "$LUOPO_NETWORK_TEST_DIR/actions.sh"

luopo_render_network_test_menu() {
  ui_frame_line
  echo "测试脚本合集"
  ui_frame_line
  render_grouped_menu_rows "${gl_kjlan:-}" "${LUOPO_NETWORK_TEST_ITEMS[@]}"
  ui_sep_line "${gl_kjlan:-}"
  printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回主菜单" "${gl_bai:-}"
  ui_frame_line
}

luopo_dispatch_network_test_action() {
  ui_dispatch_grouped_rows "$1" LUOPO_NETWORK_TEST_ITEMS
}

luopo_network_test_menu() {
  local sub_choice=""
  luopo_network_test_bootstrap || return 1

  while true; do
    clear
    luopo_render_network_test_menu
    read -r -p "请输入你的选择: " sub_choice || return 0

    if ! luopo_dispatch_network_test_action "$sub_choice"; then
      return 0
    fi
  done
}
