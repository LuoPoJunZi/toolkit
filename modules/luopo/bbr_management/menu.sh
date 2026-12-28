#!/usr/bin/env bash
set -euo pipefail

LUOPO_BBR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_BBR_DIR/helpers.sh"
# shellcheck disable=SC1091
source "$LUOPO_BBR_DIR/actions.sh"

LUOPO_BBR_ITEMS=(
  "##|BBRv3 管理"
  "1|开启原生 BBR/FQ|luopo_bbr_enable_alpine"
  "2|关闭 BBR 配置|luopo_bbr_disable_alpine"
  "3|安装/更新 XanMod BBRv3 内核 (Debian/Ubuntu)|luopo_bbr_install_xanmod"
  "4|卸载 XanMod BBRv3 内核 (含默认内核保护)|luopo_bbr_remove_xanmod"
  "---"
  "##|第三方综合脚本"
  "5|运行 TCPX 综合加速脚本|luopo_bbr_run_external_suite"
)

luopo_render_bbr_menu() {
  ui_frame_line
  echo "BBR / BBRv3 加速管理"
  ui_frame_line
  ui_category_header "当前状态" "${gl_kjlan:-}"
  echo "当前TCP阻塞算法: $(luopo_bbr_current_algorithms)"
  echo "内核状态: $(luopo_bbr_xanmod_status)"
  ui_sep_line "${gl_kjlan:-}"
  render_grouped_menu_rows "${gl_kjlan:-}" "${LUOPO_BBR_ITEMS[@]}"
  ui_sep_line "${gl_kjlan:-}"
  printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回主菜单" "${gl_bai:-}"
  ui_frame_line
}

luopo_bbr_management_menu() {
  local sub_choice=""
  luopo_bbr_bootstrap || return 1

  while true; do
    clear
    luopo_render_bbr_menu
    read -r -p "请输入你的选择: " sub_choice || return 0
    if ! ui_dispatch_grouped_rows "$sub_choice" LUOPO_BBR_ITEMS; then
      return 0
    fi
  done
}
