#!/usr/bin/env bash
set -euo pipefail

# SSH connection storage and launcher helpers.

luopo_system_tools_ssh_config_file() {
  printf '%s\n' "${LUOPO_SSH_CONN_FILE:-$HOME/.ssh_connections}"
}

luopo_system_tools_ssh_key_dir() {
  printf '%s\n' "${LUOPO_SSH_CONN_KEY_DIR:-$HOME/.ssh/ssh_manager_keys}"
}

luopo_system_tools_ssh_valid_field() {
  [[ "${1:-}" != *"|"* && "${1:-}" != *$'\n'* ]]
}

luopo_system_tools_ssh_list_connections() {
  local config_file="$1"
  echo "已保存的连接:"
  ui_sep_line "${gl_kjlan:-}"
  if [[ ! -s "$config_file" ]]; then
    echo "暂无连接"
  else
    awk -F'|' '{printf "%d. %s (%s@%s:%s)\n", NR, $1, $3, $2, $4}' "$config_file"
  fi
}

luopo_system_tools_ssh_add_connection() {
  local config_file="$1"
  local key_dir="$2"
  local name host user port auth_choice auth_method secret password key_file line

  send_stats "添加新连接"
  read -r -p "请输入连接名称（输入0取消）: " name || return 0
  [[ "$name" == "0" ]] && return 0
  read -r -p "请输入IP地址/域名: " host || return 0
  read -r -p "请输入用户名 [默认root]: " user || return 0
  read -r -p "请输入端口号 [默认22]: " port || return 0
  user="${user:-root}"
  port="${port:-22}"

  if [[ -z "$name" || -z "$host" ]]; then
    echo "连接名称和地址不能为空。"
    return 1
  fi
  if ! luopo_system_tools_ssh_valid_field "$name" \
    || ! luopo_system_tools_ssh_valid_field "$host" \
    || ! luopo_system_tools_ssh_valid_field "$user"; then
    echo "输入字段不能包含 | 分隔符或换行符。" >&2
    return 1
  fi
  if [[ ! "$port" =~ ^[0-9]{1,5}$ ]] || ((10#$port < 1 || 10#$port > 65535)); then
    echo "端口号必须为 1-65535 之间的整数。" >&2
    return 1
  fi
  port="$((10#$port))"

  echo "请选择认证方式: 1. SSH 密码  2. SSH 私钥文件"
  read -r -p "请选择 (1/2): " auth_choice || return 0
  case "$auth_choice" in
    1)
      read -r -s -p "请输入 SSH 密码: " password || return 0
      echo
      if ! luopo_system_tools_ssh_valid_field "$password"; then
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
        key_file="${key_dir}/${name}.key"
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

  printf '%s|%s|%s|%s|%s|%s\n' "$name" "$host" "$user" "$port" "$auth_method" "$secret" >>"$config_file"
  chmod 600 "$config_file"
  echo "连接已保存。"
}

luopo_system_tools_ssh_use_connection() {
  local config_file="$1"
  local num connection name host user port auth_method secret

  send_stats "使用连接"
  luopo_system_tools_ssh_list_connections "$config_file"
  read -r -p "请输入要使用的连接编号（输入0取消）: " num || return 0
  [[ "$num" == "0" ]] && return 0
  if [[ ! "$num" =~ ^[0-9]+$ ]] || ((10#$num < 1)); then
    echo "请输入有效编号。"
    return 1
  fi
  num="$((10#$num))"

  connection="$(sed -n "${num}p" "$config_file" 2>/dev/null || true)"
  if [[ -z "$connection" ]]; then
    echo "未找到对应连接。"
    return 1
  fi

  IFS='|' read -r name host user port auth_method secret <<<"$connection"
  echo "正在连接到 ${name} (${user}@${host}:${port})..."
  if [[ "$auth_method" == "key" ]]; then
    if [[ ! -f "$secret" ]]; then
      echo "密钥文件不存在: $secret"
      return 1
    fi
    chmod 600 "$secret"
    ssh -o StrictHostKeyChecking=no -i "$secret" -p "$port" "${user}@${host}"
  else
    luopo_install_package sshpass || return 1
    SSHPASS="$secret" sshpass -e ssh -o StrictHostKeyChecking=no -p "$port" "${user}@${host}"
  fi
}

luopo_system_tools_ssh_delete_connection() {
  local config_file="$1"
  local key_dir="$2"
  local num connection name host user port auth_method secret tmp_file

  send_stats "删除连接"
  luopo_system_tools_ssh_list_connections "$config_file"
  read -r -p "请输入要删除的连接编号（输入0取消）: " num || return 0
  [[ "$num" == "0" ]] && return 0
  if [[ ! "$num" =~ ^[0-9]+$ ]] || ((10#$num < 1)); then
    echo "请输入有效编号。"
    return 1
  fi
  num="$((10#$num))"

  connection="$(sed -n "${num}p" "$config_file" 2>/dev/null || true)"
  if [[ -z "$connection" ]]; then
    echo "未找到对应连接。"
    return 1
  fi

  IFS='|' read -r name host user port auth_method secret <<<"$connection"
  if ! ui_confirm_yn "确认删除连接 ${name} ?"; then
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
  echo "连接已删除。"
}

luopo_system_tools_ssh_manager_menu() {
  local config_file key_dir choice
  send_stats "ssh远程连接工具"
  config_file="$(luopo_system_tools_ssh_config_file)"
  key_dir="$(luopo_system_tools_ssh_key_dir)"
  mkdir -p "$(dirname "$config_file")" "$key_dir"
  chmod 700 "$key_dir"
  touch "$config_file"
  chmod 600 "$config_file"

  while true; do
    clear
    ui_frame_line
    echo "SSH 远程连接工具"
    ui_frame_line
    luopo_system_tools_ssh_list_connections "$config_file"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "创建新连接" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "使用连接" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "删除连接" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0
    case "$choice" in
      1) luopo_system_tools_ssh_add_connection "$config_file" "$key_dir" ;;
      2) luopo_system_tools_ssh_use_connection "$config_file" ;;
      3) luopo_system_tools_ssh_delete_connection "$config_file" "$key_dir" ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}
