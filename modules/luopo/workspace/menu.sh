#!/usr/bin/env bash
set -euo pipefail

LUOPO_WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_WORKSPACE_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_WORKSPACE_DIR/registry.sh"
# shellcheck disable=SC1091
source "$LUOPO_WORKSPACE_DIR/actions.sh"

luopo_workspace_render_banner() {
  echo "说明: 后台工作区可长期运行任务，断开 SSH 后任务仍会继续。"
  echo "提示: 进入工作区后按 Ctrl+b，再按 d，可退出工作区。"
  echo
  ui_category_header "当前工作区" "${gl_kjlan:-}"
  luopo_workspace_list_sessions
  ui_sep_line "${gl_kjlan:-}"
}

luopo_render_workspace_menu() {
  ui_frame_line
  echo "后台工作区"
  ui_frame_line
  luopo_workspace_render_banner
  render_grouped_menu_rows "${gl_kjlan:-}" "${LUOPO_WORKSPACE_ITEMS[@]}"
  ui_sep_line "${gl_kjlan:-}"
  printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回主菜单" "${gl_bai:-}"
  ui_frame_line
}

luopo_dispatch_workspace_action() {
  ui_dispatch_grouped_rows "$1" LUOPO_WORKSPACE_ITEMS
}

luopo_workspace_menu() {
  local sub_choice=""
  luopo_workspace_bootstrap || return 1
  send_stats "后台工作区"

  while true; do
    clear
    luopo_render_workspace_menu
    read -r -p "请输入你的选择: " sub_choice || return 0

    if ! luopo_dispatch_workspace_action "$sub_choice"; then
      return 0
    fi
  done
}
