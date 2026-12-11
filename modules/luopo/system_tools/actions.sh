#!/usr/bin/env bash
set -euo pipefail

LUOPO_SYSTEM_TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$LUOPO_SYSTEM_TOOLS_DIR/../../.." && pwd)"

# shellcheck disable=SC1091
source "$ROOT_DIR/modules/luopo/bbr_management/menu.sh"
# shellcheck disable=SC1091
source "$LUOPO_SYSTEM_TOOLS_DIR/actions_access.sh"
# shellcheck disable=SC1091
source "$LUOPO_SYSTEM_TOOLS_DIR/actions_operations.sh"
# shellcheck disable=SC1091
source "$LUOPO_SYSTEM_TOOLS_DIR/actions_misc.sh"

luopo_system_tools_dispatch_choice() {
  local choice="$1" row handler
  [[ "$choice" == 0 ]] && return 1

  for row in "${LUOPO_SYSTEM_TOOLS_ITEMS[@]}"; do
    [[ "${row%%|*}" == "$choice" && "$choice" =~ ^[0-9]+$ ]] || continue
    IFS='|' read -r _ _ handler <<<"$row"
    "$handler"
    return 0
  done

  luopo_system_tools_invalid_choice
  return 0
}
