#!/usr/bin/env bash
set -euo pipefail

# General maintenance and helper menus.

luopo_system_tools_run_remote_script() {
  local url="$1"
  shift || true
  local tmp_script
  tmp_script="$(mktemp)" || return 1
  if ! curl -fsSL "$url" -o "$tmp_script" || [[ ! -s "$tmp_script" ]]; then
    rm -f -- "$tmp_script"
    echo "脚本下载失败: $url" >&2
    return 1
  fi
  chmod +x "$tmp_script"
  if ! bash "$tmp_script" "$@"; then
    rm -f -- "$tmp_script"
    return 1
  fi
  rm -f -- "$tmp_script"
}

luopo_system_tools_fix_openssh() {
  root_use || return 1
  send_stats "修复SSH高危漏洞"
  if ! ui_confirm_yn "将下载并执行 OpenSSH 升级脚本，建议提前准备备用控制台，确认继续？"; then
    echo "已取消"
    break_end
    return 0
  fi
  luopo_system_tools_run_remote_script "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/main/upgrade_openssh9.8p1.sh" || true
  break_end
}

luopo_system_tools_one_click_tune() {
  root_use || return 1
  send_stats "一条龙调优"
  ui_frame_line
  echo "一条龙系统调优"
  ui_frame_line
  echo "将执行以下优化项:"
  echo "1. 优化系统更新源并更新系统"
  echo "2. 清理系统垃圾文件"
  echo -e "3. 设置虚拟内存 ${gl_huang:-}1G${gl_bai:-}"
  echo -e "4. 设置 SSH 端口号为 ${gl_huang:-}5522${gl_bai:-}"
  echo "5. 启动 fail2ban 防御 SSH 暴力破解"
  echo "6. 开放所有端口"
  echo -e "7. 开启 ${gl_huang:-}BBR${gl_bai:-} 加速"
  echo -e "8. 设置时区到 ${gl_huang:-}Asia/Shanghai${gl_bai:-}"
  echo "9. 自动优化 DNS 地址"
  echo -e "10. 设置网络为 ${gl_huang:-}IPv4 优先${gl_bai:-}"
  echo "11. 安装基础工具与 Docker"
  echo "12. Linux 系统内核参数优化"
  ui_frame_line
  if ! ui_confirm_yn "确定一键保养吗？"; then
    echo "已取消"
    press_enter
    return 0
  fi

  clear
  send_stats "一条龙调优启动"
  luopo_system_tools_run_remote_script "https://linuxmirrors.cn/main.sh" || true
  linux_update || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 1/12. 更新系统到最新"
  linux_clean || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 2/12. 清理系统垃圾文件"
  add_swap 1024 || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 3/12. 设置虚拟内存 1G"
  new_ssh_port 5522 || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 4/12. 设置 SSH 端口号为 5522"
  f2b_install_sshd || true
  f2b_status || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 5/12. 启动 fail2ban"
  iptables_open || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 6/12. 开放所有端口"
  bbr_on || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 7/12. 开启 BBR 加速"
  set_timedate Asia/Shanghai || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 8/12. 设置时区到上海"
  auto_optimize_dns || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 9/12. 自动优化 DNS 地址"
  prefer_ipv4 || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 10/12. 设置网络为 IPv4 优先"
  install_docker || true
  luopo_install_package wget sudo tar unzip socat btop nano vim || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 11/12. 安装基础工具"
  luopo_system_tools_run_remote_script "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/refs/heads/main/network-optimize.sh" || true
  echo -e "[${gl_lv:-}OK${gl_bai:-}] 12/12. Linux 系统内核参数优化"
  echo -e "${gl_lv:-}一条龙系统调优已完成${gl_bai:-}"
  press_enter
}

luopo_system_tools_history_menu() {
  local history_file="" file
  clear
  send_stats "命令行历史记录"
  for file in "$HOME/.bash_history" "$HOME/.ash_history" "$HOME/.zsh_history" "$HOME/.local/share/fish/fish_history"; do
    if [[ -f "$file" ]]; then
      history_file="$file"
      break
    fi
  done

  if [[ -n "$history_file" ]]; then
    echo "历史记录文件: $history_file"
    ui_sep_line "${gl_kjlan:-}"
    cat -n "$history_file"
  else
    echo "未找到可用的历史记录文件"
  fi
  press_enter
}

luopo_system_tools_command_favorites() {
  clear
  send_stats "命令收藏夹"
  echo "正在启动命令收藏夹安装/管理脚本..."
  luopo_system_tools_run_remote_script "${gh_proxy:-}raw.githubusercontent.com/byJoey/cmdbox/refs/heads/main/install.sh" || true
  break_end
}

luopo_system_tools_generate_credentials() {
  clear
  send_stats "用户信息生成器"
  luopo_system_tools_print_generated_credentials
  press_enter
}

luopo_system_tools_timezone_menu() {
  local sub_choice
  root_use || return 1
  send_stats "换时区"
  while true; do
    clear
    ui_frame_line
    echo "系统时区调整"
    ui_frame_line
    echo "当前系统时区: $(current_timezone)"
    echo "当前系统时间: $(date +"%Y-%m-%d %H:%M:%S")"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "亚洲与大洋洲" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "上海 (Asia/Shanghai)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "香港 (Asia/Hong_Kong)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "东京 (Asia/Tokyo)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "首尔 (Asia/Seoul)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "新加坡 (Asia/Singapore)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "加尔各答 (Asia/Kolkata)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "7." "${gl_bai:-}" "迪拜 (Asia/Dubai)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "8." "${gl_bai:-}" "悉尼 (Australia/Sydney)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "9." "${gl_bai:-}" "曼谷 (Asia/Bangkok)" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "欧洲" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "11." "${gl_bai:-}" "伦敦 (Europe/London)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "12." "${gl_bai:-}" "巴黎 (Europe/Paris)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "13." "${gl_bai:-}" "柏林 (Europe/Berlin)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "14." "${gl_bai:-}" "莫斯科 (Europe/Moscow)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "15." "${gl_bai:-}" "阿姆斯特丹 (Europe/Amsterdam)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "16." "${gl_bai:-}" "马德里 (Europe/Madrid)" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "美洲与标准时间" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "21." "${gl_bai:-}" "洛杉矶 (America/Los_Angeles)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "22." "${gl_bai:-}" "纽约 (America/New_York)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "23." "${gl_bai:-}" "温哥华 (America/Vancouver)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "24." "${gl_bai:-}" "墨西哥城 (America/Mexico_City)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "25." "${gl_bai:-}" "圣保罗 (America/Sao_Paulo)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "26." "${gl_bai:-}" "布宜诺斯艾利斯 (Argentina)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "31." "${gl_bai:-}" "UTC" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0

    case "$sub_choice" in
      1) set_timedate Asia/Shanghai ;;
      2) set_timedate Asia/Hong_Kong ;;
      3) set_timedate Asia/Tokyo ;;
      4) set_timedate Asia/Seoul ;;
      5) set_timedate Asia/Singapore ;;
      6) set_timedate Asia/Kolkata ;;
      7) set_timedate Asia/Dubai ;;
      8) set_timedate Australia/Sydney ;;
      9) set_timedate Asia/Bangkok ;;
      11) set_timedate Europe/London ;;
      12) set_timedate Europe/Paris ;;
      13) set_timedate Europe/Berlin ;;
      14) set_timedate Europe/Moscow ;;
      15) set_timedate Europe/Amsterdam ;;
      16) set_timedate Europe/Madrid ;;
      21) set_timedate America/Los_Angeles ;;
      22) set_timedate America/New_York ;;
      23) set_timedate America/Vancouver ;;
      24) set_timedate America/Mexico_City ;;
      25) set_timedate America/Sao_Paulo ;;
      26) set_timedate America/Argentina/Buenos_Aires ;;
      31) set_timedate UTC ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_feedback() {
  clear
  send_stats "反馈渠道"
  echo "欢迎反馈 LuoPo VPS Toolkit 的使用建议与问题。"
  echo "GitHub Issues: https://github.com/LuoPoJunZi/toolkit/issues"
  echo "项目主页: https://github.com/LuoPoJunZi/toolkit"
  press_enter
}

luopo_system_tools_privacy_menu() {
  local sub_choice status_message
  root_use || return 1
  while true; do
    clear
    status_message="${gl_hui:-}已禁用统计采集${gl_bai:-}"
    ui_frame_line
    echo "隐私与安全"
    ui_frame_line
    echo "当前 LuoPo VPS Toolkit 默认关闭统计采集。"
    echo -e "当前状态: $status_message"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "查看当前状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "保持关闭" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) echo "当前版本默认关闭统计采集，无需额外处理。" ;;
      2) echo "统计采集保持关闭。" ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    press_enter
  done
}

luopo_system_tools_command_help() {
  clear
  k_info
  press_enter
}

luopo_system_tools_uninstall_menu() {
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/uninstall.sh"
  uninstall_toolkit
}
