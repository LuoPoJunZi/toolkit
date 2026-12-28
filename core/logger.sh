#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
ACTION_LOG="${ACTION_LOG:-${LUOPO_LOG_DIR:-$ROOT_DIR/logs}/action.log}"
ERROR_LOG="${ERROR_LOG:-${LUOPO_LOG_DIR:-$ROOT_DIR/logs}/error.log}"
LUOPO_LOG_MAX_BYTES="${LUOPO_LOG_MAX_BYTES:-1048576}"

_luopo_write_log() {
  local log_file="$1"
  shift
  local log_dir size

  log_dir="$(dirname "$log_file")"
  mkdir -p "$log_dir" 2>/dev/null || return 0

  if [[ -f "$log_file" ]]; then
    size="$(wc -c <"$log_file" 2>/dev/null | tr -d '[:space:]')"
    if [[ "$size" =~ ^[0-9]+$ ]] && ((size > LUOPO_LOG_MAX_BYTES)); then
      mv -f "$log_file" "${log_file}.1" 2>/dev/null || true
    fi
  fi

  printf '[%s] %s\n' "$(date '+%F %T')" "$*" >>"$log_file"
}

log_action() {
  _luopo_write_log "$ACTION_LOG" "$*"
}

log_error() {
  _luopo_write_log "$ERROR_LOG" "$*"
}
