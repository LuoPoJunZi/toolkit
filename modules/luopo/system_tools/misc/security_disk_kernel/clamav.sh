#!/usr/bin/env bash
set -euo pipefail

# ClamAV update and scan menu.

luopo_system_tools_clamav_freshclam() {
  echo -e "${gl_kjlan:-}正在更新病毒库...${gl_bai:-}"
  docker volume create clam_db >/dev/null 2>&1 || return 1
  docker run --rm \
    --name luopo-clamav-update \
    --mount source=clam_db,target=/var/lib/clamav \
    clamav/clamav-debian:latest \
    freshclam
}

luopo_system_tools_clamav_scan() {
  local dirs=("$@")
  local mount_args=() scan_args=()
  local dir rc=0

  if ((${#dirs[@]} == 0)); then
    echo "请指定要扫描的目录。"
    return 1
  fi

  for dir in "${dirs[@]}"; do
    if [[ ! -e "$dir" ]]; then
      echo "跳过不存在的目录或文件: $dir"
      continue
    fi
    mount_args+=(--mount "type=bind,source=$dir,target=/mnt/host$dir,readonly")
    scan_args+=("/mnt/host$dir")
  done

  if ((${#scan_args[@]} == 0)); then
    echo "没有可扫描的有效路径。"
    return 1
  fi

  mkdir -p /home/docker/clamav/log/
  : >/home/docker/clamav/log/scan.log
  echo -e "${gl_kjlan:-}正在扫描: ${dirs[*]}${gl_bai:-}"
  docker run --rm \
    --name luopo-clamav-scan \
    --mount source=clam_db,target=/var/lib/clamav \
    "${mount_args[@]}" \
    -v /home/docker/clamav/log/:/var/log/clamav/ \
    clamav/clamav-debian:latest \
    clamscan -r --log=/var/log/clamav/scan.log "${scan_args[@]}" || rc=$?

  if ((rc == 0)); then
    echo -e "${gl_lv:-}扫描完成，未发现病毒。报告: /home/docker/clamav/log/scan.log${gl_bai:-}"
    return 0
  elif ((rc == 1)); then
    echo -e "${gl_hong:-}警告: 扫描发现可疑/病毒文件！请立即检查报告: /home/docker/clamav/log/scan.log (搜索 FOUND)${gl_bai:-}"
    return 0
  else
    echo "ClamAV 扫描异常退出 (exit ${rc})。" >&2
    return 1
  fi
}

luopo_system_tools_clamav_menu() {
  local sub_choice directories
  local -a scan_directories=()
  root_use || return 1
  send_stats "病毒扫描管理"

  while true; do
    clear
    ui_frame_line
    echo "ClamAV 病毒扫描工具"
    ui_frame_line
    echo "扫描通过 Docker 容器执行，不在宿主机常驻。"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "全盘扫描" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "重要目录扫描" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "自定义目录扫描" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0

    case "$sub_choice" in
      1)
        send_stats "全盘扫描"
        install_docker && luopo_system_tools_clamav_freshclam && luopo_system_tools_clamav_scan /
        ;;
      2)
        send_stats "重要目录扫描"
        install_docker && luopo_system_tools_clamav_freshclam && luopo_system_tools_clamav_scan /etc /var /usr /home /root
        ;;
      3)
        send_stats "自定义目录扫描"
        read -r -p "请输入要扫描的目录（空格分隔）: " directories || return 0
        read -r -a scan_directories <<<"$directories"
        install_docker && luopo_system_tools_clamav_freshclam && luopo_system_tools_clamav_scan "${scan_directories[@]}"
        ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}
