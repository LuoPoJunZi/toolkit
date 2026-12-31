#!/usr/bin/env bash
set -euo pipefail

# Mirror, DNS, network card, log, and environment-variable operations.

luopo_system_tools_run_mirror_script() {
  local flag="${1:-}" tmp_script
  tmp_script="$(mktemp)" || return 1
  if ! curl -fsSL "https://linuxmirrors.cn/main.sh" -o "$tmp_script" || [[ ! -s "$tmp_script" ]]; then
    rm -f -- "$tmp_script"
    echo "LinuxMirrors 脚本下载失败。" >&2
    return 1
  fi
  if [[ -n "$flag" ]]; then
    bash "$tmp_script" "$flag"
  else
    bash "$tmp_script"
  fi
  rm -f -- "$tmp_script"
}

luopo_system_tools_switch_mirror_menu() {
  local sub_choice
  root_use || return 1
  while true; do
    clear
    ui_frame_line
    echo "接入 LinuxMirrors 切换系统更新源"
    ui_frame_line
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "中国大陆【默认】" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "中国大陆【教育网】" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "海外地区" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "智能切换更新源" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        send_stats "中国大陆默认源"
        luopo_system_tools_run_mirror_script
        ;;
      2)
        send_stats "中国大陆教育源"
        luopo_system_tools_run_mirror_script --edu
        ;;
      3)
        send_stats "海外源"
        luopo_system_tools_run_mirror_script --abroad
        ;;
      4)
        send_stats "智能切换更新源"
        luopo_system_tools_run_mirror_script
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

luopo_system_tools_dns_menu() {
  local sub_choice
  root_use || return 1
  send_stats "优化DNS"
  while true; do
    clear
    ui_frame_line
    echo "优化 DNS 地址"
    ui_frame_line
    echo "当前 DNS 配置:"
    cat /etc/resolv.conf 2>/dev/null || echo "无法读取 /etc/resolv.conf"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "国外 DNS (1.1.1.1 / 8.8.8.8)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "国内 DNS (223.5.5.5 / 183.60.83.19)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "手动编辑 DNS 配置" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "自动优化 DNS 配置" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        luopo_system_tools_write_dns "1.1.1.1" "8.8.8.8" "2606:4700:4700::1111" "2001:4860:4860::8888"
        echo "已切换到国外DNS"
        ;;
      2)
        luopo_system_tools_write_dns "223.5.5.5" "183.60.83.19" "2400:3200::1" "2400:da00::6666"
        echo "已切换到国内DNS"
        ;;
      3)
        luopo_install_package nano
        nano /etc/resolv.conf
        ;;
      4) auto_optimize_dns ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_show_nics() {
  local nic name state ipaddr mac
  ui_frame_line
  echo "当前网卡信息"
  ui_frame_line
  printf '%-14s %-10s %-18s %s\n' "网卡名" "状态" "IPv4地址" "MAC地址"
  ui_sep_line "${gl_kjlan:-}"
  for nic in /sys/class/net/*; do
    [[ -e "$nic" ]] || continue
    name="$(basename "$nic")"
    state="$(cat "$nic/operstate" 2>/dev/null || echo unknown)"
    ipaddr="$(ip -4 addr show "$name" 2>/dev/null | awk '/inet /{print $2}' | head -n1 || true)"
    mac="$(cat "$nic/address" 2>/dev/null || echo N/A)"
    printf '%-14s %-10s %-18s %s\n' "$name" "$state" "${ipaddr:-无}" "$mac"
  done
}

luopo_system_tools_network_card_menu() {
  local sub_choice nic
  send_stats "网卡管理工具"
  while true; do
    clear
    luopo_system_tools_show_nics
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "启用网卡" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "禁用网卡" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看网卡详细信息" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "刷新网卡信息" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请选择操作: " sub_choice || return 0
    case "$sub_choice" in
      1)
        read -r -p "请输入要启用的网卡名: " nic || return 0
        if ip link show "$nic" >/dev/null 2>&1; then
          ip link set "$nic" up && echo "网卡 $nic 已启用"
        else
          echo "网卡不存在"
        fi
        ;;
      2)
        read -r -p "请输入要禁用的网卡名: " nic || return 0
        if ip link show "$nic" >/dev/null 2>&1; then
          if ui_confirm_yn "禁用网卡 ${nic} 可能导致 SSH 断连，确认继续？"; then
            ip link set "$nic" down && echo "网卡 $nic 已禁用"
          else
            echo "已取消"
          fi
        else
          echo "网卡不存在"
        fi
        ;;
      3)
        read -r -p "请输入要查看的网卡名: " nic || return 0
        if ip link show "$nic" >/dev/null 2>&1; then
          ip addr show "$nic"
          if command -v ethtool >/dev/null 2>&1; then
            ethtool "$nic" 2>/dev/null | head -n 20 || true
          fi
        else
          echo "网卡不存在"
        fi
        ;;
      4) continue ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_show_log_overview() {
  ui_frame_line
  echo "系统日志概览"
  ui_frame_line
  echo "主机名: $(hostname)"
  echo "系统时间: $(date)"
  echo "[ /var/log 目录占用 ]"
  du -sh /var/log 2>/dev/null || true
  echo "[ journal 日志占用 ]"
  journalctl --disk-usage 2>/dev/null || echo "当前系统未启用 journalctl"
}

luopo_system_tools_log_menu() {
  local sub_choice lines svc trace_type clean_choice
  send_stats "系统日志管理工具"
  while true; do
    clear
    luopo_system_tools_show_log_overview
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "查看最近系统日志（journal）" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "查看指定服务日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看登录/安全日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "实时跟踪日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "清理旧 journal 日志" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请选择操作: " sub_choice || return 0
    case "$sub_choice" in
      1)
        read -r -p "查看最近多少行日志？[默认 100]: " lines || return 0
        lines="${lines:-100}"
        journalctl -n "$lines" --no-pager 2>/dev/null || echo "当前系统无法读取 journal 日志"
        ;;
      2)
        read -r -p "请输入服务名（如 sshd、nginx）: " svc || return 0
        journalctl -u "$svc" -n 100 --no-pager 2>/dev/null || echo "服务不存在或无 journal 日志"
        ;;
      3)
        echo "最近登录日志:"
        last -n 10 2>/dev/null || true
        echo "认证日志:"
        if [[ -f /var/log/secure ]]; then
          tail -n 20 /var/log/secure
        elif [[ -f /var/log/auth.log ]]; then
          tail -n 20 /var/log/auth.log
        else
          echo "未找到安全日志文件"
        fi
        ;;
      4)
        echo "1. 系统日志  2. 指定服务日志"
        read -r -p "选择跟踪类型: " trace_type || return 0
        if [[ "$trace_type" == "1" ]]; then
          journalctl -f
        elif [[ "$trace_type" == "2" ]]; then
          read -r -p "输入服务名: " svc || return 0
          journalctl -u "$svc" -f
        else
          echo "无效选择"
        fi
        ;;
      5)
        echo "1. 保留最近 7 天  2. 保留最近 3 天  3. 限制最大 500M"
        read -r -p "请选择清理方式: " clean_choice || return 0
        case "$clean_choice" in
          1) journalctl --vacuum-time=7d ;;
          2) journalctl --vacuum-time=3d ;;
          3) journalctl --vacuum-size=500M ;;
          *) echo "无效选项" ;;
        esac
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

luopo_system_tools_parse_env_file() {
  local file="$1" line var val
  [[ -f "$file" ]] || return 0
  echo ">>> 来源文件: $file"
  ui_sep_line "${gl_kjlan:-}"
  while IFS= read -r line; do
    var="$(printf '%s' "$line" | sed -E 's/^(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*).*/\2/')"
    val="$(printf '%s' "$line" | sed -E 's/^[^=]+=//')"
    printf '%-20s %s\n' "$var" "$val"
  done < <(grep -Ev '^[[:space:]]*(#|$)' "$file" | grep -E '^(export[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*=' || true)
}

luopo_system_tools_env_menu() {
  local bashrc="$HOME/.bashrc"
  local profile="$HOME/.profile"
  local current_user sub_choice var
  current_user="${USER:-$(id -un 2>/dev/null || echo root)}"
  send_stats "系统变量管理工具"

  while true; do
    clear
    ui_frame_line
    echo "系统环境变量管理"
    ui_frame_line
    echo "当前用户: $current_user"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "查看当前常用环境变量" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "查看 ~/.bashrc" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看 ~/.profile" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "编辑 ~/.bashrc" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "编辑 ~/.profile" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "重新加载环境变量" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请选择操作: " sub_choice || return 0
    case "$sub_choice" in
      1)
        printf '%-20s %s\n' "变量名" "值"
        ui_sep_line "${gl_kjlan:-}"
        for var in USER HOME SHELL LANG PWD; do
          printf '%-20s %s\n' "$var" "${!var:-}"
        done
        echo "PATH:"
        printf '%s\n' "${PATH:-}" | tr ':' '\n' | nl -ba
        luopo_system_tools_parse_env_file "$bashrc"
        luopo_system_tools_parse_env_file "$profile"
        ;;
      2)
        if [[ -f "$bashrc" ]]; then
          cat -n "$bashrc"
        else
          echo "文件不存在: $bashrc"
        fi
        ;;
      3)
        if [[ -f "$profile" ]]; then
          cat -n "$profile"
        else
          echo "文件不存在: $profile"
        fi
        ;;
      4)
        luopo_install_package nano
        nano "$bashrc"
        ;;
      5)
        luopo_install_package nano
        nano "$profile"
        ;;
      6)
        # shellcheck disable=SC1090
        [[ -f "$bashrc" ]] && source "$bashrc"
        # shellcheck disable=SC1090
        [[ -f "$profile" ]] && source "$profile"
        echo "环境变量已重新加载"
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
