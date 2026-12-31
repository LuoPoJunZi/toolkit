#!/usr/bin/env bash
set -euo pipefail

# Rsync task storage, execution, and schedule helpers.

luopo_system_tools_rsync_config_file() {
  printf '%s\n' "${LUOPO_RSYNC_CONFIG_FILE:-$HOME/.rsync_tasks}"
}

luopo_system_tools_rsync_key_dir() {
  printf '%s\n' "${LUOPO_RSYNC_KEY_DIR:-$HOME/.ssh/luopo_rsync}"
}

luopo_system_tools_rsync_valid_field() {
  [[ "${1:-}" != *"|"* && "${1:-}" != *$'\n'* ]]
}

luopo_system_tools_rsync_list_tasks() {
  local config_file="$1"
  echo "已保存的同步任务:"
  ui_sep_line "${gl_kjlan:-}"
  if [[ ! -s "$config_file" ]]; then
    echo "暂无任务"
  else
    awk -F'|' '{printf "%d. %s (%s -> %s@%s:%s)\n", NR, $1, $2, $3, $4, $5}' "$config_file"
  fi
}

luopo_system_tools_rsync_list_schedules() {
  echo "当前定时任务:"
  ui_sep_line "${gl_kjlan:-}"
  { crontab -l 2>/dev/null || true; } | grep "luopo_rsync_run" || echo "暂无定时任务"
}

luopo_system_tools_rsync_add_task() {
  local config_file="$1"
  local key_dir="$2"
  local name local_path remote_user remote_host remote_path port auth_choice mode options auth_method secret key_file password line

  send_stats "添加新同步任务"
  read -r -p "请输入任务名称（输入0取消）: " name || return 0
  [[ "$name" == "0" ]] && return 0
  read -r -p "请输入本地目录: " local_path || return 0
  read -r -p "请输入远程用户名 [默认root]: " remote_user || return 0
  read -r -p "请输入远程服务器IP/域名: " remote_host || return 0
  read -r -p "请输入远程目录: " remote_path || return 0
  read -r -p "请输入 SSH 端口 [默认22]: " port || return 0
  remote_user="${remote_user:-root}"
  port="${port:-22}"

  if [[ -z "$name" || -z "$local_path" || -z "$remote_host" || -z "$remote_path" ]]; then
    echo "任务名称、本地目录、远程地址、远程目录不能为空。"
    return 1
  fi
  if ! luopo_system_tools_rsync_valid_field "$name" \
    || ! luopo_system_tools_rsync_valid_field "$local_path" \
    || ! luopo_system_tools_rsync_valid_field "$remote_user" \
    || ! luopo_system_tools_rsync_valid_field "$remote_host" \
    || ! luopo_system_tools_rsync_valid_field "$remote_path"; then
    echo "输入字段不能包含 | 分隔符或换行符。" >&2
    return 1
  fi
  if [[ ! "$port" =~ ^[0-9]{1,5}$ ]] || ((10#$port < 1 || 10#$port > 65535)); then
    echo "SSH 端口必须为 1-65535 之间的整数。" >&2
    return 1
  fi
  port="$((10#$port))"

  echo "请选择认证方式: 1. SSH 密码  2. SSH 私钥文件"
  read -r -p "请选择 (1/2): " auth_choice || return 0
  case "$auth_choice" in
    1)
      read -r -s -p "请输入 SSH 密码: " password || return 0
      echo
      if ! luopo_system_tools_rsync_valid_field "$password"; then
        echo "密码不能包含 | 分隔符或换行符。" >&2
        return 1
      fi
      auth_method="password"
      secret="$password"
      ;;
    2)
      mkdir -p "$key_dir"
      chmod 700 "$key_dir"
      read -r -p "请输入私钥文件路径（留空则粘贴保存）: " key_file || return 0
      if [[ -z "$key_file" ]]; then
        key_file="${key_dir}/${name}_sync.key"
        echo "请粘贴私钥内容，输入单独一行 EOF 结束:"
        : >"$key_file"
        chmod 600 "$key_file"
        while IFS= read -r line; do
          [[ "$line" == "EOF" ]] && break
          printf '%s\n' "$line" >>"$key_file"
        done
      fi
      if [[ ! -f "$key_file" ]]; then
        echo "私钥文件不存在。"
        return 1
      fi
      chmod 600 "$key_file"
      auth_method="key"
      secret="$key_file"
      ;;
    *)
      echo "无效认证方式。"
      return 1
      ;;
  esac

  echo "请选择同步模式: 1. 标准 (-avz)  2. 删除目标多余文件 (-avz --delete)"
  read -r -p "请选择 (1/2): " mode || return 0
  case "$mode" in
    2) options="-avz --delete" ;;
    *) options="-avz" ;;
  esac

  luopo_install_package rsync || return 1
  printf '%s|%s|%s|%s|%s|%s|%s|%s|%s\n' \
    "$name" "$local_path" "$remote_user" "$remote_host" "$remote_path" "$port" "$options" "$auth_method" "$secret" >>"$config_file"
  chmod 600 "$config_file"
  echo "任务已保存。"
}

luopo_system_tools_rsync_delete_task() {
  local config_file="$1"
  local key_dir="$2"
  local num task name local_path remote_user remote_host remote_path port options auth_method secret tmp_file

  send_stats "删除同步任务"
  luopo_system_tools_rsync_list_tasks "$config_file"
  read -r -p "请输入要删除的任务编号（输入0取消）: " num || return 0
  [[ "$num" == "0" ]] && return 0
  if [[ ! "$num" =~ ^[0-9]+$ ]] || ((10#$num < 1)); then
    echo "请输入有效编号。"
    return 1
  fi
  num="$((10#$num))"

  task="$(sed -n "${num}p" "$config_file" 2>/dev/null || true)"
  if [[ -z "$task" ]]; then
    echo "未找到对应任务。"
    return 1
  fi

  IFS='|' read -r name local_path remote_user remote_host remote_path port options auth_method secret <<<"$task"
  if ! ui_confirm_yn "确认删除任务 ${name} ?"; then
    echo "已取消。"
    return 0
  fi

  if [[ "$auth_method" == "key" && "$secret" == "$key_dir"* ]]; then
    rm -f -- "$secret"
  fi
  tmp_file="$(mktemp "${config_file}.tmp.XXXXXX")" || return 1
  if ! awk -v target="$num" 'NR != target' "$config_file" >"$tmp_file" \
    || ! chmod 600 "$tmp_file" \
    || ! mv -f -- "$tmp_file" "$config_file"; then
    rm -f -- "$tmp_file"
    return 1
  fi
  echo "任务已删除。"
}

luopo_system_tools_rsync_run_task() {
  local direction="${1:-push}"
  local num="${2:-}"
  local config_file task name local_path remote_user remote_host remote_path port options auth_method secret
  local source_path destination_path ssh_options
  local -a rsync_options=()

  config_file="$(luopo_system_tools_rsync_config_file)"
  if [[ -z "$num" ]]; then
    luopo_system_tools_rsync_list_tasks "$config_file"
    read -r -p "请输入要执行的任务编号（输入0取消）: " num || return 0
    [[ "$num" == "0" ]] && return 0
  fi
  if [[ ! "$num" =~ ^[0-9]+$ ]] || ((10#$num < 1)); then
    echo "请输入有效编号。"
    return 1
  fi
  num="$((10#$num))"

  task="$(sed -n "${num}p" "$config_file" 2>/dev/null || true)"
  if [[ -z "$task" ]]; then
    echo "未找到对应任务。"
    return 1
  fi

  IFS='|' read -r name local_path remote_user remote_host remote_path port options auth_method secret <<<"$task"
  ssh_options="-p $port -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"
  if [[ -n "$options" ]]; then
    read -r -a rsync_options <<<"$options"
  fi

  if [[ "$direction" == "pull" ]]; then
    echo "正在拉取同步到本地: ${remote_user}@${remote_host}:${remote_path} -> ${local_path}"
    source_path="${remote_user}@${remote_host}:${remote_path}"
    destination_path="$local_path"
  else
    echo "正在推送同步到远端: ${local_path} -> ${remote_user}@${remote_host}:${remote_path}"
    source_path="$local_path"
    destination_path="${remote_user}@${remote_host}:${remote_path}"
  fi

  luopo_install_package rsync || return 1
  if [[ "$auth_method" == "password" ]]; then
    luopo_install_package sshpass || return 1
    SSHPASS="$secret" sshpass -e rsync "${rsync_options[@]}" -e "ssh $ssh_options" "$source_path" "$destination_path"
  else
    if [[ ! -f "$secret" ]]; then
      echo "密钥文件不存在: $secret"
      return 1
    fi
    chmod 600 "$secret"
    rsync "${rsync_options[@]}" -e "ssh -i $secret $ssh_options" "$source_path" "$destination_path"
  fi
}

luopo_system_tools_rsync_schedule_task() {
  local num interval random_minute cron_time root_dir cron_job tmp_file

  send_stats "添加同步定时任务"
  luopo_system_tools_rsync_list_tasks "$(luopo_system_tools_rsync_config_file)"
  read -r -p "请输入要定时同步的任务编号（输入0取消）: " num || return 0
  [[ "$num" == "0" ]] && return 0
  if [[ ! "$num" =~ ^[0-9]+$ ]] || ((10#$num < 1)); then
    echo "请输入有效编号。"
    return 1
  fi
  num="$((10#$num))"

  echo "请选择定时执行间隔: 1. 每小时  2. 每天  3. 每周"
  read -r -p "请输入选项 (1/2/3): " interval || return 0

  random_minute="$((RANDOM % 60))"
  case "$interval" in
    1) cron_time="$random_minute * * * *" ;;
    2) cron_time="$random_minute 0 * * *" ;;
    3) cron_time="$random_minute 0 * * 1" ;;
    *)
      echo "无效选项。"
      return 1
      ;;
  esac

  check_crontab_installed || return 1
  root_dir="${ROOT_DIR:-/opt/luopo-toolkit}"
  cron_job="$cron_time bash \"$root_dir/toolkit.sh\" rsync_run \"$num\" # luopo_rsync_run:$num"
  if { crontab -l 2>/dev/null || true; } | grep -q "luopo_rsync_run:$num"; then
    echo "该任务的定时同步已存在。"
    return 1
  fi
  tmp_file="$(mktemp)" || return 1
  {
    crontab -l 2>/dev/null || true
    printf '%s\n' "$cron_job"
  } >"$tmp_file"
  crontab "$tmp_file"
  rm -f -- "$tmp_file"
  echo "定时任务已创建: $cron_job"
}

luopo_system_tools_rsync_delete_schedule() {
  local num
  send_stats "删除同步定时任务"
  luopo_system_tools_rsync_list_schedules
  read -r -p "请输入要删除定时任务的编号（输入0取消）: " num || return 0
  [[ "$num" == "0" ]] && return 0
  if [[ ! "$num" =~ ^[0-9]+$ ]] || ((10#$num < 1)); then
    echo "请输入有效编号。"
    return 1
  fi
  num="$((10#$num))"
  luopo_crontab_remove_pattern "luopo_rsync_run:${num}"
  echo "已删除任务编号 ${num} 的定时任务。"
}

luopo_system_tools_rsync_menu() {
  local config_file key_dir choice
  config_file="$(luopo_system_tools_rsync_config_file)"
  key_dir="$(luopo_system_tools_rsync_key_dir)"
  mkdir -p "$(dirname "$config_file")" "$key_dir"
  chmod 700 "$key_dir"
  touch "$config_file"
  chmod 600 "$config_file"

  while true; do
    clear
    ui_frame_line
    echo "Rsync 远程同步工具"
    ui_frame_line
    luopo_system_tools_rsync_list_tasks "$config_file"
    ui_sep_line "${gl_kjlan:-}"
    luopo_system_tools_rsync_list_schedules
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "创建新任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "删除任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "执行本地同步到远端" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "执行远端同步到本地" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "创建定时任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "删除定时任务" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0

    case "$choice" in
      1) luopo_system_tools_rsync_add_task "$config_file" "$key_dir" ;;
      2) luopo_system_tools_rsync_delete_task "$config_file" "$key_dir" ;;
      3) luopo_system_tools_rsync_run_task push ;;
      4) luopo_system_tools_rsync_run_task pull ;;
      5) luopo_system_tools_rsync_schedule_task ;;
      6) luopo_system_tools_rsync_delete_schedule ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}
