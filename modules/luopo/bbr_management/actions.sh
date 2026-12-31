#!/usr/bin/env bash
set -euo pipefail

luopo_bbr_enable_alpine() {
  clear
  send_stats "开启BBR"
  set +e
  bbr_on
  set -e
  luopo_bbr_finish
  return 0
}

luopo_bbr_disable_alpine() {
  clear
  send_stats "关闭BBR"
  set +e
  bbr_off
  set -e
  luopo_bbr_finish
  return 0
}

luopo_bbr_install_xanmod() {
  local arch level tmp_key keyring list_file pkg_name
  root_use || return 1
  detect_os >/dev/null || true
  arch="$(uname -m 2>/dev/null || echo unknown)"

  if [[ "$arch" == "aarch64" || "$arch" == "arm64" ]]; then
    echo "检测到 ARM64 架构，直接启用系统内核原生 BBR。"
    bbr_on || true
    echo "当前算法: $(luopo_bbr_current_algorithms)"
    luopo_bbr_finish
    return 0
  fi

  if [[ "${LUOPO_OS_ID:-}" != "debian" && "${LUOPO_OS_ID:-}" != "ubuntu" ]]; then
    echo "XanMod BBRv3 内核安装仅支持 Debian / Ubuntu x86_64 系统。" >&2
    luopo_bbr_finish
    return 1
  fi

  if ! ui_confirm_yn "将安装 XanMod BBRv3 内核并启用 BBR，建议提前备份数据，确认继续？"; then
    echo "已取消"
    return 0
  fi

  check_disk_space 3 || {
    luopo_bbr_finish
    return 1
  }
  check_swap || true
  luopo_install_package curl gnupg ca-certificates || {
    luopo_bbr_finish
    return 1
  }

  level="$(luopo_bbr_detect_x86_64_level)"
  pkg_name="linux-xanmod-x64v${level}"
  keyring="/usr/share/keyrings/xanmod-archive-keyring.gpg"
  list_file="/etc/apt/sources.list.d/xanmod-release.list"

  tmp_key="$(mktemp)" || return 1
  if ! curl -fsSL "https://dl.xanmod.org/archive.key" -o "$tmp_key" \
    && ! curl -fsSL "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/main/archive.key" -o "$tmp_key"; then
    rm -f -- "$tmp_key"
    echo "XanMod GPG 公钥下载失败。" >&2
    luopo_bbr_finish
    return 1
  fi
  gpg --dearmor --yes -o "$keyring" "$tmp_key" || {
    rm -f -- "$tmp_key"
    echo "XanMod GPG 公钥导入失败。" >&2
    luopo_bbr_finish
    return 1
  }
  rm -f -- "$tmp_key"

  printf 'deb [signed-by=%s] http://deb.xanmod.org releases main\n' "$keyring" >"$list_file"
  if ! apt-get update -y || ! apt-get install -y "$pkg_name"; then
    rm -f -- "$list_file"
    echo "XanMod 内核安装失败: $pkg_name" >&2
    luopo_bbr_finish
    return 1
  fi
  rm -f -- "$list_file"
  bbr_on || true
  echo "XanMod 内核 (${pkg_name}) 已安装并启用 BBR，重启后生效。"
  server_reboot
}

luopo_bbr_remove_xanmod() {
  local boot_dir img base non_xanmod=0
  root_use || return 1
  boot_dir="${LUOPO_BOOT_DIR:-/boot}"

  for img in "${boot_dir}"/vmlinuz-*; do
    [[ -e "$img" ]] || continue
    base="$(basename "$img")"
    if [[ "$base" != *xanmod* ]]; then
      ((non_xanmod += 1))
    fi
  done

  if ((non_xanmod == 0)); then
    echo "安全保护: 未在 ${boot_dir} 中检测到其他非 XanMod 内核镜像，拒绝卸载以免系统无法启动。" >&2
    luopo_bbr_finish
    return 1
  fi

  if ! ui_confirm_yn "确认卸载 XanMod BBRv3 内核并更新 GRUB 启动项？"; then
    echo "已取消"
    return 0
  fi

  if command -v apt-get >/dev/null 2>&1; then
    apt-get purge -y 'linux-*xanmod*' || return 1
  fi
  if command -v update-grub >/dev/null 2>&1; then
    update-grub || true
  fi
  echo "XanMod 内核已卸载，重启后生效。"
  server_reboot
}
