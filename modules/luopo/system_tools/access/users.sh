#!/usr/bin/env bash
set -euo pipefail

luopo_system_tools_grant_sudo() {
  local username="$1" tmp_file target
  if ! id "$username" >/dev/null 2>&1; then
    echo "用户不存在"
    return 1
  fi
  target="/etc/sudoers.d/${username}"
  tmp_file="$(mktemp)" || return 1
  printf '%s ALL=(ALL:ALL) ALL\n' "$username" >"$tmp_file"
  chmod 440 "$tmp_file"
  if command -v visudo >/dev/null 2>&1 && ! visudo -cf "$tmp_file" >/dev/null 2>&1; then
    rm -f -- "$tmp_file"
    echo "sudoers 语法校验失败，未写入权限。" >&2
    return 1
  fi
  mv -f -- "$tmp_file" "$target"
  chmod 440 "$target"
  echo "已赋予 $username sudo 权限"
}

luopo_system_tools_user_management_menu() {
  local sub_choice new_username username
  root_use || return 1
  while true; do
    clear
    send_stats "用户管理"
    ui_frame_line
    echo "系统用户管理"
    ui_frame_line
    luopo_system_tools_print_user_table
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "账户操作" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "创建普通用户" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "创建高级用户" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "赋予 sudo 权限" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "移除 sudo 权限" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "删除用户" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1 | 2)
        read -r -p "请输入新用户名: " new_username || return 0
        if [[ ! "$new_username" =~ ^[a-z_][a-z0-9_-]{0,31}$ || "$new_username" == "root" ]]; then
          echo "用户名不合法（仅支持小写字母/数字/_/-，且不能为 root）。"
        elif [[ "$sub_choice" == "1" ]]; then
          create_user_with_sshkey "$new_username" false
        else
          create_user_with_sshkey "$new_username" true
        fi
        ;;
      3)
        read -r -p "请输入用户名: " username || return 0
        if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
          echo "用户名不合法。"
        else
          luopo_system_tools_grant_sudo "$username" || true
        fi
        ;;
      4)
        read -r -p "请输入用户名: " username || return 0
        if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
          echo "用户名不合法。"
        else
          rm -f -- "/etc/sudoers.d/${username}"
          echo "已移除 /etc/sudoers.d/${username} 授权文件（不会直接改写 /etc/sudoers）。"
        fi
        ;;
      5)
        read -r -p "请输入要删除的用户名: " username || return 0
        if [[ -z "$username" || "$username" == "root" || ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
          echo "用户名不合法或禁止删除 root。"
        elif ! id "$username" >/dev/null 2>&1; then
          echo "用户不存在"
        elif ui_confirm_yn "确认删除用户 ${username} 及其主目录？"; then
          rm -f -- "/etc/sudoers.d/${username}"
          userdel -r "$username" && echo "用户 $username 已删除"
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
