#!/usr/bin/env bash
set -euo pipefail

# Shell prompt theme and locale operations.

luopo_system_tools_apply_shell_theme() {
  local ps1_line="$1"
  local target_file

  if command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
    target_file="$HOME/.bashrc"
  else
    target_file="$HOME/.profile"
  fi

  touch "$target_file"
  sed -i '/^PS1=/d' "$target_file"
  if [[ -n "$ps1_line" ]]; then
    printf '%s\n' "$ps1_line" >>"$target_file"
  fi

  echo -e "${gl_lv:-}变更完成。重新连接 SSH 后可查看变化！${gl_bai:-}"
  hash -r
}

luopo_system_tools_shell_theme_menu() {
  local choice ps1_line=""
  root_use || return 1

  send_stats "命令行美化工具"

  while true; do
    clear
    ui_frame_line
    echo "命令行美化工具"
    ui_frame_line
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "绿蓝红高亮主题" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "紫青黄高亮主题" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "红绿蓝高亮主题" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "青黄白高亮主题" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "白红绿高亮主题" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "黄蓝紫高亮主题" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "7." "${gl_bai:-}" "恢复默认无色主题" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "输入你的选择: " choice || return 0

    case "$choice" in
      1) ps1_line="PS1='\\[\\033[1;32m\\]\\u\\[\\033[0m\\]@\\[\\033[1;34m\\]\\h\\[\\033[0m\\] \\[\\033[1;31m\\]\\w\\[\\033[0m\\] # '" ;;
      2) ps1_line="PS1='\\[\\033[1;35m\\]\\u\\[\\033[0m\\]@\\[\\033[1;36m\\]\\h\\[\\033[0m\\] \\[\\033[1;33m\\]\\w\\[\\033[0m\\] # '" ;;
      3) ps1_line="PS1='\\[\\033[1;31m\\]\\u\\[\\033[0m\\]@\\[\\033[1;32m\\]\\h\\[\\033[0m\\] \\[\\033[1;34m\\]\\w\\[\\033[0m\\] # '" ;;
      4) ps1_line="PS1='\\[\\033[1;36m\\]\\u\\[\\033[0m\\]@\\[\\033[1;33m\\]\\h\\[\\033[0m\\] \\[\\033[1;37m\\]\\w\\[\\033[0m\\] # '" ;;
      5) ps1_line="PS1='\\[\\033[1;37m\\]\\u\\[\\033[0m\\]@\\[\\033[1;31m\\]\\h\\[\\033[0m\\] \\[\\033[1;32m\\]\\w\\[\\033[0m\\] # '" ;;
      6) ps1_line="PS1='\\[\\033[1;33m\\]\\u\\[\\033[0m\\]@\\[\\033[1;34m\\]\\h\\[\\033[0m\\] \\[\\033[1;35m\\]\\w\\[\\033[0m\\] # '" ;;
      7) ps1_line="" ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac

    luopo_system_tools_apply_shell_theme "$ps1_line"
    break_end
  done
}

luopo_system_tools_apply_locale() {
  local locale_name="$1"
  local locale_label="$2"

  root_use || return 1

  if command -v locale-gen >/dev/null 2>&1; then
    if [[ -f /etc/locale.gen ]] && ! grep -q "^${locale_name} UTF-8" /etc/locale.gen; then
      echo "${locale_name} UTF-8" >>/etc/locale.gen
    fi
    locale-gen "$locale_name" >/dev/null 2>&1 || locale-gen >/dev/null 2>&1 || true
  fi

  if command -v localectl >/dev/null 2>&1; then
    localectl set-locale "LANG=${locale_name}" 2>/dev/null || true
  fi

  if [[ -f /etc/default/locale || -d /etc/default ]]; then
    printf 'LANG=%s\nLC_ALL=%s\n' "$locale_name" "$locale_name" >/etc/default/locale
  fi

  if [[ -f /etc/locale.conf || -d /etc ]]; then
    printf 'LANG=%s\n' "$locale_name" >/etc/locale.conf
  fi

  export LANG="$locale_name"
  export LC_ALL="$locale_name"
  echo "已切换到${locale_label}。重新登录 SSH 后生效更完整。"
}

luopo_system_tools_language_menu() {
  local choice
  send_stats "切换系统语言"

  while true; do
    clear
    ui_frame_line
    echo "系统语言切换"
    ui_frame_line
    echo "当前系统语言: ${LANG:-未知}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "英文 (en_US.UTF-8)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "简体中文 (zh_CN.UTF-8)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "繁体中文 (zh_TW.UTF-8)" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "输入你的选择: " choice || return 0

    case "$choice" in
      1) luopo_system_tools_apply_locale "en_US.UTF-8" "英文" ;;
      2) luopo_system_tools_apply_locale "zh_CN.UTF-8" "简体中文" ;;
      3) luopo_system_tools_apply_locale "zh_TW.UTF-8" "繁体中文" ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}
