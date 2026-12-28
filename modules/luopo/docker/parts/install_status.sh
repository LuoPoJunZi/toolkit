#!/usr/bin/env bash
set -euo pipefail

# Docker installation, status, cleanup, and uninstall actions.

luopo_docker_install_or_update() {
  echo "开始安装/更新 Docker 环境..."
  if ! install_docker; then
    echo "Docker 环境安装/启动失败，请检查上方错误信息。" >&2
    return 1
  fi

  if ! docker compose version >/dev/null 2>&1; then
    if ! luopo_pkg_install docker-compose-plugin; then
      luopo_pkg_install docker-compose || true
    fi
  fi

  luopo_docker_service_action enable docker || true
  luopo_docker_service_action start docker || true

  echo "Docker 环境安装/更新完成"
  docker version --format 'Docker version {{.Server.Version}}' 2>/dev/null || true
  luopo_docker_compose_version
}

docker_global_status() {
  if ! docker_check_ready; then
    return 1
  fi

  echo "Docker版本"
  docker version --format 'Docker version {{.Server.Version}}' 2>/dev/null || docker version 2>/dev/null || true
  luopo_docker_compose_version
  echo

  echo "Docker镜像: $(luopo_docker_count_by_cmd docker images -q)"
  docker images 2>/dev/null || true
  echo

  echo "Docker容器: $(luopo_docker_count_by_cmd docker ps -a -q)"
  docker ps -a 2>/dev/null || true
  echo

  echo "Docker卷: $(luopo_docker_count_by_cmd docker volume ls -q)"
  docker volume ls 2>/dev/null || true
  echo

  echo "Docker网络: $(luopo_docker_count_by_cmd docker network ls -q)"
  docker network ls 2>/dev/null || true
}

luopo_docker_cleanup_all() {
  local stopped_containers dangling_images dangling_volumes
  if ! docker_check_ready; then
    return 1
  fi

  echo "========================================"
  echo "待清理的 Docker 资源预览"
  echo "========================================"
  docker system df 2>/dev/null || true
  echo "----------------------------------------"
  stopped_containers="$(docker ps -a --filter status=exited --filter status=created --format '  - 容器: {{.Names}} [{{.ID}}] ({{.Image}})' 2>/dev/null || true)"
  if [[ -n "$stopped_containers" ]]; then
    echo "已停止/未启动容器:"
    printf '%s\n' "$stopped_containers"
  else
    echo "已停止/未启动容器: 无"
  fi
  dangling_images="$(docker image ls --filter dangling=true --format '  - 悬空镜像: {{.ID}} ({{.Size}})' 2>/dev/null || true)"
  if [[ -n "$dangling_images" ]]; then
    echo "悬空镜像:"
    printf '%s\n' "$dangling_images"
  else
    echo "悬空镜像: 无"
  fi
  dangling_volumes="$(docker volume ls --filter dangling=true --format '  - 未使用卷: {{.Name}} ({{.Driver}})' 2>/dev/null || true)"
  if [[ -n "$dangling_volumes" ]]; then
    echo "未使用卷:"
    printf '%s\n' "$dangling_volumes"
  else
    echo "未使用卷: 无"
  fi
  echo "========================================"

  if ! docker_confirm_action "确认执行 docker system prune -a --volumes -f 清理以上及未使用的镜像？"; then
    return 0
  fi
  docker system prune -a --volumes -f
}

luopo_docker_uninstall_env() {
  local mgr
  if ! docker_confirm_action "将卸载 Docker 并删除 /var/lib/docker 全部数据，确认继续？"; then
    return 0
  fi

  luopo_docker_service_action stop docker || true
  luopo_docker_service_action stop containerd || true

  mgr="$(_luopo_active_pkg_mgr)"
  case "$mgr" in
    apt)
      DEBIAN_FRONTEND=noninteractive apt-get purge -y docker.io docker-ce docker-ce-cli containerd.io docker-compose-plugin docker-compose || true
      DEBIAN_FRONTEND=noninteractive apt-get autoremove -y || true
      rm -f /etc/apt/sources.list.d/docker.list /usr/share/keyrings/docker-archive-keyring.gpg
      ;;
    dnf | yum)
      "$mgr" remove -y docker docker-client docker-common docker-latest docker-engine docker-ce docker-ce-cli containerd.io docker-compose-plugin docker-compose || true
      ;;
    apk)
      apk del docker docker-cli docker-cli-compose docker-compose containerd || true
      ;;
    pacman)
      pacman -Rns --noconfirm docker docker-compose containerd || true
      ;;
    zypper)
      zypper remove -y docker docker-compose containerd || true
      ;;
    *)
      luopo_pkg_remove docker docker-ce docker-compose || true
      ;;
  esac

  rm -rf /var/lib/docker /var/lib/containerd /etc/docker
  echo "Docker 环境卸载完成"
}
