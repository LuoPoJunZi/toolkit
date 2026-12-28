#!/usr/bin/env bash
set -euo pipefail

LUOPO_CORE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_CORE_DIR/paths.sh"
# shellcheck disable=SC1091
source "$LUOPO_CORE_DIR/pkg.sh"
# shellcheck disable=SC1091
source "$LUOPO_CORE_DIR/firewall.sh"
# shellcheck disable=SC1091
source "$LUOPO_CORE_DIR/ssh_system.sh"
# shellcheck disable=SC1091
source "$LUOPO_CORE_DIR/docker_runtime.sh"

gh_proxy="${gh_proxy:-https://}"

send_stats() {
  log_action "stats:$*"
  return 0
}

break_end() {
  press_enter
}

server_reboot() {
  local rboot="" prompt
  printf -v prompt '%b' "${gl_huang:-}提示: ${gl_bai:-}现在重启服务器吗？(Y/N): "
  read -r -p "$prompt" rboot || return 0
  case "$rboot" in
    [Yy])
      echo "已重启"
      reboot
      ;;
    *)
      echo "已取消"
      ;;
  esac
}
