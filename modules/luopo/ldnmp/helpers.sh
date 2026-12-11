#!/usr/bin/env bash
set -euo pipefail

LUOPO_LDNMP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$LUOPO_LDNMP_DIR/../../.." && pwd)"

# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/helpers_install.sh"
# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/helpers_runtime.sh"
# shellcheck disable=SC1091
source "$LUOPO_LDNMP_DIR/helpers_site.sh"

luopo_ldnmp_bootstrap() {
  return 0
}

luopo_ldnmp_invalid_choice() {
  echo "无效的输入!"
  press_enter
}
