#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

LANG_CHOICE="${LANG_CHOICE:-zh}"
if [[ "${1:-}" == "--lang" && $# -ge 2 ]]; then
  LANG_CHOICE="$2"
  shift 2
elif [[ "${1:-}" == "en" || "${1:-}" == "zh" ]]; then
  LANG_CHOICE="$1"
  shift
fi

COMMAND="${1:-}"
if [[ "$COMMAND" == "rsync_run" ]]; then
  shift || true
  LANG_CHOICE="zh"
fi

if [[ "$LANG_CHOICE" == "en" ]]; then
  # shellcheck disable=SC1091
  source "$ROOT_DIR/lang/en_US.sh"
else
  # shellcheck disable=SC1091
  source "$ROOT_DIR/lang/zh_CN.sh"
fi
# shellcheck disable=SC1091
source "$ROOT_DIR/core/menu.sh"

if [[ "$COMMAND" == "rsync_run" ]]; then
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/system_tools/menu.sh"
  luopo_system_tools_rsync_run_task push "${1:-}"
  exit 0
fi

if (($# > 0)); then
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/cli.sh"
  luopo_dispatch_cli "$@"
  exit $?
fi

main_menu
