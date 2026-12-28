#!/usr/bin/env bash
set -euo pipefail

LUOPO_DOCKER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LUOPO_DOCKER_PARTS_DIR="$LUOPO_DOCKER_DIR/parts"

# shellcheck disable=SC1091
source "$LUOPO_DOCKER_PARTS_DIR/common.sh"
# shellcheck disable=SC1091
source "$LUOPO_DOCKER_PARTS_DIR/install_status.sh"
# shellcheck disable=SC1091
source "$LUOPO_DOCKER_PARTS_DIR/resource_selectors.sh"
# shellcheck disable=SC1091
source "$LUOPO_DOCKER_PARTS_DIR/resources.sh"
# shellcheck disable=SC1091
source "$LUOPO_DOCKER_PARTS_DIR/daemon_backup.sh"

LUOPO_DOCKER_MENU_ITEMS=(
  "##|环境与状态"
  "1|安装更新Docker环境|luopo_docker_install_or_update"
  "2|查看Docker全局状态|docker_global_status"
  "---"
  "##|资源管理"
  "3|Docker容器管理|container_manager_menu"
  "4|Docker镜像管理|image_manager_menu"
  "5|Docker网络管理|network_manager_menu"
  "6|Docker卷管理|volume_manager_menu"
  "7|清理无用Docker容器/镜像/网络/卷|luopo_docker_cleanup_all"
  "---"
  "##|网络与镜像源"
  "8|更换Docker源|luopo_docker_switch_mirror"
  "9|编辑daemon.json文件|luopo_docker_edit_daemon_json"
  "11|开启Docker IPv6访问|luopo_docker_enable_ipv6"
  "12|关闭Docker IPv6访问|luopo_docker_disable_ipv6"
  "---"
  "##|备份迁移与卸载"
  "19|备份/迁移/还原Docker环境|backup_migrate_restore_menu"
  "20|卸载Docker环境|luopo_docker_uninstall_env"
)

luopo_render_docker_menu() {
  ui_frame_line
  echo "Docker管理"
  ui_frame_line
  luopo_docker_print_overview
  ui_sep_line "${gl_kjlan:-}"
  render_grouped_menu_rows "${gl_kjlan:-}" "${LUOPO_DOCKER_MENU_ITEMS[@]}"
  ui_sep_line "${gl_kjlan:-}"
  printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上级菜单" "${gl_bai:-}"
  ui_frame_line
}

docker_manager() {
  local choice=""
  while true; do
    clear
    luopo_render_docker_menu
    read -r -p "请输入你的选择: " choice || return 0

    DOCKER_ACTION_CANCELLED=0
    case "$choice" in
      1) luopo_docker_install_or_update ;;
      2) docker_global_status ;;
      3)
        container_manager_menu
        continue
        ;;
      4)
        image_manager_menu
        continue
        ;;
      5)
        network_manager_menu
        continue
        ;;
      6)
        volume_manager_menu
        continue
        ;;
      7) luopo_docker_cleanup_all ;;
      8) luopo_docker_switch_mirror ;;
      9) luopo_docker_edit_daemon_json ;;
      11) luopo_docker_enable_ipv6 ;;
      12) luopo_docker_disable_ipv6 ;;
      19)
        backup_migrate_restore_menu
        continue
        ;;
      20) luopo_docker_uninstall_env ;;
      0) return 0 ;;
      *) echo "无效的输入!" ;;
    esac

    if ((${DOCKER_ACTION_CANCELLED:-0} == 0)); then
      echo ""
      press_enter
    fi
  done
}
