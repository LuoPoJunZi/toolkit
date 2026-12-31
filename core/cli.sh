#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

luopo_service_ctl() {
  local action="$1"
  shift || true
  local svc

  case "$action" in
    start | stop | restart | status | enable) ;;
    *)
      echo "不支持的服务操作: $action" >&2
      return 1
      ;;
  esac

  if (($# == 0)); then
    printf '用法: z %s <服务名...>\n' "$action" >&2
    return 1
  fi

  for svc in "$@"; do
    if command -v systemctl >/dev/null 2>&1; then
      if [[ "$action" == "enable" ]]; then
        systemctl enable --now "$svc" || return 1
      else
        systemctl "$action" "$svc" || return 1
      fi
    elif command -v rc-service >/dev/null 2>&1; then
      if [[ "$action" == "enable" ]]; then
        rc-update add "$svc" default || return 1
      else
        rc-service "$svc" "$action" || return 1
      fi
    elif command -v service >/dev/null 2>&1; then
      if [[ "$action" == "enable" ]]; then
        echo "当前 service 管理器不支持开机自启设置: $svc" >&2
        return 1
      fi
      service "$svc" "$action" || return 1
    else
      echo "未检测到可用的服务管理器 (systemctl/rc-service/service)" >&2
      return 1
    fi
  done
}

luopo_cli_run_app() {
  local target slug handler route group=""

  entry_load_module "$ROOT_DIR/modules/luopo/app_marketplace/menu.sh" luopo_app_marketplace_menu || return 1

  if (($# == 0)); then
    luopo_app_marketplace_menu
    return $?
  fi

  target="$1"
  if [[ "$target" =~ ^[0-9]+$ ]]; then
    if declare -p LUOPO_APP_MARKETPLACE_ROUTES >/dev/null 2>&1 \
      && [[ "$target" != "91" && "$target" != "92" &&
        -z "${LUOPO_APP_MARKETPLACE_ROUTES[$target]:-}" ]]; then
      printf '未知的应用编号: %s (运行 z app 查看完整列表)\n' "$target" >&2
      return 2
    fi
    luopo_app_marketplace_dispatch_choice "$target"
    return $?
  fi

  slug="${target,,}"
  slug="${slug//-/_}"
  case "$slug" in
    1panel) slug="onepanel" ;;
    alist) slug="openlist" ;;
    vaultwarden) slug="bitwarden" ;;
    rustdesk) slug="rustdesk_hbbs" ;;
    pdf) slug="stirling_pdf" ;;
  esac

  handler="luopo_app_marketplace_${slug}_menu"
  if declare -F luopo_app_marketplace_load_native_group >/dev/null \
    && declare -p LUOPO_APP_MARKETPLACE_ROUTES >/dev/null 2>&1; then
    for route in "${LUOPO_APP_MARKETPLACE_ROUTES[@]}"; do
      if [[ "$route" == *"|${handler}" ]]; then
        IFS='|' read -r group handler <<<"$route"
        luopo_app_marketplace_load_native_group "$group" "$handler" || return 1
        "$handler"
        return $?
      fi
    done
  else
    # Keep isolated/legacy callers working when the registry has not been loaded yet.
    # The normal menu path always loads the registry first, so unknown slugs avoid
    # loading every native application module.
    luopo_app_marketplace_load_native_apps || return 1
    if declare -F "$handler" >/dev/null; then
      "$handler"
      return $?
    fi
  fi

  printf '未知的应用标识: %s (运行 z app 查看完整列表)\n' "$target" >&2
  return 1
}

luopo_cli_print_help() {
  ui_frame_line
  echo "LuoPo VPS Toolkit CLI 快捷命令"
  ui_frame_line
  ui_category_header "基础与系统" "${gl_kjlan:-}"
  echo "  z / z en        启动交互菜单 (中/英)"
  echo "  z info          查看系统概览"
  echo "  z update|更新   系统更新"
  echo "  z clean|清理    系统清理"
  echo "  z version       查看脚本版本"
  echo "  z help          查看命令帮助"
  echo "  z diagnose      收集诊断日志包"
  echo "  z self-update   更新脚本 (别名: 99)"
  echo "  z self-uninstall 卸载脚本 (别名: 88)"
  ui_sep_line "${gl_kjlan:-}"
  ui_category_header "软件包与服务" "${gl_kjlan:-}"
  echo "  z install <pkg> 安装软件 (add/安装)"
  echo "  z remove <pkg>  卸载软件 (del/卸载)"
  echo "  z start <svc>   启动服务 (启动)"
  echo "  z stop <svc>    停止服务 (停止)"
  echo "  z restart <svc> 重启服务 (重启)"
  echo "  z status <svc>  服务状态 (状态)"
  echo "  z enable <svc>  开机自启 (autostart)"
  ui_sep_line "${gl_kjlan:-}"
  ui_category_header "核心功能模块" "${gl_kjlan:-}"
  echo "  z tools         基础工具"
  echo "  z bbr | z bbr3  BBR 加速管理"
  echo "  z docker [cmd]  Docker 管理"
  echo "    cmd: install|ps|img|net|vol|status"
  echo "  z warp          WARP 管理"
  echo "  z test          网络测试"
  echo "  z web [cmd]     建站管理 (status/opt)"
  echo "  z app [id|slug] 应用市场"
  echo "  z frps | z frpc FRP 服务端/客户端"
  echo "  z work | z tmux 后台工作区"
  echo "  z sys           系统工具"
  ui_sep_line "${gl_kjlan:-}"
  ui_category_header "常用运维直达" "${gl_kjlan:-}"
  echo "  z ssh [sub]     SSH (port/key/remote)"
  echo "  z swap [MB]     虚拟内存管理"
  echo "  z port          防火墙端口管理"
  echo "  z dns           DNS 管理"
  echo "  z time [TZ]     时区设置"
  echo "  z dd            重装系统面板"
  echo "  z nhyh          内核优化面板"
  echo "  z trash         系统回收站"
  echo "  z backup        系统备份"
  echo "  z rsync         远程同步"
  echo "  z disk          硬盘管理"
  echo "  z ssl [ps]      站点与证书状态"
  ui_frame_line
}

luopo_dispatch_cli() {
  local cmd="$1"
  shift || true

  case "$cmd" in
    help | -h | --help)
      luopo_cli_print_help
      return 0
      ;;
    version | -v | --version)
      printf 'LuoPo VPS Toolkit v%s\n' "$(get_toolkit_version)"
      return 0
      ;;
    info | 1)
      entry_system_info
      return $?
      ;;
    status | 状态)
      luopo_service_ctl status "$@"
      return $?
      ;;
  esac

  case "$cmd" in
    update | 更新 | 2 | clean | 清理 | 3 | tools | 4 | bbr | bbr3 | bbrv3 | 5 | docker | 6)
      require_root
      ;;
    warp | 7 | test | bench | 8 | web | ldnmp | 9 | app | 10 | frps | frpc | work | tmux | 11 | sys | 12)
      require_root
      ;;
    install | add | 安装 | remove | del | 卸载 | uninstall)
      require_root
      ;;
    start | 启动 | stop | 停止 | restart | 重启 | enable | autostart | 开机启动)
      require_root
      ;;
    ssh | 远程连接 | swap | port | firewall | iptables | dns | time | tz | 时区)
      require_root
      ;;
    dd | reinstall | 重装 | nhyh | kernel | 内核优化 | trash | hsz | 回收站 | backup | bf | 备份)
      require_root
      ;;
    rsync | 远程同步 | disk | 硬盘管理 | ssl | diagnose | diag | self-update | 99 | 00 | self-uninstall | 88)
      require_root
      ;;
    *)
      printf '未知的命令参数: %s (运行 z help 查看支持的快捷指令)\n' "$cmd" >&2
      return 2
      ;;
  esac

  case "$cmd" in
    update | 更新 | 2)
      entry_system_update
      ;;
    clean | 清理 | 3)
      entry_system_cleanup
      ;;
    tools | 4)
      entry_basic_tools
      ;;
    bbr | bbr3 | bbrv3 | 5)
      entry_bbr_management
      ;;
    docker | 6)
      if (($# == 0)); then
        entry_docker_management
        return $?
      fi
      case "$1" in
        install | 安装)
          install_docker
          ;;
        ps | 容器)
          entry_load_module "$ROOT_DIR/modules/luopo/docker/manager.sh" docker_manager || return 1
          container_manager_menu
          ;;
        img | images | 镜像)
          entry_load_module "$ROOT_DIR/modules/luopo/docker/manager.sh" docker_manager || return 1
          image_manager_menu
          ;;
        net | network | 网络)
          entry_load_module "$ROOT_DIR/modules/luopo/docker/manager.sh" docker_manager || return 1
          network_manager_menu
          ;;
        vol | volume | 卷)
          entry_load_module "$ROOT_DIR/modules/luopo/docker/manager.sh" docker_manager || return 1
          volume_manager_menu
          ;;
        status | 状态)
          entry_load_module "$ROOT_DIR/modules/luopo/docker/manager.sh" docker_manager || return 1
          docker_global_status
          ;;
        *)
          printf '未知的 docker 子命令: %s (运行 z help 查看说明)\n' "$1" >&2
          return 2
          ;;
      esac
      ;;
    warp | 7)
      entry_warp_management
      ;;
    test | bench | 8)
      entry_network_test_suite
      ;;
    web | ldnmp | 9)
      if (($# == 0)); then
        entry_ldnmp_site_suite
        return $?
      fi
      case "$1" in
        status | ps)
          entry_load_module "$ROOT_DIR/modules/luopo/ldnmp/menu.sh" luopo_ldnmp_menu || return 1
          luopo_ldnmp_site_status
          ;;
        opt | cache)
          entry_load_module "$ROOT_DIR/modules/luopo/ldnmp/menu.sh" luopo_ldnmp_menu || return 1
          luopo_ldnmp_optimization
          ;;
        *)
          printf '未知的 web 子命令: %s (运行 z help 查看说明)\n' "$1" >&2
          return 2
          ;;
      esac
      ;;
    app | 10)
      luopo_cli_run_app "$@"
      ;;
    frps)
      luopo_cli_run_app frps
      ;;
    frpc)
      luopo_cli_run_app frpc
      ;;
    work | tmux | 11)
      entry_workspace_suite
      ;;
    sys | 12)
      entry_system_tools_suite
      ;;
    install | add | 安装)
      luopo_pkg_install "$@"
      ;;
    remove | del | 卸载)
      luopo_pkg_remove "$@"
      ;;
    uninstall)
      if (($# > 0)); then
        luopo_pkg_remove "$@"
      else
        entry_uninstall
      fi
      ;;
    start | 启动)
      luopo_service_ctl start "$@"
      ;;
    stop | 停止)
      luopo_service_ctl stop "$@"
      ;;
    restart | 重启)
      luopo_service_ctl restart "$@"
      ;;
    enable | autostart | 开机启动)
      luopo_service_ctl enable "$@"
      ;;
    ssh)
      if (($# > 0)) && [[ "$1" =~ ^[0-9]+$ ]]; then
        new_ssh_port "$1"
        return $?
      fi
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      case "${1:-}" in
        key)
          luopo_system_tools_sshkey_menu
          ;;
        remote | manager)
          luopo_system_tools_ssh_manager_menu
          ;;
        *)
          luopo_system_tools_modify_ssh_port_menu
          ;;
      esac
      ;;
    远程连接)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_ssh_manager_menu
      ;;
    swap)
      if (($# > 0)) && [[ "$1" =~ ^[0-9]+$ ]]; then
        add_swap "$1"
        return $?
      fi
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_swap_menu
      ;;
    port | firewall | iptables)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_iptables_menu
      ;;
    dns)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_dns_menu
      ;;
    time | tz | 时区)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      if (($# > 0)); then
        set_timedate "$1"
      else
        luopo_system_tools_timezone_menu
      fi
      ;;
    dd | reinstall | 重装)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_reinstall_menu
      ;;
    nhyh | kernel | 内核优化)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_kernel_optimize_menu
      ;;
    trash | hsz | 回收站)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_trash_menu
      ;;
    backup | bf | 备份)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_backup_menu
      ;;
    rsync | 远程同步)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_rsync_menu
      ;;
    disk | 硬盘管理)
      entry_load_module "$ROOT_DIR/modules/luopo/system_tools/menu.sh" luopo_system_tools_menu || return 1
      luopo_system_tools_disk_manager_menu
      ;;
    ssl)
      entry_load_module "$ROOT_DIR/modules/luopo/ldnmp/menu.sh" luopo_ldnmp_menu || return 1
      luopo_ldnmp_site_status
      ;;
    diagnose | diag)
      # shellcheck disable=SC1091
      source "$ROOT_DIR/core/diagnose.sh"
      collect_diagnostics
      ;;
    self-update | 99 | 00)
      entry_self_update
      ;;
    self-uninstall | 88)
      entry_uninstall
      ;;
    *)
      printf '未知的命令参数: %s (运行 z help 查看支持的快捷指令)\n' "$cmd" >&2
      return 2
      ;;
  esac
}
