#!/usr/bin/env bash
set -euo pipefail

luopo_system_tools_valid_ip_cidr() {
  [[ "${1:-}" =~ ^[0-9A-Fa-f:.]+(/[0-9]{1,3})?$ ]]
}

luopo_system_tools_iptables_menu() {
  local sub_choice o_port c_port current_port o_ip c_ip d_ip
  local -a open_ports=() closed_ports=()
  root_use || return 1
  luopo_install_package iptables || return 1
  save_iptables_rules || true
  while true; do
    clear
    ui_frame_line
    echo "高级防火墙管理"
    ui_frame_line
    iptables -L INPUT 2>/dev/null || true
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "端口与规则" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "开放指定端口" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "关闭指定端口" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "开放所有端口" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "关闭所有端口 (保留当前 SSH)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "IP 白名单" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "IP 黑名单" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "7." "${gl_bai:-}" "清除指定 IP 规则" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "11." "${gl_bai:-}" "允许 PING" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "12." "${gl_bai:-}" "禁止 PING" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        read -r -p "请输入开放的端口号（可空格分隔多个）: " o_port || return 0
        if [[ -n "$o_port" ]]; then
          read -r -a open_ports <<<"$o_port"
          open_port "${open_ports[@]}"
        fi
        ;;
      2)
        read -r -p "请输入关闭的端口号（可空格分隔多个）: " c_port || return 0
        if [[ -n "$c_port" ]]; then
          read -r -a closed_ports <<<"$c_port"
          close_port "${closed_ports[@]}"
        fi
        ;;
      3)
        luopo_system_tools_open_all_ports
        continue
        ;;
      4)
        current_port="$(luopo_detect_ssh_port)"
        if ! ui_confirm_yn "将关闭除 SSH (${current_port}) 外的所有入站端口，确认继续？"; then
          echo "已取消"
        else
          iptables -F
          iptables -X
          iptables -P INPUT DROP
          iptables -P FORWARD DROP
          iptables -P OUTPUT ACCEPT
          iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
          iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
          iptables -A INPUT -i lo -j ACCEPT
          iptables -A FORWARD -i lo -j ACCEPT
          iptables -A INPUT -p tcp --dport "$current_port" -j ACCEPT
          save_iptables_rules || true
          echo "已关闭所有端口，仅保留 SSH 端口 ${current_port} 访问"
        fi
        ;;
      5)
        read -r -p "请输入放行的IP或CIDR: " o_ip || return 0
        if ! luopo_system_tools_valid_ip_cidr "$o_ip"; then
          echo "IP/CIDR 格式不合法。"
        else
          iptables -D INPUT -s "$o_ip" -j DROP >/dev/null 2>&1 || true
          iptables -C INPUT -s "$o_ip" -j ACCEPT >/dev/null 2>&1 || iptables -I INPUT 1 -s "$o_ip" -j ACCEPT
          save_iptables_rules || true
          echo "已放行 $o_ip"
        fi
        ;;
      6)
        read -r -p "请输入封禁的IP或CIDR: " c_ip || return 0
        if ! luopo_system_tools_valid_ip_cidr "$c_ip"; then
          echo "IP/CIDR 格式不合法。"
        else
          iptables -D INPUT -s "$c_ip" -j ACCEPT >/dev/null 2>&1 || true
          iptables -C INPUT -s "$c_ip" -j DROP >/dev/null 2>&1 || iptables -I INPUT 1 -s "$c_ip" -j DROP
          save_iptables_rules || true
          echo "已封禁 $c_ip"
        fi
        ;;
      7)
        read -r -p "请输入要清除的IP或CIDR: " d_ip || return 0
        if ! luopo_system_tools_valid_ip_cidr "$d_ip"; then
          echo "IP/CIDR 格式不合法。"
        else
          iptables -D INPUT -s "$d_ip" -j ACCEPT >/dev/null 2>&1 || true
          iptables -D INPUT -s "$d_ip" -j DROP >/dev/null 2>&1 || true
          save_iptables_rules || true
          echo "已清除 $d_ip 相关规则"
        fi
        ;;
      11)
        iptables -C INPUT -p icmp --icmp-type echo-request -j ACCEPT >/dev/null 2>&1 || iptables -I INPUT 1 -p icmp --icmp-type echo-request -j ACCEPT
        save_iptables_rules || true
        echo "已允许PING"
        ;;
      12)
        iptables -D INPUT -p icmp --icmp-type echo-request -j ACCEPT >/dev/null 2>&1 || true
        iptables -C INPUT -p icmp --icmp-type echo-request -j DROP >/dev/null 2>&1 || iptables -I INPUT 1 -p icmp --icmp-type echo-request -j DROP
        save_iptables_rules || true
        echo "已禁止PING"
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
