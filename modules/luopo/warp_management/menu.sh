#!/usr/bin/env bash
set -euo pipefail

LUOPO_WARP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_WARP_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_WARP_DIR/registry.sh"
# shellcheck disable=SC1091
source "$LUOPO_WARP_DIR/actions.sh"

luopo_render_warp_menu() {
  ui_frame_line
  echo "WARP管理"
  ui_frame_line
  render_grouped_menu_rows "${gl_kjlan:-}" "${LUOPO_WARP_ITEMS[@]}"
  ui_sep_line "${gl_kjlan:-}"
  printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回主菜单" "${gl_bai:-}"
  ui_frame_line
}

luopo_warp_management_menu() {
  local sub_choice=""
  luopo_warp_bootstrap || return 1

  while true; do
    clear
    luopo_render_warp_menu
    read -r -p "请输入你的选择: " sub_choice || return 0
    if ! luopo_warp_dispatch_choice "$sub_choice"; then
      return 0
    fi
  done
}
