#!/usr/bin/env bash
set -euo pipefail

luopo_system_tools_sshkey_menu() {
  local real_status sub_choice keys_url
  root_use || return 1
  send_stats "用户密钥登录"
  while true; do
    clear
    real_status="$(grep -i '^PubkeyAuthentication' "${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}" 2>/dev/null | tr '[:upper:]' '[:lower:]' || true)"
    ui_frame_line
    if [[ "$real_status" =~ yes ]]; then
      echo -e "用户密钥登录模式 ${gl_lv:-}已启用${gl_bai:-}"
    else
      echo -e "用户密钥登录模式 ${gl_hui:-}未启用${gl_bai:-}"
    fi
    ui_frame_line
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "生成新密钥对" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "手动输入已有公钥" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "从 GitHub 导入已有公钥" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "从 URL 导入已有公钥" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "编辑公钥文件" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "查看本机密钥" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) add_sshkey ;;
      2) import_sshkey ;;
      3) fetch_github_ssh_keys ;;
      4)
        read -r -p "请输入您的远端公钥URL: " keys_url || return 0
        fetch_remote_ssh_keys "$keys_url"
        ;;
      5)
        luopo_install_package nano
        nano "$HOME/.ssh/authorized_keys"
        ;;
      6)
        ui_sep_line "${gl_kjlan:-}"
        echo "公钥信息:"
        cat "$HOME/.ssh/authorized_keys" 2>/dev/null || echo "未找到 authorized_keys"
        ui_sep_line "${gl_kjlan:-}"
        echo "私钥信息:"
        cat "$HOME/.ssh/sshkey" 2>/dev/null || echo "未找到 sshkey"
        ui_sep_line "${gl_kjlan:-}"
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
