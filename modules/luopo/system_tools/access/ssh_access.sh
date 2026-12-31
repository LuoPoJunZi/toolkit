#!/usr/bin/env bash
set -euo pipefail

luopo_system_tools_modify_ssh_port_menu() {
  local current_port new_port
  root_use || return 1
  send_stats "修改SSH端口"
  while true; do
    clear
    current_port="$(luopo_detect_ssh_port)"
    ui_frame_line
    echo "修改 SSH 连接端口"
    ui_frame_line
    echo -e "当前的 SSH 端口号是: ${gl_huang:-}${current_port:-22}${gl_bai:-}"
    echo "端口号范围 1 到 65535 之间的数字（输入0退出）"
    ui_frame_line
    read -r -p "请输入新的 SSH 端口号: " new_port || return 0
    if [[ "$new_port" == "0" ]]; then
      return 0
    fi
    if [[ "$new_port" =~ ^[0-9]+$ ]] && ((10#$new_port >= 1 && 10#$new_port <= 65535)); then
      if ui_confirm_yn "确认将 SSH 端口修改为 ${new_port}？"; then
        send_stats "SSH端口已修改"
        new_ssh_port "$((10#$new_port))"
      else
        echo "已取消"
      fi
    else
      echo "端口号无效，请输入 1 到 65535 之间的数字。"
      send_stats "输入无效SSH端口"
    fi
    break_end
  done
}

luopo_system_tools_open_all_ports() {
  root_use || return 1
  send_stats "开放端口"
  iptables_open
  luopo_remove_package iptables-persistent ufw firewalld iptables-services >/dev/null 2>&1 || true
  echo "端口已全部开放"
  press_enter
}

luopo_system_tools_disable_root_create_user() {
  local new_username
  root_use || return 1
  send_stats "新用户禁用root"
  read -r -p "请输入新用户名（输入0退出）: " new_username || return 0
  if [[ "$new_username" == "0" || -z "$new_username" ]]; then
    return 0
  fi
  if [[ ! "$new_username" =~ ^[a-z_][a-z0-9_-]{0,31}$ || "$new_username" == "root" ]]; then
    echo "用户名不合法（不能为 root，仅支持小写字母/数字/_/-）。"
    press_enter
    return 1
  fi

  create_user_with_sshkey "$new_username" true || {
    press_enter
    return 1
  }
  if ssh-keygen -l -f "/home/${new_username}/.ssh/authorized_keys" >/dev/null 2>&1; then
    passwd -l root >/dev/null 2>&1 || true
    if luopo_sshd_set_option "PermitRootLogin" "no" && restart_ssh; then
      echo "已创建用户 $new_username，并禁用 root SSH 登录。"
    else
      echo "SSH 配置校验失败，已保留原有 root 登录设置。"
    fi
  else
    echo "未检测到新用户 SSH 密钥，已保留 root 登录。"
  fi
  press_enter
}
