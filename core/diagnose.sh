#!/usr/bin/env bash
set -euo pipefail

collect_diagnostics() {
  local root_dir out_dir ts tmp_dir tmp_archive final_archive action_log error_log version_str

  root_dir="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
  out_dir="${LUOPO_BACKUP_DIR:-/tmp}"
  action_log="${ACTION_LOG:-$root_dir/logs/action.log}"
  error_log="${ERROR_LOG:-$root_dir/logs/error.log}"

  mkdir -p "$out_dir" || return 1
  ts="$(date +%Y%m%d-%H%M%S)"
  tmp_dir="$(mktemp -d)" || return 1
  tmp_archive="$(mktemp "$out_dir/.toolkit-diagnostics-${ts}.XXXXXX")" || {
    rm -rf -- "$tmp_dir"
    return 1
  }
  final_archive="$out_dir/toolkit-diagnostics-${ts}.tar.gz"

  if declare -F get_toolkit_version >/dev/null; then
    version_str="$(get_toolkit_version)"
  elif [[ -f "$root_dir/VERSION" ]]; then
    version_str="$(tr -d '[:space:]' <"$root_dir/VERSION")"
  else
    version_str="dev"
  fi

  {
    printf 'LuoPo VPS Toolkit Diagnostics\n'
    printf 'Version: %s\n' "$version_str"
    printf 'Date: %s\n' "$(date '+%F %T %Z' 2>/dev/null || echo unknown)"
    printf '\n=== uname -a ===\n'
    uname -a 2>/dev/null || true
    printf '\n=== df -h ===\n'
    df -h 2>/dev/null || true
    printf '\n=== free -m ===\n'
    LC_ALL=C free -m 2>/dev/null || true
  } >"$tmp_dir/system-summary.txt"

  if [[ -r /etc/os-release ]]; then
    cp -f /etc/os-release "$tmp_dir/os-release" 2>/dev/null || true
  fi
  if [[ -r "$action_log" ]]; then
    cp -f "$action_log" "$tmp_dir/action.log" 2>/dev/null || true
  fi
  if [[ -r "$error_log" ]]; then
    cp -f "$error_log" "$tmp_dir/error.log" 2>/dev/null || true
  fi
  if command -v journalctl >/dev/null 2>&1; then
    journalctl -n 100 --no-pager >"$tmp_dir/journal-tail.log" 2>/dev/null || true
  fi

  if ! tar -czf "$tmp_archive" -C "$tmp_dir" . || ! mv -f -- "$tmp_archive" "$final_archive"; then
    rm -f -- "$tmp_archive"
    rm -rf -- "$tmp_dir"
    echo "诊断包生成失败。" >&2
    return 1
  fi

  rm -rf -- "$tmp_dir"
  echo "诊断包已生成: $final_archive"
}
