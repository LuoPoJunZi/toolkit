#!/usr/bin/env bash
set -euo pipefail

_luopo_active_pkg_mgr() {
  if [[ -n "${LUOPO_PKG_MGR_OVERRIDE:-}" ]]; then
    printf '%s\n' "$LUOPO_PKG_MGR_OVERRIDE"
    return 0
  fi
  if [[ -n "${LUOPO_PKG_MGR:-}" && "$LUOPO_PKG_MGR" != "unknown" ]]; then
    printf '%s\n' "$LUOPO_PKG_MGR"
    return 0
  fi
  if declare -F luopo_detect_pkg_mgr >/dev/null; then
    luopo_detect_pkg_mgr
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

_luopo_apt_cmd() {
  if command -v apt-get >/dev/null 2>&1; then
    printf 'apt-get\n'
  else
    printf 'apt\n'
  fi
}

luopo_fix_dpkg_safe() {
  if ! command -v dpkg >/dev/null 2>&1; then
    return 0
  fi
  if command -v pgrep >/dev/null 2>&1; then
    if pgrep -x apt >/dev/null 2>&1 \
      || pgrep -x apt-get >/dev/null 2>&1 \
      || pgrep -x dpkg >/dev/null 2>&1; then
      echo "检测到包管理器正在运行，跳过锁清理。" >&2
      return 0
    fi
  fi
  rm -f /var/lib/dpkg/lock-frontend /var/lib/dpkg/lock
  DEBIAN_FRONTEND=noninteractive dpkg --configure -a
}

fix_dpkg() {
  luopo_fix_dpkg_safe "$@"
}

luopo_pkg_is_present() {
  local package="$1"
  local probe=""

  case "$package" in
    dnsutils | bind-utils) probe="dig" ;;
    net-tools) probe="netstat" ;;
    iproute2) probe="ss" ;;
    openssh-client) probe="ssh" ;;
    cron | cronie | dcron) probe="crontab" ;;
    xz-utils) probe="xz" ;;
    ca-certificates)
      [[ -d /etc/ssl/certs ]] && return 0
      return 1
      ;;
    *) probe="$package" ;;
  esac

  command -v "$probe" >/dev/null 2>&1
}

_luopo_collect_pkg_tokens() {
  local -n _luopo_pkg_out="$1"
  shift
  local arg token
  local -a parts=()

  _luopo_pkg_out=()
  for arg in "$@"; do
    read -r -a parts <<<"$arg"
    for token in "${parts[@]}"; do
      if [[ "$token" == -* || ! "$token" =~ ^[a-zA-Z0-9.+_:@/-]+$ ]]; then
        echo "非法的软件包名称: $token" >&2
        return 1
      fi
      _luopo_pkg_out+=("$token")
    done
  done

  if ((${#_luopo_pkg_out[@]} == 0)); then
    echo "未提供软件包参数!" >&2
    return 1
  fi
}

_luopo_pkg_install_batch() {
  local mgr="$1"
  shift
  local apt_bin
  case "$mgr" in
    apt)
      apt_bin="$(_luopo_apt_cmd)"
      DEBIAN_FRONTEND=noninteractive "$apt_bin" install -y "$@"
      ;;
    dnf)
      dnf install -y "$@"
      ;;
    yum)
      yum install -y "$@"
      ;;
    apk)
      apk add "$@"
      ;;
    pacman)
      pacman -S --noconfirm "$@"
      ;;
    zypper)
      zypper install -y "$@"
      ;;
    opkg)
      opkg install "$@"
      ;;
    pkg)
      pkg install -y "$@"
      ;;
    *)
      echo "未知的包管理器!" >&2
      return 1
      ;;
  esac
}

luopo_pkg_install() {
  local mgr package apt_bin failed=0
  local -a requested=() missing_pkgs=()

  if (($# == 0)); then
    echo "未提供软件包参数!" >&2
    return 1
  fi

  _luopo_collect_pkg_tokens requested "$@" || return 1

  for package in "${requested[@]}"; do
    if luopo_pkg_is_present "$package"; then
      continue
    fi
    missing_pkgs+=("$package")
  done

  if ((${#missing_pkgs[@]} == 0)); then
    return 0
  fi

  mgr="$(_luopo_active_pkg_mgr)"
  printf '%b正在安装 %s...%b\n' "${gl_kjlan:-}" "${missing_pkgs[*]}" "${gl_bai:-}"

  case "$mgr" in
    apt)
      apt_bin="$(_luopo_apt_cmd)"
      DEBIAN_FRONTEND=noninteractive "$apt_bin" update -y || return 1
      ;;
    dnf | yum)
      case "${LUOPO_OS_ID:-}" in
        centos | rhel | rocky | almalinux | ol | alinux | anolis | tencentos | opencloudos)
          "$mgr" install -y epel-release || true
          ;;
      esac
      ;;
    apk)
      apk update || return 1
      ;;
    pacman) ;;
    zypper)
      zypper refresh || return 1
      ;;
    opkg)
      opkg update || return 1
      ;;
    pkg)
      pkg update || return 1
      ;;
    *)
      echo "未知的包管理器!" >&2
      return 1
      ;;
  esac

  if _luopo_pkg_install_batch "$mgr" "${missing_pkgs[@]}"; then
    return 0
  fi

  if ((${#missing_pkgs[@]} == 1)); then
    return 1
  fi

  for package in "${missing_pkgs[@]}"; do
    if ! _luopo_pkg_install_batch "$mgr" "$package"; then
      echo "软件包安装失败: $package" >&2
      failed=1
    fi
  done
  return "$failed"
}

luopo_pkg_remove() {
  local mgr apt_bin
  local -a requested=()

  if (($# == 0)); then
    echo "未提供软件包参数!" >&2
    return 1
  fi

  _luopo_collect_pkg_tokens requested "$@" || return 1
  mgr="$(_luopo_active_pkg_mgr)"
  printf '%b正在卸载 %s...%b\n' "${gl_kjlan:-}" "${requested[*]}" "${gl_bai:-}"

  case "$mgr" in
    apt)
      apt_bin="$(_luopo_apt_cmd)"
      DEBIAN_FRONTEND=noninteractive "$apt_bin" purge -y "${requested[@]}"
      ;;
    dnf)
      dnf remove -y "${requested[@]}"
      ;;
    yum)
      yum remove -y "${requested[@]}"
      ;;
    apk)
      apk del "${requested[@]}"
      ;;
    pacman)
      pacman -Rns --noconfirm "${requested[@]}"
      ;;
    zypper)
      zypper remove -y "${requested[@]}"
      ;;
    opkg)
      opkg remove "${requested[@]}"
      ;;
    pkg)
      pkg delete -y "${requested[@]}"
      ;;
    *)
      echo "未知的包管理器!" >&2
      return 1
      ;;
  esac
}

luopo_install_package() {
  if (($# > 0)) && [[ "$1" == -* ]]; then
    command install "$@"
    return $?
  fi
  luopo_pkg_install "$@"
}

luopo_remove_package() {
  luopo_pkg_remove "$@"
}

luopo_system_update_all() {
  local mgr apt_bin
  mgr="$(_luopo_active_pkg_mgr)"
  printf '%b正在系统更新...%b\n' "${gl_kjlan:-}" "${gl_bai:-}"

  case "$mgr" in
    apt)
      apt_bin="$(_luopo_apt_cmd)"
      luopo_fix_dpkg_safe
      DEBIAN_FRONTEND=noninteractive "$apt_bin" update -y
      DEBIAN_FRONTEND=noninteractive "$apt_bin" full-upgrade -y
      ;;
    dnf)
      dnf -y update
      ;;
    yum)
      yum -y update
      ;;
    apk)
      apk update
      apk upgrade
      ;;
    pacman)
      pacman -Syu --noconfirm
      ;;
    zypper)
      zypper refresh
      zypper update -y
      ;;
    opkg)
      opkg update
      ;;
    pkg)
      pkg update
      pkg upgrade -y
      ;;
    *)
      echo "未知的包管理器!" >&2
      return 1
      ;;
  esac
}

linux_update() {
  luopo_system_update_all "$@"
}

luopo_system_cleanup_all() {
  local mgr apt_bin
  mgr="$(_luopo_active_pkg_mgr)"
  printf '%b正在系统清理...%b\n' "${gl_kjlan:-}" "${gl_bai:-}"

  case "$mgr" in
    apt)
      apt_bin="$(_luopo_apt_cmd)"
      luopo_fix_dpkg_safe
      DEBIAN_FRONTEND=noninteractive "$apt_bin" autoremove --purge -y
      DEBIAN_FRONTEND=noninteractive "$apt_bin" clean -y
      DEBIAN_FRONTEND=noninteractive "$apt_bin" autoclean -y
      ;;
    dnf)
      dnf autoremove -y
      dnf clean all
      ;;
    yum)
      yum autoremove -y
      yum clean all
      ;;
    apk)
      apk cache clean || true
      rm -rf /var/cache/apk/* 2>/dev/null || true
      ;;
    pacman)
      pacman -Sc --noconfirm
      ;;
    zypper)
      zypper clean --all
      ;;
    opkg | pkg) ;;
    *)
      echo "未知的包管理器!" >&2
      return 1
      ;;
  esac

  if command -v journalctl >/dev/null 2>&1; then
    journalctl --rotate >/dev/null 2>&1 || true
    journalctl --vacuum-size=500M >/dev/null 2>&1 || true
  fi
}

linux_clean() {
  luopo_system_cleanup_all "$@"
}
