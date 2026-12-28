#!/usr/bin/env bash
set -euo pipefail

LUOPO_APP_MARKETPLACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

declare -gA LUOPO_APP_MARKETPLACE_ROUTES=(
  [1]="panels|luopo_app_marketplace_onepanel_menu"
  [2]="panels|luopo_app_marketplace_npm_menu"
  [3]="panels|luopo_app_marketplace_nezha_menu"
  [4]="panels|luopo_app_marketplace_qinglong_menu"
  [5]="panels|luopo_app_marketplace_safeline_menu"
  [6]="panels|luopo_app_marketplace_portainer_menu"
  [7]="panels|luopo_app_marketplace_dockge_menu"
  [8]="panels|luopo_app_marketplace_vscode_menu"
  [9]="ai_productivity|luopo_app_marketplace_uptime_kuma_menu"
  [10]="ai_productivity|luopo_app_marketplace_beszel_menu"
  [11]="ai_productivity|luopo_app_marketplace_komari_menu"
  [12]="files_media|luopo_app_marketplace_openlist_menu"
  [13]="files_media|luopo_app_marketplace_filebrowser_menu"
  [14]="files_media|luopo_app_marketplace_dufs_menu"
  [15]="files_media|luopo_app_marketplace_syncthing_menu"
  [16]="files_media|luopo_app_marketplace_paperless_menu"
  [17]="files_media|luopo_app_marketplace_immich_menu"
  [18]="files_media|luopo_app_marketplace_zfile_menu"
  [21]="network_security|luopo_app_marketplace_adguardhome_menu"
  [22]="network_security|luopo_app_marketplace_searxng_menu"
  [23]="network_security|luopo_app_marketplace_myip_menu"
  [24]="network_security|luopo_app_marketplace_rustdesk_hbbs_menu"
  [25]="network_security|luopo_app_marketplace_rustdesk_hbbr_menu"
  [26]="network_security|luopo_app_marketplace_frps_menu"
  [27]="network_security|luopo_app_marketplace_frpc_menu"
  [28]="network_security|luopo_app_marketplace_ddns_go_menu"
  [29]="network_security|luopo_app_marketplace_allinssl_menu"
  [30]="files_media|luopo_app_marketplace_bitwarden_menu"
  [31]="network_security|luopo_app_marketplace_lucky_menu"
  [41]="ai_productivity|luopo_app_marketplace_dify_menu"
  [42]="ai_productivity|luopo_app_marketplace_newapi_menu"
  [43]="ai_productivity|luopo_app_marketplace_openwebui_menu"
  [44]="ai_productivity|luopo_app_marketplace_n8n_menu"
  [45]="ai_productivity|luopo_app_marketplace_gpt_load_menu"
  [51]="files_media|luopo_app_marketplace_navidrome_menu"
  [52]="files_media|luopo_app_marketplace_jellyfin_menu"
  [61]="files_media|luopo_app_marketplace_memos_menu"
  [62]="files_media|luopo_app_marketplace_linkwarden_menu"
  [63]="files_media|luopo_app_marketplace_umami_menu"
  [64]="files_media|luopo_app_marketplace_siyuan_menu"
  [65]="files_media|luopo_app_marketplace_karakeep_menu"
  [66]="ai_productivity|luopo_app_marketplace_it_tools_menu"
  [67]="ai_productivity|luopo_app_marketplace_stirling_pdf_menu"
  [68]="ai_productivity|luopo_app_marketplace_drawio_menu"
  [69]="network_security|luopo_app_marketplace_librespeed_menu"
  [71]="files_media|luopo_app_marketplace_gitea_menu"
)

luopo_app_marketplace_load_native_apps() {
  if declare -F luopo_app_marketplace_native_docker_app_menu >/dev/null \
    && declare -F luopo_app_marketplace_onepanel_menu >/dev/null \
    && declare -F luopo_app_marketplace_dify_menu >/dev/null \
    && declare -F luopo_app_marketplace_memos_menu >/dev/null \
    && declare -F luopo_app_marketplace_frpc_menu >/dev/null; then
    return 0
  fi

  # shellcheck disable=SC1091
  if ! source "$LUOPO_APP_MARKETPLACE_DIR/native_apps.sh"; then
    echo "应用功能模块加载失败。"
    return 1
  fi
  if ! declare -F luopo_app_marketplace_native_docker_app_menu >/dev/null; then
    echo "应用功能入口未定义。"
    return 1
  fi
}

luopo_app_marketplace_load_native_group() {
  local group="$1"
  local handler="$2"
  local native_dir="$LUOPO_APP_MARKETPLACE_DIR/native"
  local group_file=""

  if declare -F "$handler" >/dev/null; then
    return 0
  fi

  case "$group" in
    panels | files_media | network_security | ai_productivity)
      group_file="$native_dir/${group}.sh"
      ;;
    *)
      echo "未知的应用分类模块: $group"
      return 1
      ;;
  esac

  if ! declare -F luopo_app_marketplace_native_valid_port >/dev/null; then
    # shellcheck disable=SC1091
    source "$native_dir/ports.sh" || return 1
  fi
  if ! declare -F luopo_app_marketplace_native_docker_app_menu >/dev/null; then
    # shellcheck disable=SC1091
    source "$native_dir/common.sh" || return 1
  fi
  if ! declare -F luopo_app_driver_container_install >/dev/null; then
    # shellcheck disable=SC1091
    source "$native_dir/drivers.sh" || return 1
  fi
  # shellcheck disable=SC1090
  if ! source "$group_file"; then
    echo "应用分类模块加载失败: $group"
    return 1
  fi
  if ! declare -F "$handler" >/dev/null; then
    echo "应用功能入口未定义: $handler"
    return 1
  fi
}

luopo_app_marketplace_ensure_ldnmp_file_helpers() {
  if declare -F luopo_ldnmp_list_files_by_mtime >/dev/null \
    && declare -F luopo_ldnmp_latest_file >/dev/null; then
    return 0
  fi
  local root_dir
  root_dir="$(cd "$LUOPO_APP_MARKETPLACE_DIR/../../.." && pwd)"
  # shellcheck disable=SC1091
  source "$root_dir/modules/luopo/ldnmp/helpers_site.sh" || return 1
}

luopo_app_marketplace_backup_all() {
  local data_dir backup_dir backup_file temporary_file timestamp
  data_dir="${LUOPO_APP_MARKETPLACE_STATE_FILE%/*}"
  backup_dir="$(dirname "$data_dir")"

  if [[ ! -d "$data_dir" ]]; then
    echo "未检测到 $data_dir，暂无应用数据可备份。"
    return 0
  fi

  timestamp="$(date +%Y%m%d%H%M%S)"
  temporary_file="$(mktemp "$backup_dir/.luopo-app-market-${timestamp}.XXXXXX")" || return 1
  backup_file="$backup_dir/luopo-app-market-${timestamp}-${temporary_file##*.}.tar.gz"
  echo "正在备份应用市场数据..."
  if ! tar -czf "$temporary_file" -C "$backup_dir" "$(basename "$data_dir")" || ! mv -- "$temporary_file" "$backup_file"; then
    rm -f -- "$temporary_file"
    echo "备份失败，未保存不完整的备份文件。"
    return 1
  fi
  echo "备份完成: $backup_file"
}

luopo_app_marketplace_restore_all() {
  local backup_file confirm data_dir backup_dir
  data_dir="${LUOPO_APP_MARKETPLACE_STATE_FILE%/*}"
  backup_dir="$(dirname "$data_dir")"
  luopo_app_marketplace_ensure_ldnmp_file_helpers || return 1
  echo "可用备份文件:"
  luopo_ldnmp_list_files_by_mtime "$backup_dir" 'luopo-app-market-*.tar.gz'
  echo

  read -r -p "回车还原最新备份，输入备份文件路径/文件名还原指定备份，输入0取消: " backup_file || return 0
  [[ "$backup_file" == "0" ]] && return 0

  if [[ -z "$backup_file" ]]; then
    backup_file="$(luopo_ldnmp_latest_file "$backup_dir" 'luopo-app-market-*.tar.gz' || true)"
  elif [[ "$backup_file" != /* ]]; then
    backup_file="$backup_dir/$backup_file"
  fi

  if [[ -z "$backup_file" || ! -f "$backup_file" ]]; then
    echo "未找到备份文件。"
    return 0
  fi

  read -r -p "还原会覆盖 $data_dir 中同名数据，确认继续？(Y/N): " confirm || return 0
  case "$confirm" in
    [Yy])
      if ! tar -tzf "$backup_file" >/dev/null; then
        echo "备份文件不可读取或不完整，未执行还原。"
        return 1
      fi
      if ! tar -xzf "$backup_file" -C "$backup_dir"; then
        echo "还原失败，可能已有部分文件写入，请检查上方错误信息。"
        return 1
      fi
      LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY=0
      echo "还原完成: $backup_file"
      ;;
    *)
      echo "已取消"
      ;;
  esac
}

luopo_app_marketplace_dispatch_choice() {
  local choice="$1"
  local route group handler

  case "$choice" in
    0)
      return 1
      ;;
    b | 91)
      luopo_app_marketplace_backup_all
      return 0
      ;;
    r | 92)
      luopo_app_marketplace_restore_all
      return 0
      ;;
  esac

  if [[ ! "$choice" =~ ^[0-9]+$ ]]; then
    luopo_app_marketplace_invalid_choice
    return 0
  fi
  if [[ "$LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY" != "1" ]]; then
    luopo_app_marketplace_refresh_render_cache
  fi
  route="${LUOPO_APP_MARKETPLACE_ROUTES[$choice]:-}"
  if [[ -z "$route" || -z "${LUOPO_APP_MARKETPLACE_LABELS[$choice]:-}" ]]; then
    luopo_app_marketplace_invalid_choice
    return 0
  fi

  IFS='|' read -r group handler <<<"$route"
  if ! luopo_app_marketplace_load_native_group "$group" "$handler"; then
    return 0
  fi
  "$handler"
  return 0
}
