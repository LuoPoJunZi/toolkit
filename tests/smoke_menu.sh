#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT_DIR/tests/smoke/common.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/tests/smoke/core_menu.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/tests/smoke/docker_warp.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/tests/smoke/ldnmp_workspace.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/tests/smoke/app_marketplace.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/tests/smoke/system_tools.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/tests/smoke/runtime.sh"

smoke_check_core_menu
smoke_check_docker_warp
smoke_check_ldnmp_workspace
smoke_check_app_marketplace
smoke_check_system_tools
smoke_check_runtime
