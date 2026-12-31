#!/usr/bin/env bash
set -euo pipefail

LUOPO_APP_MARKETPLACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_APP_MARKETPLACE_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_APP_MARKETPLACE_DIR/registry.sh"
# shellcheck disable=SC1091
source "$LUOPO_APP_MARKETPLACE_DIR/actions.sh"

luopo_render_app_marketplace_menu() {
  luopo_app_marketplace_refresh_render_cache

  echo "========================================"
  echo "应用市场"
  echo "========================================"

  local row left title
  for row in "${LUOPO_APP_MARKETPLACE_LAYOUT[@]}"; do
    if [[ "$row" == "---" ]]; then
      echo -e "${gl_kjlan}----------------------------------------${gl_bai}"
      continue
    fi
    if [[ "$row" == "##|"* ]]; then
      IFS='|' read -r _ title <<<"$row"
      ui_category_header "$title" "${gl_kjlan:-}"
      continue
    fi

    IFS='|' read -r left _ <<<"$row"
    luopo_app_marketplace_render_cell "$left"
    printf '\n'
  done

  echo -e "${gl_kjlan}----------------------------------------${gl_bai}"
  echo -e "${gl_kjlan}0.   ${gl_bai}返回主菜单"
  echo "========================================"
}

luopo_app_marketplace_menu() {
  luopo_app_marketplace_bootstrap || return 1

  while true; do
    clear
    luopo_render_app_marketplace_menu
    read -r -p "请输入你的选择: " sub_choice || return 0
    if ! luopo_app_marketplace_dispatch_choice "$sub_choice"; then
      return 0
    fi
  done
}
