#!/usr/bin/env bash
set -euo pipefail

luopo_workspace_bootstrap() {
  return 0
}

luopo_workspace_finish() {
  break_end
}

luopo_workspace_bashrc_file() {
  printf '%s\n' "${LUOPO_WORKSPACE_BASHRC:-$HOME/.bashrc}"
}

luopo_workspace_list_sessions() {
  tmux list-sessions 2>/dev/null || echo "暂无工作区"
}

luopo_workspace_invalid_choice() {
  echo "无效的输入!"
  press_enter
}

luopo_workspace_run_named_session() {
  local session_name="$1"
  clear
  luopo_install_package tmux || return 1
  send_stats "启动工作区$session_name"
  tmux_run "$session_name"
  return 0
}

luopo_workspace_send_command() {
  local command_text="$1"
  clear
  luopo_install_package tmux || return 1
  tmux_run_d "$command_text"
  send_stats "注入命令到后台工作区"
  luopo_workspace_finish
}

luopo_workspace_delete_session() {
  local session_name="$1"
  if [[ -z "${session_name:-}" ]]; then
    echo "未输入工作区名称"
    luopo_workspace_finish
    return 0
  fi

  if tmux kill-session -t "$session_name" 2>/dev/null; then
    echo "已删除工作区: $session_name"
  else
    echo "未找到或无法删除工作区: $session_name"
  fi
  send_stats "删除工作区"
  luopo_workspace_finish
}

luopo_workspace_is_ssh_mode_enabled() {
  local bashrc_file
  bashrc_file="$(luopo_workspace_bashrc_file)"
  grep -qE '# >>> luopo-workspace-ssh >>>|tmux attach-session -t sshd' "$bashrc_file" 2>/dev/null
}

luopo_workspace_enable_ssh_mode() {
  local bashrc_file
  bashrc_file="$(luopo_workspace_bashrc_file)"
  luopo_install_package tmux || return 1
  send_stats "启动工作区sshd"
  if ! luopo_workspace_is_ssh_mode_enabled; then
    mkdir -p "$(dirname "$bashrc_file")"
    touch "$bashrc_file"
    cat >>"$bashrc_file" <<'EOF'

# >>> luopo-workspace-ssh >>>
if [[ $- == *i* && -t 0 && -t 1 && -z "${TMUX:-}" ]] && command -v tmux >/dev/null 2>&1; then
  tmux attach-session -t sshd || tmux new-session -s sshd
fi
# <<< luopo-workspace-ssh <<<
EOF
  fi
  tmux_run "sshd"
  return 0
}

luopo_workspace_disable_ssh_mode() {
  local bashrc_file tmp_file
  bashrc_file="$(luopo_workspace_bashrc_file)"
  if [[ -f "$bashrc_file" ]]; then
    tmp_file="$(mktemp "$(dirname "$bashrc_file")/.bashrc.XXXXXX")" || return 1
    awk '
      /^# >>> luopo-workspace-ssh >>>$/ { skip_marker = 1; next }
      skip_marker && /^# <<< luopo-workspace-ssh <<<$/ { skip_marker = 0; next }
      skip_marker { next }
      /^# 自动进入 tmux 会话$/ { skip_legacy = 1; next }
      skip_legacy && /^fi$/ { skip_legacy = 0; next }
      skip_legacy { next }
      { print }
    ' "$bashrc_file" >"$tmp_file" || {
      rm -f -- "$tmp_file"
      return 1
    }
    chmod --reference="$bashrc_file" "$tmp_file" 2>/dev/null || true
    mv -f -- "$tmp_file" "$bashrc_file"
  fi
  tmux kill-session -t sshd 2>/dev/null || true
  return 0
}
