#!/usr/bin/env bash
set -euo pipefail

luopo_docker_ready() {
  command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1
}

luopo_docker_start_service() {
  if command -v systemctl >/dev/null 2>&1; then
    systemctl enable --now docker 2>/dev/null || true
  elif command -v rc-update >/dev/null 2>&1 && command -v rc-service >/dev/null 2>&1; then
    rc-update add docker default 2>/dev/null || true
    rc-service docker start 2>/dev/null || true
  elif command -v service >/dev/null 2>&1; then
    service docker start 2>/dev/null || true
  fi
}

install_docker() {
  local tmp_script=""

  if luopo_docker_ready; then
    return 0
  fi

  if command -v docker >/dev/null 2>&1; then
    luopo_docker_start_service
    if luopo_docker_ready; then
      return 0
    fi
  fi

  printf '%b正在安装 docker 环境...%b\n' "${gl_kjlan:-}" "${gl_bai:-}"
  luopo_pkg_install curl || return 1

  tmp_script="$(mktemp)" || return 1
  if curl -fsSL --connect-timeout 10 https://get.docker.com -o "$tmp_script"; then
    if ! sh "$tmp_script"; then
      rm -f -- "$tmp_script"
      return 1
    fi
  else
    echo "官方 Docker 安装源不可用，尝试镜像安装源..." >&2
    if curl -fsSL --connect-timeout 10 https://linuxmirrors.cn/docker.sh -o "$tmp_script"; then
      if ! bash "$tmp_script" --designated-source "mirrors.aliyun.com/docker-ce" --protocol "https" --install-latest true --close-firewall false --ignore-backup-tips; then
        rm -f -- "$tmp_script"
        return 1
      fi
    else
      rm -f -- "$tmp_script"
      echo "Docker 安装脚本下载失败。" >&2
      return 1
    fi
  fi
  rm -f -- "$tmp_script"

  luopo_docker_start_service
  luopo_docker_ready
}

tmux_run() {
  local session="${1:-${SESSION_NAME:-}}"
  if [[ -z "$session" ]]; then
    echo "未设置 tmux 会话名" >&2
    return 1
  fi

  if tmux has-session -t "$session" 2>/dev/null; then
    tmux attach-session -t "$session"
  else
    tmux new -s "$session"
  fi
}

tmux_run_d() {
  local cmd="${1:-${tmuxd:-}}"
  local base_name="tmuxd"
  local tmuxd_id=1

  if [[ -z "$cmd" ]]; then
    echo "未设置后台 tmux 命令" >&2
    return 1
  fi

  while tmux has-session -t "${base_name}-${tmuxd_id}" 2>/dev/null; do
    tmuxd_id=$((tmuxd_id + 1))
  done

  tmux new -d -s "${base_name}-${tmuxd_id}" "$cmd"
}
