#!/usr/bin/env bash
set -euo pipefail

# Disk partition, mount, format, and health menu.

luopo_system_tools_fstab_remove_entry() {
  local uuid="${1:-}"
  local mount_point="${2:-}"
  local fstab_file tmp_file
  fstab_file="${LUOPO_FSTAB_FILE:-/etc/fstab}"
  [[ -f "$fstab_file" ]] || return 0
  if [[ -z "$uuid" && -z "$mount_point" ]]; then
    return 0
  fi

  tmp_file="$(mktemp)" || return 1
  if ! awk -v u="${uuid:+UUID=$uuid}" -v mp="$mount_point" '
    (u != "" && $1 == u) || (mp != "" && $2 == mp) { next }
    { print }
  ' "$fstab_file" >"$tmp_file"; then
    rm -f -- "$tmp_file"
    return 1
  fi
  cat "$tmp_file" >"$fstab_file" || {
    rm -f -- "$tmp_file"
    return 1
  }
  rm -f -- "$tmp_file"
}

luopo_system_tools_disk_list_partitions() {
  echo "可用的硬盘分区:"
  lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT | grep -vE 'sr|loop' || true
}

luopo_system_tools_disk_list_mounted() {
  echo "已挂载的分区:"
  df -h | grep -vE 'tmpfs|udev|overlay' || true
}

luopo_system_tools_disk_mount_partition() {
  local partition device mount_point uuid fstype fstab_file
  fstab_file="${LUOPO_FSTAB_FILE:-/etc/fstab}"

  send_stats "挂载分区"
  read -r -p "请输入要挂载的分区名称（例如 sda1，输入0取消）: " partition || return 0
  [[ "$partition" == "0" ]] && return 0
  device="/dev/$partition"
  mount_point="/mnt/$partition"

  if [[ -z "$partition" || ! -b "$device" ]]; then
    echo "分区不存在。"
    return 1
  fi
  if findmnt -rn -S "$device" >/dev/null 2>&1; then
    echo "分区已经挂载。"
    return 1
  fi

  uuid="$(blkid -s UUID -o value "$device" 2>/dev/null || true)"
  fstype="$(blkid -s TYPE -o value "$device" 2>/dev/null || true)"
  if [[ -z "$uuid" || -z "$fstype" ]]; then
    echo "无法获取 UUID 或文件系统类型。"
    return 1
  fi

  mkdir -p "$mount_point"
  if ! mount "$device" "$mount_point"; then
    echo "分区挂载失败。"
    rmdir "$mount_point" 2>/dev/null || true
    return 1
  fi

  echo "分区已挂载到 $mount_point"
  if awk -v uuid="UUID=$uuid" -v mp="$mount_point" \
    '$1 == uuid || $2 == mp { found = 1; exit } END { exit !found }' \
    "$fstab_file" 2>/dev/null; then
    echo "${fstab_file} 中已存在该分区记录，跳过写入。"
    return 0
  fi
  printf 'UUID=%s %s %s defaults,nofail 0 2\n' "$uuid" "$mount_point" "$fstype" >>"$fstab_file"
  echo "已写入 ${fstab_file}，实现持久化挂载。"
}

luopo_system_tools_disk_unmount_partition() {
  local partition device mount_point uuid

  send_stats "卸载分区"
  read -r -p "请输入要卸载的分区名称（例如 sda1，输入0取消）: " partition || return 0
  [[ "$partition" == "0" ]] && return 0
  device="/dev/$partition"
  if [[ -z "$partition" || ! -b "$device" ]]; then
    echo "分区不存在。"
    return 1
  fi

  mount_point="$(findmnt -rn -S "$device" -o TARGET 2>/dev/null || true)"
  if [[ -z "$mount_point" ]]; then
    echo "分区未挂载。"
    return 1
  fi
  if [[ "$mount_point" == "/" || "$mount_point" == "/boot" || "$mount_point" == "/boot/efi" ]]; then
    echo "安全保护: 禁止卸载系统关键挂载点 ${mount_point}。" >&2
    return 1
  fi

  uuid="$(blkid -s UUID -o value "$device" 2>/dev/null || true)"
  if umount "$device"; then
    luopo_system_tools_fstab_remove_entry "$uuid" "$mount_point" || true
    rmdir "$mount_point" 2>/dev/null || true
    echo "分区卸载成功并已清理 fstab 记录: $mount_point"
  else
    echo "分区卸载失败。"
    return 1
  fi
}

luopo_system_tools_disk_format_partition() {
  local partition device fs_choice fs_type old_uuid mount_point

  send_stats "格式化分区"
  read -r -p "请输入要格式化的分区名称（例如 sda1，输入0取消）: " partition || return 0
  [[ "$partition" == "0" ]] && return 0
  device="/dev/$partition"
  if [[ -z "$partition" || ! -b "$device" ]]; then
    echo "分区不存在。"
    return 1
  fi
  mount_point="$(findmnt -rn -S "$device" -o TARGET 2>/dev/null || true)"
  if [[ "$mount_point" == "/" || "$mount_point" == "/boot" || "$mount_point" == "/boot/efi" ]]; then
    echo "安全保护: 严禁格式化系统关键分区 (${mount_point})。" >&2
    return 1
  fi
  if [[ -n "$mount_point" ]]; then
    echo "分区当前挂载在 ${mount_point}，请先卸载。"
    return 1
  fi

  echo "请选择文件系统类型: 1. ext4  2. xfs  3. ntfs  4. vfat"
  read -r -p "请输入你的选择: " fs_choice || return 0
  case "$fs_choice" in
    1) fs_type="ext4" ;;
    2) fs_type="xfs" ;;
    3) fs_type="ntfs" ;;
    4) fs_type="vfat" ;;
    *)
      echo "无效的选择。"
      return 1
      ;;
  esac

  if ! ui_confirm_yn "危险操作: 格式化会清空 ${device} 上的所有数据，确认格式化为 ${fs_type}？"; then
    echo "操作已取消。"
    return 0
  fi

  if ! command -v "mkfs.$fs_type" >/dev/null 2>&1; then
    case "$fs_type" in
      xfs) luopo_install_package xfsprogs ;;
      ntfs) luopo_install_package ntfs-3g ;;
      vfat) luopo_install_package dosfstools ;;
      ext4) luopo_install_package e2fsprogs ;;
    esac
  fi
  if ! command -v "mkfs.$fs_type" >/dev/null 2>&1; then
    echo "未找到 mkfs.${fs_type}，无法格式化。"
    return 1
  fi
  old_uuid="$(blkid -s UUID -o value "$device" 2>/dev/null || true)"
  "mkfs.$fs_type" "$device" || return 1
  luopo_system_tools_fstab_remove_entry "$old_uuid" "/mnt/$partition" || true
  echo "格式化完成，已清理旧 UUID 的 fstab 记录。"
}

luopo_system_tools_disk_check_partition() {
  local partition device
  send_stats "检查分区状态"
  read -r -p "请输入要检查的分区名称（例如 sda1，输入0取消）: " partition || return 0
  [[ "$partition" == "0" ]] && return 0
  device="/dev/$partition"
  if [[ -z "$partition" || ! -b "$device" ]]; then
    echo "分区不存在。"
    return 1
  fi
  fsck "$device"
}

luopo_system_tools_disk_manager_menu() {
  local choice
  root_use || return 1
  send_stats "硬盘管理功能"

  while true; do
    clear
    ui_frame_line
    echo "硬盘分区管理"
    ui_frame_line
    echo -e "${gl_huang:-}警告: 勿对系统盘或数据盘随意操作。${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    luopo_system_tools_disk_list_partitions
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "挂载分区" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "卸载分区" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看已挂载分区" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "格式化分区" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "检查分区状态" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0
    case "$choice" in
      1) luopo_system_tools_disk_mount_partition ;;
      2) luopo_system_tools_disk_unmount_partition ;;
      3) luopo_system_tools_disk_list_mounted ;;
      4) luopo_system_tools_disk_format_partition ;;
      5) luopo_system_tools_disk_check_partition ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}
