#!/usr/bin/env bash
set -euo pipefail

# Docker daemon configuration, IPv6, backup, migration, and restore menus.

luopo_docker_daemon_backup_dir() {
  local base_dir
  base_dir="${LUOPO_BACKUP_DIR:-/tmp}/docker-daemon"
  mkdir -p "$base_dir"
  printf '%s\n' "$base_dir"
}

luopo_docker_ensure_daemon_json() {
  local backup_dir backup_path
  mkdir -p "$(dirname "$LUOPO_DOCKER_DAEMON_JSON")"
  if [[ ! -f "$LUOPO_DOCKER_DAEMON_JSON" || ! -s "$LUOPO_DOCKER_DAEMON_JSON" ]]; then
    echo '{}' >"$LUOPO_DOCKER_DAEMON_JSON"
    return
  fi
  if ! jq empty "$LUOPO_DOCKER_DAEMON_JSON" >/dev/null 2>&1; then
    backup_dir="$(luopo_docker_daemon_backup_dir)"
    backup_path="${backup_dir}/daemon.json.bak.$(date +%Y%m%d_%H%M%S)"
    cp -a "$LUOPO_DOCKER_DAEMON_JSON" "$backup_path"
    echo "检测到 daemon.json 非法，已备份到: $backup_path"
    echo '{}' >"$LUOPO_DOCKER_DAEMON_JSON"
  fi
}

luopo_docker_ensure_jq() {
  if command -v jq >/dev/null 2>&1; then
    return 0
  fi
  echo "缺少 jq，正在安装..."
  luopo_pkg_install jq
}

luopo_docker_apply_daemon_jq() {
  local backup_dir backup_path tmp

  if ! luopo_docker_ensure_jq; then
    return 1
  fi

  luopo_docker_ensure_daemon_json
  backup_dir="$(luopo_docker_daemon_backup_dir)"
  backup_path="${backup_dir}/daemon.json.bak.$(date +%Y%m%d_%H%M%S)"
  cp -a "$LUOPO_DOCKER_DAEMON_JSON" "$backup_path"

  tmp="$(mktemp)" || return 1
  if ! jq "$@" "$LUOPO_DOCKER_DAEMON_JSON" >"$tmp"; then
    rm -f -- "$tmp"
    echo "daemon.json 修改失败" >&2
    return 1
  fi
  mv -f -- "$tmp" "$LUOPO_DOCKER_DAEMON_JSON"

  if luopo_docker_service_action restart docker; then
    echo "配置已生效"
    return 0
  fi

  echo "Docker 重启失败，回滚到修改前配置" >&2
  cp -a "$backup_path" "$LUOPO_DOCKER_DAEMON_JSON"
  luopo_docker_service_action restart docker || true
  return 1
}

luopo_docker_switch_mirror() {
  local choice="" mirror=""

  ui_frame_line
  echo "更换 Docker 镜像源"
  ui_frame_line
  menu_item "1" "DaoCloud (https://docker.m.daocloud.io)"
  menu_item "2" "1Panel (https://docker.1panel.live)"
  menu_item "3" "腾讯云内网 (https://mirror.ccs.tencentyun.com)"
  menu_item "4" "自定义镜像源"
  menu_item "5" "清空镜像源"
  ui_sep_line "${gl_kjlan:-}"
  menu_item "0" "取消返回"
  ui_frame_line
  if ! read -r -p "请选择: " choice; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi

  case "$choice" in
    1) mirror="https://docker.m.daocloud.io" ;;
    2) mirror="https://docker.1panel.live" ;;
    3) mirror="https://mirror.ccs.tencentyun.com" ;;
    4)
      if ! read -r -p "请输入自定义镜像源URL(输入0取消): " mirror || [[ "$mirror" == "0" || -z "$mirror" ]]; then
        DOCKER_ACTION_CANCELLED=1
        return 0
      fi
      ;;
    5)
      luopo_docker_apply_daemon_jq 'del(."registry-mirrors")'
      return $?
      ;;
    0)
      DOCKER_ACTION_CANCELLED=1
      return 0
      ;;
    *)
      echo "无效的输入!"
      return 1
      ;;
  esac

  # $mirror is a jq variable and must not be expanded by Bash.
  # shellcheck disable=SC2016
  luopo_docker_apply_daemon_jq --arg mirror "$mirror" '."registry-mirrors" = [$mirror]'
}

luopo_docker_edit_daemon_json() {
  mkdir -p "$(dirname "$LUOPO_DOCKER_DAEMON_JSON")"
  if [[ ! -f "$LUOPO_DOCKER_DAEMON_JSON" ]]; then
    echo '{}' >"$LUOPO_DOCKER_DAEMON_JSON"
  fi

  if command -v nano >/dev/null 2>&1; then
    nano "$LUOPO_DOCKER_DAEMON_JSON"
  else
    vi "$LUOPO_DOCKER_DAEMON_JSON"
  fi

  if luopo_docker_service_action restart docker; then
    echo "Docker 已重启并应用配置"
  else
    echo "Docker 重启失败，请检查 $LUOPO_DOCKER_DAEMON_JSON" >&2
    return 1
  fi
}

luopo_docker_enable_ipv6() {
  luopo_docker_apply_daemon_jq '.ipv6 = true | ."fixed-cidr-v6" = "fd00:dead:beef::/48"'
}

luopo_docker_disable_ipv6() {
  luopo_docker_apply_daemon_jq 'del(.ipv6, ."fixed-cidr-v6")'
}

luopo_docker_backup_metadata() {
  local base_dir out_dir ts
  if ! docker_check_ready; then
    return 1
  fi

  base_dir="${LUOPO_BACKUP_DIR:-/root/docker-backups}"
  ts="$(date +%Y%m%d_%H%M%S)"
  out_dir="${base_dir}/metadata-${ts}"

  mkdir -p "$out_dir"
  docker ps -a >"${out_dir}/containers.txt" 2>/dev/null || true
  docker images >"${out_dir}/images.txt" 2>/dev/null || true
  docker network ls >"${out_dir}/networks.txt" 2>/dev/null || true
  docker volume ls >"${out_dir}/volumes.txt" 2>/dev/null || true
  if [[ -d /etc/docker ]]; then
    cp -a /etc/docker "${out_dir}/etc-docker" 2>/dev/null || true
  fi

  echo "元数据备份完成: $out_dir"
}

luopo_docker_export_all_images() {
  local out_file=""
  local -a images=()
  if ! docker_check_ready; then
    return 1
  fi

  mapfile -t images < <(docker images --format '{{.Repository}}:{{.Tag}}' | grep -v '<none>' || true)
  if ((${#images[@]} == 0)); then
    echo "没有可导出的镜像"
    return 0
  fi

  if ! read -r -p "导出文件路径(如 /root/docker-backups/all-images.tar，输入0取消): " out_file || [[ "$out_file" == "0" || -z "$out_file" ]]; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi
  mkdir -p "$(dirname "$out_file")"

  if docker save -o "$out_file" "${images[@]}"; then
    echo "镜像导出完成: $out_file"
  else
    echo "镜像导出失败: $out_file" >&2
    return 1
  fi
}

luopo_docker_import_images_tar() {
  local in_file=""
  if ! docker_check_ready; then
    return 1
  fi
  if ! read -r -p "输入镜像tar文件路径(输入0取消): " in_file || [[ "$in_file" == "0" || -z "$in_file" ]]; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi
  if [[ ! -f "$in_file" ]]; then
    echo "文件不存在: $in_file" >&2
    return 1
  fi
  docker load -i "$in_file"
}

luopo_docker_backup_data_dir() {
  local out_file="" tar_ok
  local -a backup_targets=()
  if ! luopo_docker_installed; then
    echo "Docker 未安装"
    return 1
  fi

  if ! read -r -p "备份文件路径(如 /root/docker-backups/docker-data.tar.gz，输入0取消): " out_file || [[ "$out_file" == "0" || -z "$out_file" ]]; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi
  if ! docker_confirm_action "将临时停止Docker进行打包，确认继续？"; then
    return 0
  fi

  mkdir -p "$(dirname "$out_file")"
  luopo_docker_service_action stop docker || true
  luopo_docker_service_action stop containerd || true

  if [[ -d /var/lib/docker ]]; then
    backup_targets+=("/var/lib/docker")
  fi
  if [[ -d /var/lib/containerd ]]; then
    backup_targets+=("/var/lib/containerd")
  fi
  if [[ -d /etc/docker ]]; then
    backup_targets+=("/etc/docker")
  fi

  if ((${#backup_targets[@]} == 0)); then
    luopo_docker_service_action start containerd || true
    luopo_docker_service_action start docker || true
    echo "未找到可备份的 Docker 目录"
    return 1
  fi

  if tar -czf "$out_file" "${backup_targets[@]}" 2>/dev/null; then
    tar_ok="1"
  else
    tar_ok="0"
  fi

  luopo_docker_service_action start containerd || true
  luopo_docker_service_action start docker || true

  if [[ "$tar_ok" == "1" ]]; then
    echo "数据目录备份完成: $out_file"
    return 0
  fi
  echo "数据目录备份失败，请检查磁盘空间与权限" >&2
  return 1
}

luopo_docker_restore_data_dir() {
  local in_file="" entries rollback_docker="" rollback_containerd="" rollback_etc="" extract_ok=0

  if ! read -r -p "输入备份包路径(输入0取消): " in_file || [[ "$in_file" == "0" || -z "$in_file" ]]; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi
  if [[ ! -f "$in_file" ]]; then
    echo "文件不存在: $in_file" >&2
    return 1
  fi
  if ! entries="$(tar -tzf "$in_file" 2>/dev/null)"; then
    echo "备份包不可读取或已损坏: $in_file" >&2
    return 1
  fi
  if [[ "$entries" != *"var/lib/docker"* && "$entries" != *"etc/docker"* ]]; then
    echo "备份包未包含 var/lib/docker 或 etc/docker 目录，已中止还原。" >&2
    return 1
  fi

  if ! docker_confirm_action "高风险操作：将覆盖 /var/lib/docker 与 /etc/docker，确认继续？"; then
    return 0
  fi

  luopo_docker_service_action stop docker || true
  luopo_docker_service_action stop containerd || true

  if [[ -d /var/lib/docker ]]; then
    rollback_docker="/var/lib/docker.rollback.$$"
    mv /var/lib/docker "$rollback_docker" || return 1
  fi
  if [[ -d /var/lib/containerd && "$entries" == *"var/lib/containerd"* ]]; then
    rollback_containerd="/var/lib/containerd.rollback.$$"
    mv /var/lib/containerd "$rollback_containerd" || return 1
  fi
  if [[ -d /etc/docker && "$entries" == *"etc/docker"* ]]; then
    rollback_etc="/etc/docker.rollback.$$"
    mv /etc/docker "$rollback_etc" || return 1
  fi

  if tar -xzf "$in_file" -C /; then
    extract_ok=1
  else
    echo "解压还原失败，正在尝试回滚原目录..." >&2
    if [[ -n "$rollback_docker" && -d "$rollback_docker" ]]; then
      rm -rf /var/lib/docker
      mv "$rollback_docker" /var/lib/docker
    fi
    if [[ -n "$rollback_containerd" && -d "$rollback_containerd" ]]; then
      rm -rf /var/lib/containerd
      mv "$rollback_containerd" /var/lib/containerd
    fi
    if [[ -n "$rollback_etc" && -d "$rollback_etc" ]]; then
      rm -rf /etc/docker
      mv "$rollback_etc" /etc/docker
    fi
  fi

  if ((extract_ok)); then
    if [[ -n "$rollback_docker" ]]; then
      rm -rf "$rollback_docker"
    fi
    if [[ -n "$rollback_containerd" ]]; then
      rm -rf "$rollback_containerd"
    fi
    if [[ -n "$rollback_etc" ]]; then
      rm -rf "$rollback_etc"
    fi
  fi

  luopo_docker_service_action start containerd || true
  luopo_docker_service_action start docker || true

  if ((extract_ok)); then
    echo "Docker 数据还原完成"
    return 0
  fi
  return 1
}

luopo_docker_ssh_migrate() {
  local docker_root dir entry choice="" index target_mode="" target_name=""
  local remote_host="" remote_port="" remote_user="" auth_choice="" key_path="" remote_pass=""
  local ts tmp_archive remote_archive remote_cmd
  local -a app_dirs=() ssh_args=() scp_args=()

  docker_root="${LUOPO_DOCKER_ROOT:-/home/docker}"
  if [[ ! -d "$docker_root" ]]; then
    echo "未检测到目录: $docker_root"
    return 0
  fi

  for dir in "$docker_root"/*; do
    [[ -d "$dir" ]] || continue
    entry="$(basename "$dir")"
    app_dirs+=("$entry")
  done

  if ((${#app_dirs[@]} == 0)); then
    echo "$docker_root 下暂无可迁移的应用目录。"
    return 0
  fi

  ui_frame_line
  echo "SSH 远程迁移 Docker 应用数据"
  ui_frame_line
  for index in "${!app_dirs[@]}"; do
    menu_item "$((index + 1))" "${app_dirs[$index]}"
  done
  ui_sep_line "${gl_kjlan:-}"
  menu_item "99" "迁移全部 ${docker_root} 目录"
  menu_item "0" "取消返回"
  ui_frame_line
  if ! read -r -p "请输入编号: " choice || [[ "$choice" == "0" ]]; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi

  if [[ "$choice" == "99" ]]; then
    target_mode="all"
    target_name="$(basename "$docker_root")"
  elif [[ "$choice" =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= ${#app_dirs[@]})); then
    target_mode="single"
    target_name="${app_dirs[$((choice - 1))]}"
  else
    echo "无效编号"
    return 0
  fi

  if ! read -r -p "目标服务器 IP 或域名 (输入0取消): " remote_host || [[ "$remote_host" == "0" || -z "$remote_host" ]]; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi
  if [[ ! "$remote_host" =~ ^[a-zA-Z0-9.:_-]+$ || "$remote_host" == -* ]]; then
    echo "无效的目标主机地址: $remote_host" >&2
    return 1
  fi

  if ! read -r -p "目标 SSH 端口 (默认 22): " remote_port; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi
  remote_port="${remote_port:-22}"
  if [[ ! "$remote_port" =~ ^[0-9]+$ ]] || ((10#$remote_port < 1 || 10#$remote_port > 65535)); then
    echo "无效的 SSH 端口: $remote_port" >&2
    return 1
  fi
  remote_port=$((10#$remote_port))

  if ! read -r -p "目标 SSH 用户名 (默认 root): " remote_user; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi
  remote_user="${remote_user:-root}"
  if [[ ! "$remote_user" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "无效的用户名: $remote_user" >&2
    return 1
  fi

  echo "认证方式:"
  menu_item "1" "SSH 密钥认证（默认密钥或指定私钥路径）"
  menu_item "2" "密码认证（需要 sshpass）"
  menu_item "0" "取消返回"
  if ! read -r -p "请选择: " auth_choice || [[ "$auth_choice" == "0" ]]; then
    DOCKER_ACTION_CANCELLED=1
    return 0
  fi

  ssh_args=(-p "$remote_port" -o StrictHostKeyChecking=accept-new)
  scp_args=(-P "$remote_port" -o StrictHostKeyChecking=accept-new)

  case "$auth_choice" in
    1)
      if ! read -r -p "私钥路径（留空使用默认 SSH 密钥）: " key_path; then
        DOCKER_ACTION_CANCELLED=1
        return 0
      fi
      if [[ -n "$key_path" ]]; then
        if [[ ! -f "$key_path" ]]; then
          echo "私钥文件不存在: $key_path" >&2
          return 1
        fi
        ssh_args+=(-i "$key_path")
        scp_args+=(-i "$key_path")
      fi
      ;;
    2)
      if ! luopo_pkg_install sshpass; then
        echo "无法安装 sshpass，已中止迁移。" >&2
        return 1
      fi
      if ! read -r -s -p "请输入远端 SSH 密码: " remote_pass; then
        echo
        DOCKER_ACTION_CANCELLED=1
        return 0
      fi
      echo
      if [[ -z "$remote_pass" ]]; then
        echo "未输入密码，已取消。"
        DOCKER_ACTION_CANCELLED=1
        return 0
      fi
      ;;
    *)
      echo "无效的输入!"
      return 1
      ;;
  esac

  if ! docker_confirm_action "确认将所选应用数据迁移至 ${remote_user}@${remote_host}:${remote_port}？"; then
    return 0
  fi

  ts="$(date +%Y%m%d%H%M%S)"
  tmp_archive="$(mktemp "/tmp/luopo-docker-migrate-${ts}.XXXXXX")" || return 1
  remote_archive="/tmp/luopo-docker-migrate-${ts}.tar.gz"

  echo "正在打包本地迁移数据..."
  if [[ "$target_mode" == "all" ]]; then
    if ! tar -czf "$tmp_archive" -C "$(dirname "$docker_root")" "$target_name"; then
      rm -f -- "$tmp_archive"
      echo "打包失败。" >&2
      return 1
    fi
  else
    if ! tar -czf "$tmp_archive" -C "$docker_root" "$target_name"; then
      rm -f -- "$tmp_archive"
      echo "打包失败。" >&2
      return 1
    fi
  fi

  echo "正在传输迁移包到远端服务器..."
  if [[ "$auth_choice" == "2" ]]; then
    if ! SSHPASS="$remote_pass" sshpass -e scp "${scp_args[@]}" "$tmp_archive" "${remote_user}@${remote_host}:${remote_archive}"; then
      rm -f -- "$tmp_archive"
      echo "传输失败。" >&2
      return 1
    fi
  else
    if ! scp "${scp_args[@]}" "$tmp_archive" "${remote_user}@${remote_host}:${remote_archive}"; then
      rm -f -- "$tmp_archive"
      echo "传输失败。" >&2
      return 1
    fi
  fi
  rm -f -- "$tmp_archive"

  if [[ "$target_mode" == "all" ]]; then
    remote_cmd="set -e; command -v docker >/dev/null 2>&1 || (curl -fsSL https://get.docker.com | sh); mkdir -p /home; tar -xzf '${remote_archive}' -C /home; rm -f '${remote_archive}'; for d in /home/docker/*; do [ -d \"\$d\" ] && { [ -f \"\$d/docker-compose.yml\" ] || [ -f \"\$d/compose.yaml\" ]; } && (cd \"\$d\" && docker compose up -d || true); done"
  else
    remote_cmd="set -e; command -v docker >/dev/null 2>&1 || (curl -fsSL https://get.docker.com | sh); mkdir -p /home/docker; tar -xzf '${remote_archive}' -C /home/docker; rm -f '${remote_archive}'; if [ -f '/home/docker/${target_name}/docker-compose.yml' ] || [ -f '/home/docker/${target_name}/compose.yaml' ]; then (cd '/home/docker/${target_name}' && docker compose up -d || true); fi"
  fi

  echo "正在远端解压并尝试启动 Compose 服务..."
  if [[ "$auth_choice" == "2" ]]; then
    SSHPASS="$remote_pass" sshpass -e ssh "${ssh_args[@]}" "${remote_user}@${remote_host}" "$remote_cmd" || {
      echo "远端部署过程中出现错误，请检查目标主机日志。" >&2
      return 1
    }
  else
    # shellcheck disable=SC2029
    # remote_cmd intentionally expands local archive/target paths before remote sh execution.
    ssh "${ssh_args[@]}" "${remote_user}@${remote_host}" "$remote_cmd" || {
      echo "远端部署过程中出现错误，请检查目标主机日志。" >&2
      return 1
    }
  fi

  echo "SSH 远程迁移完成。"
}

backup_migrate_restore_menu() {
  local choice=""
  while true; do
    clear
    ui_frame_line
    echo "备份/迁移/还原Docker环境"
    ui_frame_line
    menu_item "1" "备份Docker元数据(容器/镜像/网络/卷/配置)"
    menu_item "2" "导出全部镜像为tar"
    menu_item "3" "从tar导入镜像"
    menu_item "4" "备份Docker数据目录(/var/lib/docker)"
    menu_item "5" "还原Docker数据目录"
    menu_item "6" "SSH远程迁移应用容器与数据"
    ui_sep_line "${gl_kjlan:-}"
    menu_item "0" "返回上级菜单"
    ui_frame_line
    read -r -p "请输入选择: " choice || return 0

    DOCKER_ACTION_CANCELLED=0
    case "$choice" in
      1) luopo_docker_backup_metadata ;;
      2) luopo_docker_export_all_images ;;
      3) luopo_docker_import_images_tar ;;
      4) luopo_docker_backup_data_dir ;;
      5) luopo_docker_restore_data_dir ;;
      6) luopo_docker_ssh_migrate ;;
      0) return 0 ;;
      *) echo "无效的输入!" ;;
    esac
    if ((${DOCKER_ACTION_CANCELLED:-0} == 0)); then
      echo ""
      press_enter
    fi
  done
}
