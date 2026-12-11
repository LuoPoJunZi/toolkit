#!/usr/bin/env bash
set -euo pipefail

LUOPO_LDNMP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/actions_sites.sh"
# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/actions_proxy.sh"
# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/actions_maintenance.sh"

luopo_ldnmp_dispatch_choice() {
  local choice="$1" row handler
  [[ "$choice" == 0 ]] && return 1

  for row in "${LUOPO_LDNMP_ITEMS[@]}"; do
    [[ "${row%%|*}" == "$choice" && "$choice" =~ ^[0-9]+$ ]] || continue
    IFS='|' read -r _ _ handler <<<"$row"
    "$handler"
    return 0
  done

  luopo_ldnmp_invalid_choice
  return 0
}
