#!/usr/bin/env bash
set -euo pipefail

# Declarative single-container, Compose stack, and remote script drivers.

luopo_app_data_root() {
  printf '%s\n' "${LUOPO_DOCKER_APP_ROOT:-/home/docker}"
}

luopo_app_marketplace_port_is_busy() {
  local target_port="$1"
  local listeners local_address
  if command -v ss >/dev/null 2>&1; then
    listeners="$(ss -H -lntu "sport = :$target_port" 2>/dev/null || true)"
    [[ -n "$listeners" ]]
    return $?
  fi
  if command -v netstat >/dev/null 2>&1; then
    listeners="$(netstat -lntu 2>/dev/null || true)"
    while read -r _ _ _ local_address _; do
      if [[ "${local_address##*:}" == "$target_port" ]]; then
        return 0
      fi
    done <<<"$listeners"
  fi
  return 1
}

luopo_app_check_extra_ports() {
  local container_name="$1"
  shift
  local port_spec port_num conflict_hint

  if docker inspect --type container "$container_name" >/dev/null 2>&1; then
    return 0
  fi
  for port_spec in "$@"; do
    IFS='|' read -r port_num conflict_hint <<<"$port_spec"
    [[ -n "$port_num" ]] || continue
    if luopo_app_marketplace_port_is_busy "$port_num"; then
      if [[ -n "${conflict_hint:-}" ]]; then
        echo "端口 ${port_num} 已被占用: ${conflict_hint}" >&2
      else
        echo "端口 ${port_num} 已被占用，请释放端口后重试。" >&2
      fi
      return 1
    fi
  done
}

# Usage:
#   luopo_app_driver_container_install <container> <image> <dir_csv> <chmod_mode|-> <extra_ports_csv> -- <docker_run_args...>
luopo_app_driver_container_install() {
  local container_name="$1"
  local image_name="$2"
  local dir_csv="$3"
  local chmod_mode="$4"
  local extra_ports_csv="$5"
  shift 5
  if [[ "${1:-}" == "--" ]]; then
    shift
  fi

  local dir_entry
  local -a dirs=()
  local -a extra_ports=()
  local -a run_args=()

  if [[ -n "$dir_csv" && "$dir_csv" != "-" ]]; then
    IFS=';' read -r -a dirs <<<"$dir_csv"
    for dir_entry in "${dirs[@]}"; do
      [[ -n "$dir_entry" ]] || continue
      if [[ "$dir_entry" == file:* ]]; then
        dir_entry="${dir_entry#file:}"
        mkdir -p "$(dirname "$dir_entry")" || return 1
        touch "$dir_entry" || return 1
      else
        mkdir -p "$dir_entry" || return 1
      fi
    done
    if [[ -n "$chmod_mode" && "$chmod_mode" != "-" ]]; then
      for dir_entry in "${dirs[@]}"; do
        [[ -n "$dir_entry" && "$dir_entry" != file:* ]] || continue
        chmod -R "$chmod_mode" "$dir_entry" || return 1
      done
    fi
  fi

  if [[ -n "$extra_ports_csv" && "$extra_ports_csv" != "-" ]]; then
    IFS=';' read -r -a extra_ports <<<"$extra_ports_csv"
    luopo_app_check_extra_ports "$container_name" "${extra_ports[@]}" || return 1
  fi

  run_args=("$@")
  docker rm -f "$container_name" >/dev/null 2>&1 || true
  docker run -d --name "$container_name" --restart=always "${run_args[@]}" "$image_name" || return 1
}

# Usage:
#   luopo_app_driver_container_uninstall <container> <data_dir|-> [image...]
luopo_app_driver_container_uninstall() {
  local container_name="$1"
  local data_dir="$2"
  shift 2

  if [[ "${LUOPO_APP_MARKETPLACE_UNINSTALL_CONFIRMED:-0}" != "1" ]] \
    && ! ui_confirm_yn "确认卸载容器 ${container_name} 并删除应用数据？"; then
    echo "已取消"
    return 1
  fi

  if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
    echo "Docker 服务不可用，已取消卸载以保护现有数据。" >&2
    return 1
  fi
  if docker inspect --type container "$container_name" >/dev/null 2>&1; then
    if ! docker rm -f "$container_name" >/dev/null 2>&1 \
      || docker inspect --type container "$container_name" >/dev/null 2>&1; then
      echo "容器 ${container_name} 删除失败，已保留应用数据。" >&2
      return 1
    fi
  fi
  if (($# > 0)); then
    local image
    for image in "$@"; do
      if docker image inspect "$image" >/dev/null 2>&1 \
        && ! docker rmi -f "$image" >/dev/null 2>&1; then
        echo "镜像 ${image} 删除失败，已保留应用数据。" >&2
        return 1
      fi
    done
  fi

  if [[ -n "$data_dir" && "$data_dir" != "-" ]]; then
    rm -rf -- "$data_dir" || return 1
  fi
  echo "应用已卸载"
}

luopo_app_compose_resolve_project() {
  local default_project="$1"
  shift
  local candidate project=""

  if command -v docker >/dev/null 2>&1; then
    for candidate in "$@"; do
      [[ -n "$candidate" ]] || continue
      if docker inspect --type container "$candidate" >/dev/null 2>&1; then
        project="$(docker inspect --format '{{ index .Config.Labels "com.docker.compose.project" }}' "$candidate" 2>/dev/null || true)"
        if [[ -n "$project" && "$project" != "<no value>" ]]; then
          printf '%s\n' "$project"
          return 0
        fi
      fi
    done
  fi
  printf '%s\n' "$default_project"
}

luopo_app_driver_compose_up() {
  local compose_dir="$1"
  local project_name="$2"
  (
    cd "$compose_dir" || exit 1
    docker compose -p "$project_name" pull || exit 1
    docker compose -p "$project_name" up -d --remove-orphans || exit 1
  ) || return 1
}

luopo_app_driver_compose_down() {
  local compose_dir="$1"
  local project_name="$2"
  local root_dir="$3"

  if [[ "${LUOPO_APP_MARKETPLACE_UNINSTALL_CONFIRMED:-0}" != "1" ]] \
    && ! ui_confirm_yn "确认卸载 Compose 应用并删除应用数据？"; then
    echo "已取消"
    return 1
  fi

  if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
    echo "Docker 服务不可用，已取消卸载以保护现有数据。" >&2
    return 1
  fi
  if [[ -d "$compose_dir" ]]; then
    (
      cd "$compose_dir" || exit 1
      docker compose -p "$project_name" down --rmi all || exit 1
    ) || {
      echo "Compose 应用停止失败，已保留应用数据。" >&2
      return 1
    }
  fi

  if [[ -n "$root_dir" && "$root_dir" != "-" ]]; then
    rm -rf -- "$root_dir" || return 1
  fi
  echo "应用已卸载"
}

luopo_app_download_and_run_script() {
  local script_url="$1"
  shift || true
  local tmp_script

  tmp_script="$(mktemp "${TMPDIR:-/tmp}/luopo-app-script.XXXXXX")" || return 1
  if ! curl -fsSL "$script_url" -o "$tmp_script" || [[ ! -s "$tmp_script" ]]; then
    rm -f -- "$tmp_script"
    echo "脚本下载失败: $script_url" >&2
    return 1
  fi
  chmod +x "$tmp_script" || {
    rm -f -- "$tmp_script"
    return 1
  }
  if ! bash "$tmp_script" "$@"; then
    rm -f -- "$tmp_script"
    return 1
  fi
  rm -f -- "$tmp_script"
}
