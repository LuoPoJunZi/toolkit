#!/usr/bin/env bash
set -euo pipefail

# Hostname, crontab, and hosts-file operations.

luopo_system_tools_change_hostname_menu() {
  local sub_choice new_hostname
  root_use || return 1
  while true; do
    clear
    ui_frame_line
    echo "修改主机名"
    ui_frame_line
    echo "当前主机名: $(hostname)"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "修改主机名" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        read -r -p "请输入新的主机名（输入0取消）: " new_hostname || return 0
        [[ "$new_hostname" == "0" ]] && continue
        if [[ ! "$new_hostname" =~ ^[A-Za-z0-9][A-Za-z0-9.-]*$ ]]; then
          echo "主机名不合法。"
          press_enter
          continue
        fi
        if command -v hostnamectl >/dev/null 2>&1; then
          hostnamectl set-hostname "$new_hostname"
        else
          hostname "$new_hostname"
          echo "$new_hostname" >/etc/hostname
        fi
        if grep -q '^127\.0\.1\.1' /etc/hosts 2>/dev/null; then
          sed -i "s/^127\.0\.1\.1.*/127.0.1.1 $new_hostname/" /etc/hosts
        else
          echo "127.0.1.1 $new_hostname" >>/etc/hosts
        fi
        echo "主机名已更新为: $new_hostname"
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

luopo_system_tools_crontab_menu() {
  local sub_choice cron_day cron_weekday cron_time cron_hour cron_minute cron_command cron_keyword tmp_file
  root_use || return 1
  check_crontab_installed || return 1
  while true; do
    clear
    ui_frame_line
    echo "定时任务管理"
    ui_frame_line
    crontab -l 2>/dev/null || echo "暂无定时任务"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "添加每月任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "添加每周任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "添加每日任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "添加每小时任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "删除含关键字的任务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "编辑当前任务" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        read -r -p "请输入日期 (1-31，输入0取消): " cron_day || return 0
        [[ "$cron_day" == "0" ]] && continue
        read -r -p "请输入时间 (HH:MM): " cron_time || return 0
        read -r -p "请输入任务命令: " cron_command || return 0
        IFS=: read -r cron_hour cron_minute <<<"$cron_time"
        if [[ ! "$cron_day" =~ ^([1-9]|[12][0-9]|3[01])$ || ! "$cron_hour" =~ ^([01]?[0-9]|2[0-3])$ || ! "$cron_minute" =~ ^[0-5]?[0-9]$ || -z "$cron_command" ]]; then
          echo "参数不合法。"
        else
          tmp_file="$(mktemp)" || return 1
          {
            crontab -l 2>/dev/null || true
            printf '%s %s %s * * %s\n' "$cron_minute" "$cron_hour" "$cron_day" "$cron_command"
          } >"$tmp_file"
          crontab "$tmp_file"
          rm -f -- "$tmp_file"
        fi
        ;;
      2)
        read -r -p "请输入星期几 (0-6, 0=周日): " cron_weekday || return 0
        read -r -p "请输入时间 (HH:MM): " cron_time || return 0
        read -r -p "请输入任务命令: " cron_command || return 0
        IFS=: read -r cron_hour cron_minute <<<"$cron_time"
        if [[ ! "$cron_weekday" =~ ^[0-6]$ || ! "$cron_hour" =~ ^([01]?[0-9]|2[0-3])$ || ! "$cron_minute" =~ ^[0-5]?[0-9]$ || -z "$cron_command" ]]; then
          echo "参数不合法。"
        else
          tmp_file="$(mktemp)" || return 1
          {
            crontab -l 2>/dev/null || true
            printf '%s %s * * %s %s\n' "$cron_minute" "$cron_hour" "$cron_weekday" "$cron_command"
          } >"$tmp_file"
          crontab "$tmp_file"
          rm -f -- "$tmp_file"
        fi
        ;;
      3)
        read -r -p "请输入时间 (HH:MM): " cron_time || return 0
        read -r -p "请输入任务命令: " cron_command || return 0
        IFS=: read -r cron_hour cron_minute <<<"$cron_time"
        if [[ ! "$cron_hour" =~ ^([01]?[0-9]|2[0-3])$ || ! "$cron_minute" =~ ^[0-5]?[0-9]$ || -z "$cron_command" ]]; then
          echo "参数不合法。"
        else
          tmp_file="$(mktemp)" || return 1
          {
            crontab -l 2>/dev/null || true
            printf '%s %s * * * %s\n' "$cron_minute" "$cron_hour" "$cron_command"
          } >"$tmp_file"
          crontab "$tmp_file"
          rm -f -- "$tmp_file"
        fi
        ;;
      4)
        read -r -p "请输入分钟 (0-59): " cron_minute || return 0
        read -r -p "请输入任务命令: " cron_command || return 0
        if [[ ! "$cron_minute" =~ ^[0-5]?[0-9]$ || -z "$cron_command" ]]; then
          echo "参数不合法。"
        else
          tmp_file="$(mktemp)" || return 1
          {
            crontab -l 2>/dev/null || true
            printf '%s * * * * %s\n' "$cron_minute" "$cron_command"
          } >"$tmp_file"
          crontab "$tmp_file"
          rm -f -- "$tmp_file"
        fi
        ;;
      5)
        read -r -p "请输入要删除任务的关键字（输入0取消）: " cron_keyword || return 0
        [[ "$cron_keyword" == "0" || -z "$cron_keyword" ]] && continue
        luopo_crontab_remove_pattern "$cron_keyword"
        echo "已删除包含关键字的定时任务"
        ;;
      6) crontab -e ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_hosts_delete_literal() {
  local keyword="$1"
  local hosts_file="${LUOPO_HOSTS_FILE:-/etc/hosts}"
  local tmp_file

  [[ -n "$keyword" ]] || return 1
  if [[ "$keyword" == "localhost" || "$keyword" == "127.0.0.1" || "$keyword" == "::1" ]]; then
    echo "安全保护: 拒绝按关键字删除系统回环记录 (${keyword})。" >&2
    return 1
  fi
  [[ -f "$hosts_file" ]] || return 1

  tmp_file="$(mktemp)" || return 1
  if ! awk -v kw="$keyword" '
    $0 ~ /^[[:space:]]*(127\.0\.0\.1|::1)[[:space:]]+localhost([[:space:]]|$)/ { print; next }
    index($0, kw) == 0 { print }
  ' "$hosts_file" >"$tmp_file"; then
    rm -f -- "$tmp_file"
    return 1
  fi
  cat "$tmp_file" >"$hosts_file" || {
    rm -f -- "$tmp_file"
    return 1
  }
  rm -f -- "$tmp_file"
}

luopo_system_tools_hosts_menu() {
  local hosts_file sub_choice addhost delhost
  root_use || return 1
  hosts_file="${LUOPO_HOSTS_FILE:-/etc/hosts}"
  while true; do
    clear
    ui_frame_line
    echo "本机 hosts 解析列表"
    ui_frame_line
    cat "$hosts_file" 2>/dev/null || echo "无法读取 ${hosts_file}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "添加新的解析" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "删除解析地址" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        read -r -p "请输入解析记录 (格式: 1.2.3.4 example.com，输入0取消): " addhost || return 0
        [[ "$addhost" == "0" || -z "$addhost" ]] && continue
        printf '%s\n' "$addhost" >>"$hosts_file"
        send_stats "本地host解析新增"
        echo "已添加解析记录"
        ;;
      2)
        read -r -p "请输入要删除的字面关键字或域名（输入0取消）: " delhost || return 0
        [[ "$delhost" == "0" || -z "$delhost" ]] && continue
        if luopo_system_tools_hosts_delete_literal "$delhost"; then
          send_stats "本地host解析删除"
          echo "已删除匹配记录"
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
