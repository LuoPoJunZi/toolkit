#!/usr/bin/env bash
set -euo pipefail

LUOPO_DOCKER_DAEMON_JSON="${LUOPO_DOCKER_DAEMON_JSON:-/etc/docker/daemon.json}"
DOCKER_ACTION_CANCELLED=0

# Shared Docker manager helpers.

luopo_docker_service_action() {
  local action="$1"
  local svc="$2"

  if command -v systemctl >/dev/null 2>&1; then
    systemctl "$action" "$svc" >/dev/null 2>&1
  elif command -v rc-service >/dev/null 2>&1; then
    if [[ "$action" == "enable" ]]; then
      rc-update add "$svc" default >/dev/null 2>&1
    else
      rc-service "$svc" "$action" >/dev/null 2>&1
    fi
  elif command -v service >/dev/null 2>&1; then
    service "$svc" "$action" >/dev/null 2>&1
  else
    return 1
  fi
}

luopo_docker_installed() {
  command -v docker >/dev/null 2>&1
}

luopo_docker_compose_version() {
  if docker compose version >/dev/null 2>&1; then
    docker compose version
    return
  fi
  if command -v docker-compose >/dev/null 2>&1; then
    docker-compose version --short 2>/dev/null | awk '{ print "Docker Compose version " $0 }'
    return
  fi
  echo "Docker Compose version N/A"
}

luopo_docker_count_by_cmd() {
  local out
  out="$("$@" 2>/dev/null || true)"
  if [[ -z "$out" ]]; then
    echo "0"
    return
  fi
  printf '%s\n' "$out" | sed '/^$/d' | wc -l | tr -d '[:space:]'
}

luopo_docker_counts() {
  local c i n v
  if ! luopo_docker_installed; then
    echo "未安装|0|0|0|0"
    return
  fi

  c="$(luopo_docker_count_by_cmd docker ps -a -q)"
  i="$(luopo_docker_count_by_cmd docker images -q)"
  n="$(luopo_docker_count_by_cmd docker network ls -q)"
  v="$(luopo_docker_count_by_cmd docker volume ls -q)"
  echo "已安装|${c}|${i}|${n}|${v}"
}

luopo_docker_print_overview() {
  local info state c i n v
  info="$(luopo_docker_counts)"
  IFS='|' read -r state c i n v <<<"$info"
  echo "状态: ${state}"
  echo "容器: ${c}  镜像: ${i}  网络: ${n}  卷: ${v}"
}

docker_check_ready() {
  if ! luopo_docker_installed; then
    echo "Docker 未安装，请先执行 '1. 安装更新Docker环境'"
    return 1
  fi
  if ! docker info >/dev/null 2>&1; then
    echo "Docker 服务未就绪，请先启动 Docker 服务"
    return 1
  fi
  return 0
}
