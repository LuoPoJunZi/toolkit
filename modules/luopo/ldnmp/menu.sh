#!/usr/bin/env bash
set -euo pipefail

LUOPO_LDNMP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/registry.sh"
# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/actions.sh"

luopo_render_ldnmp_menu() {
  echo "========================================"
  echo "LDNMP建站"
  echo "========================================"
  luopo_ldnmp_render_status_banner
  echo -e "${gl_huang}----------------------------------------${gl_bai}"
  render_grouped_menu_rows "$gl_huang" "${LUOPO_LDNMP_ITEMS[@]}"
  echo -e "${gl_huang}----------------------------------------${gl_bai}"
  echo -e "${gl_huang}0.   ${gl_bai}返回主菜单"
  echo "========================================"
}

luopo_ldnmp_menu() {
  local sub_choice
  luopo_ldnmp_bootstrap || return 1
  while true; do
    clear
    luopo_render_ldnmp_menu
    read -r -p "请输入你的选择: " sub_choice || return 0
    if ! luopo_ldnmp_dispatch_choice "$sub_choice"; then
      return 0
    fi
  done
}
