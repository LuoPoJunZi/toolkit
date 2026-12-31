#!/usr/bin/env bash
set -euo pipefail

LUOPO_APP_MARKETPLACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$LUOPO_APP_MARKETPLACE_DIR/../../.." && pwd)"

# shellcheck disable=SC1091
source "$ROOT_DIR/modules/luopo/ldnmp/helpers.sh"

LUOPO_APP_MARKETPLACE_STATE_FILE="/home/docker/appno.txt"

# Modules are sourced inside the lazy loader; cache arrays must outlive it.
# Only retain genuinely retired legacy IDs that do not collide with active apps.
declare -gA LUOPO_APP_MARKETPLACE_LEGACY_IDS=(
  [10]="60"
  [15]="80"
  [18]="83"
  [29]="46"
  [30]="48"
  [31]="85"
  [41]="40"
  [51]="47"
  [61]="20"
  [63]="81"
  [64]="82"
  [65]="84"
)
declare -gA LUOPO_APP_MARKETPLACE_LABELS=()
declare -gA LUOPO_APP_MARKETPLACE_INSTALLED_IDS=()
LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY=0
LUOPO_APP_MARKETPLACE_ACCESS_CACHE_READY=0
LUOPO_APP_MARKETPLACE_ACCESS_IPV4=""
LUOPO_APP_MARKETPLACE_ACCESS_IPV6=""
LUOPO_APP_MARKETPLACE_STATE_LOCK_FD=""

luopo_app_marketplace_bootstrap() {
  return 0
}

luopo_app_marketplace_ip_address() {
  luopo_ip_address
}

luopo_app_marketplace_cached_ip_address() {
  if [[ "$LUOPO_APP_MARKETPLACE_ACCESS_CACHE_READY" != "1" ]]; then
    luopo_app_marketplace_ip_address
    LUOPO_APP_MARKETPLACE_ACCESS_IPV4="${ipv4_address:-}"
    LUOPO_APP_MARKETPLACE_ACCESS_IPV6="${ipv6_address:-}"
    LUOPO_APP_MARKETPLACE_ACCESS_CACHE_READY=1
  fi
  ipv4_address="$LUOPO_APP_MARKETPLACE_ACCESS_IPV4"
  ipv6_address="$LUOPO_APP_MARKETPLACE_ACCESS_IPV6"
}

luopo_app_marketplace_state_lock_open() {
  local lock_file="${LUOPO_APP_MARKETPLACE_STATE_FILE}.lock"
  exec {LUOPO_APP_MARKETPLACE_STATE_LOCK_FD}>"$lock_file" || return 1
  if command -v flock >/dev/null 2>&1; then
    flock -x "$LUOPO_APP_MARKETPLACE_STATE_LOCK_FD" || {
      eval "exec ${LUOPO_APP_MARKETPLACE_STATE_LOCK_FD}>&-"
      LUOPO_APP_MARKETPLACE_STATE_LOCK_FD=""
      return 1
    }
  fi
}

luopo_app_marketplace_state_lock_close() {
  if [[ -n "$LUOPO_APP_MARKETPLACE_STATE_LOCK_FD" ]]; then
    if command -v flock >/dev/null 2>&1; then
      flock -u "$LUOPO_APP_MARKETPLACE_STATE_LOCK_FD" || true
    fi
    eval "exec ${LUOPO_APP_MARKETPLACE_STATE_LOCK_FD}>&-"
    LUOPO_APP_MARKETPLACE_STATE_LOCK_FD=""
  fi
}

luopo_app_marketplace_add_yuming() {
  luopo_app_marketplace_ip_address
  echo -e "先将域名解析到本机IP: ${gl_huang}${ipv4_address:-}  ${ipv6_address:-}${gl_bai}"
  read -r -p "请输入你的IP或者解析过的域名（输入0取消）: " yuming || return 1
  [[ -n "${yuming:-}" && "$yuming" != "0" ]] || return 1
}

luopo_app_marketplace_confirm_uninstall() {
  ui_confirm_yn "确认卸载 $1 并删除应用数据？"
}

luopo_app_marketplace_block_container_port() {
  luopo_docker_block_container_port "$@"
}

luopo_app_marketplace_clear_container_rules() {
  luopo_docker_allow_container_port "$@"
}

luopo_app_marketplace_delete_proxy_domain() {
  local target_domain="$1"
  rm -f "/home/web/conf.d/${target_domain}.conf"
  rm -f "/home/web/certs/${target_domain}_key.pem"
  rm -f "/home/web/certs/${target_domain}_cert.pem"
  docker exec nginx nginx -s reload >/dev/null 2>&1 || true
}

luopo_app_marketplace_refresh_render_cache() {
  local item number label
  LUOPO_APP_MARKETPLACE_LABELS=()
  LUOPO_APP_MARKETPLACE_INSTALLED_IDS=()

  for item in "${LUOPO_APP_MARKETPLACE_ITEMS[@]}"; do
    IFS='|' read -r number label <<<"$item"
    LUOPO_APP_MARKETPLACE_LABELS["$number"]="$label"
  done

  if [[ -f "$LUOPO_APP_MARKETPLACE_STATE_FILE" ]]; then
    while IFS= read -r number || [[ -n "$number" ]]; do
      [[ "$number" =~ ^[0-9]+$ ]] || continue
      LUOPO_APP_MARKETPLACE_INSTALLED_IDS["$number"]=1
    done <"$LUOPO_APP_MARKETPLACE_STATE_FILE"
  fi

  LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY=1
}

luopo_app_marketplace_safe_legacy_id() {
  local app_id="$1"
  local legacy_id
  if [[ "$LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY" != "1" ]]; then
    luopo_app_marketplace_refresh_render_cache
  fi
  legacy_id="${LUOPO_APP_MARKETPLACE_LEGACY_IDS[$app_id]:-}"
  if [[ -n "$legacy_id" && -z "${LUOPO_APP_MARKETPLACE_LABELS[$legacy_id]:-}" ]]; then
    printf '%s\n' "$legacy_id"
  fi
}

luopo_app_marketplace_is_installed() {
  local number="$1"
  local legacy_number
  if [[ "$LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY" != "1" ]]; then
    luopo_app_marketplace_refresh_render_cache
  fi
  if [[ -n "${LUOPO_APP_MARKETPLACE_INSTALLED_IDS[$number]+x}" ]]; then
    return 0
  fi

  legacy_number="$(luopo_app_marketplace_safe_legacy_id "$number")"
  [[ -n "$legacy_number" && -n "${LUOPO_APP_MARKETPLACE_INSTALLED_IDS[$legacy_number]+x}" ]]
}

luopo_app_marketplace_render_cell() {
  local key="$1"
  local color label

  if [[ "$LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY" != "1" ]]; then
    luopo_app_marketplace_refresh_render_cache
  fi
  label="${LUOPO_APP_MARKETPLACE_LABELS[$key]:-}"
  [[ -n "$label" ]] || return 1
  color="$gl_bai"
  if [[ "$key" =~ ^[0-9]+$ ]] && luopo_app_marketplace_is_installed "$key"; then
    color="$gl_lv"
  fi
  printf "%b%-4s %b%s%b" "$gl_kjlan" "${key}." "$color" "$label" "$gl_bai"
}

luopo_app_marketplace_invalid_choice() {
  echo "无效的输入!"
  press_enter
}
