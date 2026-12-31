#!/usr/bin/env bash
set -euo pipefail

# Traffic guard, Telegram monitoring, and Fail2ban operations.

luopo_system_tools_crontab_without() {
  local pattern="$1"

  { crontab -l 2>/dev/null || true; } | grep -Fv -- "$pattern" || true
}

luopo_system_tools_crontab_without_traffic_reboot() {
  local pattern='^[[:space:]]*0[[:space:]]+1[[:space:]]+([1-9]|[12][0-9]|3[01])[[:space:]]+\*[[:space:]]+\*[[:space:]]+reboot([[:space:]]+# luopo-traffic-reset)?[[:space:]]*$'

  { crontab -l 2>/dev/null || true; } | grep -Ev -- "$pattern" || true
}

luopo_system_tools_traffic_shutdown_menu() {
  local sub_choice rx_threshold_gb tx_threshold_gb reset_day
  root_use || return 1
  while true; do
    clear
    ui_frame_line
    echo "限流自动关机"
    ui_frame_line
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "开启限流关机功能" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "停用限流关机功能" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        echo "如果实际服务器为 100G 流量，可设置阈值为 95G 提前关机。"
        read -r -p "请输入进站流量阈值（单位 G，默认100）: " rx_threshold_gb || return 0
        rx_threshold_gb="${rx_threshold_gb:-100}"
        read -r -p "请输入出站流量阈值（单位 G，默认100）: " tx_threshold_gb || return 0
        tx_threshold_gb="${tx_threshold_gb:-100}"
        read -r -p "请输入流量重置日期（默认每月1日）: " reset_day || return 0
        reset_day="${reset_day:-1}"
        if [[ ! "$rx_threshold_gb" =~ ^[0-9]+([.][0-9]+)?$ || ! "$tx_threshold_gb" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
          echo "流量阈值必须是非负数字。"
          break_end
          continue
        fi
        if [[ ! "$reset_day" =~ ^([1-9]|[12][0-9]|3[01])$ ]]; then
          echo "重置日期必须是 1-31。"
          break_end
          continue
        fi
        if ! curl -fsSL -o "$HOME/Limiting_Shut_down.sh" "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/main/Limiting_Shut_down1.sh"; then
          echo "限流脚本下载失败。"
          break_end
          continue
        fi
        chmod +x "$HOME/Limiting_Shut_down.sh"
        sed -i "s/110/${rx_threshold_gb}/g" "$HOME/Limiting_Shut_down.sh"
        sed -i "s/120/${tx_threshold_gb}/g" "$HOME/Limiting_Shut_down.sh"
        check_crontab_installed || {
          break_end
          continue
        }
        {
          luopo_system_tools_crontab_without 'Limiting_Shut_down.sh'
          printf '* * * * * %s\n' "$HOME/Limiting_Shut_down.sh"
        } | crontab -
        {
          luopo_system_tools_crontab_without_traffic_reboot
          printf '0 1 %s * * reboot # luopo-traffic-reset\n' "$reset_day"
        } | crontab -
        echo "限流关机已设置"
        send_stats "限流关机已设置"
        ;;
      2)
        check_crontab_installed || {
          break_end
          continue
        }
        luopo_system_tools_crontab_without 'Limiting_Shut_down.sh' | crontab -
        luopo_system_tools_crontab_without_traffic_reboot | crontab -
        rm -f -- "$HOME/Limiting_Shut_down.sh"
        echo "已关闭限流关机功能"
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

luopo_system_tools_tg_monitor_menu() {
  root_use || return 1
  send_stats "电报预警"
  ui_frame_line
  echo "TG-bot 监控预警功能"
  ui_frame_line
  echo "需要配置 TG 机器人 API 和接收预警的用户 ID。"
  echo "支持 CPU、内存、硬盘、流量、SSH 登录监控。"
  if ! ui_confirm_yn "确定继续安装/配置吗？"; then
    echo "已取消"
    press_enter
    return 0
  fi

  send_stats "电报预警启用"
  if ! luopo_install_package nano tmux bc jq || ! check_crontab_installed; then
    echo "依赖安装失败，已取消配置。"
    press_enter
    return 1
  fi
  if [[ ! -f "$HOME/TG-check-notify.sh" ]]; then
    if ! curl -fsSL -o "$HOME/TG-check-notify.sh" "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/main/TG-check-notify.sh"; then
      echo "预警脚本下载失败。"
      press_enter
      return 1
    fi
  fi
  chmod +x "$HOME/TG-check-notify.sh"
  nano "$HOME/TG-check-notify.sh"
  tmux kill-session -t TG-check-notify >/dev/null 2>&1 || true
  tmux new -d -s TG-check-notify "$HOME/TG-check-notify.sh"
  {
    luopo_system_tools_crontab_without 'TG-check-notify.sh'
    printf '@reboot tmux new -d -s TG-check-notify %s\n' "$HOME/TG-check-notify.sh"
  } | crontab -
  if curl -fsSL -o "$HOME/TG-SSH-check-notify.sh" "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/main/TG-SSH-check-notify.sh" >/dev/null 2>&1; then
    sed -i "3i$(grep '^TELEGRAM_BOT_TOKEN=' "$HOME/TG-check-notify.sh" || true)" "$HOME/TG-SSH-check-notify.sh" >/dev/null 2>&1 || true
    sed -i "4i$(grep '^CHAT_ID=' "$HOME/TG-check-notify.sh" || true)" "$HOME/TG-SSH-check-notify.sh" >/dev/null 2>&1 || true
    chmod +x "$HOME/TG-SSH-check-notify.sh"
    if ! grep -q 'bash ~/TG-SSH-check-notify.sh' "$HOME/.profile" >/dev/null 2>&1; then
      echo 'bash ~/TG-SSH-check-notify.sh' >>"$HOME/.profile"
      if command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
        echo 'source ~/.profile' >>"$HOME/.bashrc"
      fi
    fi
  fi
  echo "TG-bot 预警系统已启动"
  press_enter
}

luopo_system_tools_fail2ban_menu() {
  local sub_choice
  root_use || return 1
  send_stats "ssh防御"
  while true; do
    clear
    ui_frame_line
    echo -e "SSH防御程序 $(luopo_system_tools_fail2ban_status_label)"
    ui_frame_line
    echo "fail2ban 是一个 SSH 防止暴力破解工具"
    echo "官网介绍: ${gh_proxy:-}github.com/fail2ban/fail2ban"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装防御程序" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "查看 SSH 拦截记录" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看最近防御日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "查看运行状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "编辑配置文件（nano）" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "9." "${gl_bai:-}" "卸载防御程序" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        f2b_install_sshd
        f2b_status
        ;;
      2)
        if command -v fail2ban-client >/dev/null 2>&1; then
          fail2ban-client status sshd 2>/dev/null || fail2ban-client status
        else
          echo "未安装 fail2ban"
        fi
        ;;
      3) tail -n 80 /var/log/fail2ban.log 2>/dev/null || echo "未找到 /var/log/fail2ban.log" ;;
      4)
        if command -v fail2ban-client >/dev/null 2>&1; then
          fail2ban-client status
        else
          echo "未安装 fail2ban"
        fi
        ;;
      5)
        luopo_install_package nano
        mkdir -p /etc/fail2ban
        nano /etc/fail2ban/jail.local
        ;;
      9)
        if ui_confirm_yn "确认卸载 Fail2ban 并删除配置目录？"; then
          luopo_remove_package fail2ban
          rm -rf /etc/fail2ban
          echo "Fail2Ban 防御程序已卸载"
        else
          echo "已取消"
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
