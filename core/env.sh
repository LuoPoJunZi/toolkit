#!/usr/bin/env bash
set -euo pipefail

LUOPO_OS_RELEASE_FILE="${LUOPO_OS_RELEASE_FILE:-/etc/os-release}"
LUOPO_OS_ID="${LUOPO_OS_ID:-}"
LUOPO_OS_LIKE="${LUOPO_OS_LIKE:-}"
LUOPO_OS_PRETTY="${LUOPO_OS_PRETTY:-}"
LUOPO_OS_FAMILY="${LUOPO_OS_FAMILY:-}"
LUOPO_PKG_MGR="${LUOPO_PKG_MGR:-}"
LUOPO_ARCH="${LUOPO_ARCH:-}"

require_root() {
  local uid
  uid="${EUID:-$(id -u)}"
  if [[ "$uid" -ne 0 ]]; then
    echo "请使用 root 用户运行脚本 (Please run as root)" >&2
    exit 1
  fi
}

root_use() {
  local uid
  uid="${EUID:-$(id -u)}"
  if [[ "$uid" -ne 0 ]]; then
    printf '%b提示: %b该功能需要root用户才能运行！\n' "${gl_huang:-}" "${gl_bai:-}"
    break_end
    return 1
  fi
}

luopo_detect_pkg_mgr() {
  if [[ -n "${LUOPO_PKG_MGR_OVERRIDE:-}" ]]; then
    printf '%s\n' "$LUOPO_PKG_MGR_OVERRIDE"
    return 0
  fi

  if command -v dnf >/dev/null 2>&1; then
    printf 'dnf\n'
  elif command -v yum >/dev/null 2>&1; then
    printf 'yum\n'
  elif command -v apt-get >/dev/null 2>&1 || command -v apt >/dev/null 2>&1; then
    printf 'apt\n'
  elif command -v apk >/dev/null 2>&1; then
    printf 'apk\n'
  elif command -v pacman >/dev/null 2>&1; then
    printf 'pacman\n'
  elif command -v zypper >/dev/null 2>&1; then
    printf 'zypper\n'
  elif command -v opkg >/dev/null 2>&1; then
    printf 'opkg\n'
  elif command -v pkg >/dev/null 2>&1; then
    printf 'pkg\n'
  else
    printf 'unknown\n'
  fi
}

luopo_detect_os_info() {
  local raw=""

  LUOPO_OS_ID=""
  LUOPO_OS_LIKE=""
  LUOPO_OS_PRETTY=""
  LUOPO_OS_FAMILY="unsupported"
  LUOPO_PKG_MGR="$(luopo_detect_pkg_mgr)"
  LUOPO_ARCH="$(uname -m 2>/dev/null || echo unknown)"

  if [[ -r "$LUOPO_OS_RELEASE_FILE" ]]; then
    raw="$(
      ID=""
      ID_LIKE=""
      PRETTY_NAME=""
      NAME=""
      # shellcheck disable=SC1090
      source "$LUOPO_OS_RELEASE_FILE" >/dev/null 2>&1 || true
      id_val="${ID:-}"
      like_val="${ID_LIKE:-}"
      pretty_val="${PRETTY_NAME:-${NAME:-}}"
      id_val="${id_val//$'\r'/}"
      id_val="${id_val//$'\n'/}"
      id_val="${id_val//|/ }"
      like_val="${like_val//$'\r'/}"
      like_val="${like_val//$'\n'/}"
      like_val="${like_val//|/ }"
      pretty_val="${pretty_val//$'\r'/}"
      pretty_val="${pretty_val//$'\n'/}"
      pretty_val="${pretty_val//|/ }"
      printf '%s|%s|%s\n' "$id_val" "$like_val" "$pretty_val"
    )"
    IFS='|' read -r LUOPO_OS_ID LUOPO_OS_LIKE LUOPO_OS_PRETTY <<<"$raw"
  fi

  case "$LUOPO_OS_ID" in
    ubuntu | debian | kali | linuxmint | pop | raspbian | deepin | uos)
      LUOPO_OS_FAMILY="debian"
      ;;
    centos | rhel | rocky | almalinux | fedora | amzn | ol | alinux | anolis | tencentos | opencloudos | openeuler)
      LUOPO_OS_FAMILY="rhel"
      ;;
    alpine)
      LUOPO_OS_FAMILY="alpine"
      ;;
    arch | manjaro | endeavouros)
      LUOPO_OS_FAMILY="arch"
      ;;
    opensuse* | sles)
      LUOPO_OS_FAMILY="suse"
      ;;
    openwrt)
      LUOPO_OS_FAMILY="openwrt"
      ;;
    freebsd)
      LUOPO_OS_FAMILY="freebsd"
      ;;
    *)
      case "$LUOPO_OS_LIKE" in
        *debian* | *ubuntu*)
          LUOPO_OS_FAMILY="debian"
          ;;
        *rhel* | *fedora* | *centos*)
          LUOPO_OS_FAMILY="rhel"
          ;;
        *arch*)
          LUOPO_OS_FAMILY="arch"
          ;;
        *suse*)
          LUOPO_OS_FAMILY="suse"
          ;;
        *)
          case "$LUOPO_PKG_MGR" in
            apt) LUOPO_OS_FAMILY="debian" ;;
            dnf | yum) LUOPO_OS_FAMILY="rhel" ;;
            apk) LUOPO_OS_FAMILY="alpine" ;;
            pacman) LUOPO_OS_FAMILY="arch" ;;
            zypper) LUOPO_OS_FAMILY="suse" ;;
            opkg) LUOPO_OS_FAMILY="openwrt" ;;
            pkg) LUOPO_OS_FAMILY="freebsd" ;;
            *) LUOPO_OS_FAMILY="unsupported" ;;
          esac
          ;;
      esac
      ;;
  esac
}

detect_os() {
  luopo_detect_os_info
  if [[ "$LUOPO_OS_FAMILY" != "unsupported" ]]; then
    echo "${LUOPO_OS_ID:-$LUOPO_OS_FAMILY}"
    return 0
  fi
  echo "unsupported"
  echo "警告: 未识别的操作系统或包管理器，部分功能可能不可用。" >&2
  return 1
}
