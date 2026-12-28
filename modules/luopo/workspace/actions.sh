#!/usr/bin/env bash
set -euo pipefail

luopo_workspace_open_work1() { luopo_workspace_run_named_session "work1"; }
luopo_workspace_open_work2() { luopo_workspace_run_named_session "work2"; }
luopo_workspace_open_work3() { luopo_workspace_run_named_session "work3"; }
luopo_workspace_open_work4() { luopo_workspace_run_named_session "work4"; }
luopo_workspace_open_work5() { luopo_workspace_run_named_session "work5"; }
luopo_workspace_open_work6() { luopo_workspace_run_named_session "work6"; }
luopo_workspace_open_work7() { luopo_workspace_run_named_session "work7"; }
luopo_workspace_open_work8() { luopo_workspace_run_named_session "work8"; }
luopo_workspace_open_work9() { luopo_workspace_run_named_session "work9"; }
luopo_workspace_open_work10() { luopo_workspace_run_named_session "work10"; }

luopo_workspace_manage_ssh_mode() {
  local status_text ssh_mode_choice=""

  while true; do
    clear
    status_text="关闭"
    if luopo_workspace_is_ssh_mode_enabled; then
      status_text="开启"
    fi
    send_stats "SSH常驻模式"
    ui_frame_line
    echo "SSH常驻模式 ($status_text)"
    ui_frame_line
    echo "开启后交互式 SSH 登录会直接回到常驻工作区。"
    ui_sep_line "${gl_kjlan:-}"
    menu_item "1" "开启常驻模式"
    menu_item "2" "关闭常驻模式"
    ui_sep_line "${gl_kjlan:-}"
    menu_item "0" "返回上级菜单"
    ui_frame_line
    read -r -p "请输入你的选择: " ssh_mode_choice || return 0

    case "$ssh_mode_choice" in
      1)
        luopo_workspace_enable_ssh_mode
        return 0
        ;;
      2)
        luopo_workspace_disable_ssh_mode
        luopo_workspace_finish
        return 0
        ;;
      0)
        return 0
        ;;
      *)
        luopo_workspace_invalid_choice
        ;;
    esac
  done
}

luopo_workspace_enter_custom() {
  local session_name=""
  read -r -p "请输入创建或进入的工作区名称（如 work1，输入0取消）: " session_name || return 0
  if [[ "$session_name" == "0" ]]; then
    return 0
  fi
  if [[ -z "$session_name" ]]; then
    echo "未输入工作区名称"
    luopo_workspace_finish
    return 0
  fi
  if [[ ! "$session_name" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "工作区名称只能包含字母、数字、点、下划线和连字符。" >&2
    luopo_workspace_finish
    return 0
  fi
  luopo_workspace_run_named_session "$session_name"
}

luopo_workspace_inject_command() {
  local tmux_command=""
  read -r -p "请输入你要后台执行的命令（输入0取消）: " tmux_command || return 0
  if [[ "$tmux_command" == "0" ]]; then
    return 0
  fi
  if [[ -z "$tmux_command" ]]; then
    echo "未输入后台命令"
    luopo_workspace_finish
    return 0
  fi
  luopo_workspace_send_command "$tmux_command"
}

luopo_workspace_remove_custom() {
  local output choice index selected_session
  local -a sessions=()

  output="$(tmux list-sessions -F '#{session_name}' 2>/dev/null || true)"
  while IFS= read -r selected_session; do
    [[ -n "$selected_session" ]] || continue
    sessions+=("$selected_session")
  done <<<"$output"

  if ((${#sessions[@]} == 0)); then
    echo "当前没有可删除的工作区。"
    luopo_workspace_finish
    return 0
  fi

  ui_frame_line
  echo "选择要删除的工作区"
  ui_frame_line
  for index in "${!sessions[@]}"; do
    menu_item "$((index + 1))" "${sessions[$index]}"
  done
  ui_sep_line "${gl_kjlan:-}"
  menu_item "0" "取消返回"
  ui_frame_line
  read -r -p "请输入编号: " choice || return 0
  if [[ "$choice" == "0" ]]; then
    return 0
  fi
  if [[ ! "$choice" =~ ^[0-9]+$ ]] || ((choice < 1 || choice > ${#sessions[@]})); then
    echo "无效编号"
    luopo_workspace_finish
    return 0
  fi

  selected_session="${sessions[$((choice - 1))]}"
  if ! ui_confirm_yn "确认删除工作区 ${selected_session}？"; then
    echo "已取消"
    return 0
  fi
  luopo_workspace_delete_session "$selected_session"
}
