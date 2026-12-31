#!/usr/bin/env bash
set -euo pipefail

luopo_system_tools_swap_menu() {
  local sub_choice custom_swap
  root_use || return 1
  send_stats "设置虚拟内存"
  while true; do
    clear
    ui_frame_line
    echo "设置虚拟内存"
    ui_frame_line
    echo -e "当前虚拟内存: ${gl_huang:-}$(luopo_system_tools_current_swap_info)${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "分配 1024M" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "分配 2048M" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "分配 4096M" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "自定义大小" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0

    case "$sub_choice" in
      1) add_swap 1024 ;;
      2) add_swap 2048 ;;
      3) add_swap 4096 ;;
      4)
        read -r -p "请输入虚拟内存大小（单位 M）: " custom_swap || return 0
        if [[ "$custom_swap" =~ ^[0-9]+$ ]] && ((10#$custom_swap > 0)); then
          add_swap "$((10#$custom_swap))"
        else
          echo "请输入有效的数字"
          press_enter
          continue
        fi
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

luopo_system_tools_recover_ipv6() {
  local conf="/etc/sysctl.d/99-luopo-ipv6.conf"
  cat >"$conf" <<'EOF'
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv6.conf.default.disable_ipv6 = 0
EOF
  sysctl -p "$conf" >/dev/null 2>&1 || true
  echo "已重新启用 IPv6 sysctl 参数，当前 IPv6 地址如下:"
  ip -6 addr show scope global 2>/dev/null || true
}

luopo_system_tools_network_priority_menu() {
  local sub_choice
  root_use || return 1
  while true; do
    clear
    send_stats "网络优先级切换"
    ui_frame_line
    echo "切换优先 IPv4 / IPv6"
    ui_frame_line
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "IPv4 优先" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "IPv6 优先" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "IPv6 原生恢复与状态检查" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) prefer_ipv4 ;;
      2)
        rm -f /etc/gai.conf
        echo "已切换为 IPv6 优先"
        send_stats "已切换为 IPv6 优先"
        ;;
      3) luopo_system_tools_recover_ipv6 ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_show_ports() {
  clear
  send_stats "查看端口占用状态"
  ss -tulnape
  press_enter
}
