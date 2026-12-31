#!/usr/bin/env bash
set -euo pipefail

# Private music, video, and photo-gallery applications.

luopo_app_marketplace_navidrome_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "navidrome" "deluan/navidrome:latest" \
    "${app_root}/navidrome/music;${app_root}/navidrome/data" "-" "-" -- \
    --user "$(id -u):$(id -g)" \
    -v "${app_root}/navidrome/music:/music" \
    -v "${app_root}/navidrome/data:/data" \
    -p "${app_port}:4533" \
    -e ND_LOGLEVEL=info
}

luopo_app_marketplace_navidrome_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "deluan/navidrome:latest" \
    luopo_app_marketplace_navidrome_install \
    "$app_port"
}

luopo_app_marketplace_navidrome_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "navidrome" "${app_root}/navidrome" \
    "deluan/navidrome:latest"
}

luopo_app_marketplace_navidrome_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "51" \
    "Navidrome私有音乐服务器" \
    "navidrome" \
    "deluan/navidrome:latest" \
    "8071" \
    "轻量、高性能的私有音乐流媒体服务器。" \
    "官网介绍: https://www.navidrome.org/" \
    "luopo_app_marketplace_navidrome_install" \
    "luopo_app_marketplace_navidrome_update" \
    "luopo_app_marketplace_navidrome_uninstall"
}

luopo_app_marketplace_jellyfin_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "jellyfin" "jellyfin/jellyfin" \
    "${app_root}/jellyfin/config;${app_root}/jellyfin/cache;${app_root}/jellyfin/media" "777" "-" -- \
    --user root \
    --volume "${app_root}/jellyfin/config:/config" \
    --volume "${app_root}/jellyfin/cache:/cache" \
    --mount "type=bind,source=${app_root}/jellyfin/media,target=/media" \
    -p "${app_port}:8096" \
    -p 7359:7359/udp
}

luopo_app_marketplace_jellyfin_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "jellyfin/jellyfin" \
    luopo_app_marketplace_jellyfin_install \
    "$app_port"
}

luopo_app_marketplace_jellyfin_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "jellyfin" "${app_root}/jellyfin" \
    "jellyfin/jellyfin"
}

luopo_app_marketplace_jellyfin_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "52" \
    "jellyfin媒体管理系统" \
    "jellyfin" \
    "jellyfin/jellyfin" \
    "8086" \
    "Jellyfin 是一款开源媒体服务器软件。" \
    "官网介绍: https://jellyfin.org/" \
    "luopo_app_marketplace_jellyfin_install" \
    "luopo_app_marketplace_jellyfin_update" \
    "luopo_app_marketplace_jellyfin_uninstall"
}

luopo_app_marketplace_immich_install() {
  local app_port="$1"
  local app_root compose_dir db_password project_name
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/immich_server"

  luopo_install_package curl openssl || return 1
  mkdir -p "$compose_dir" || return 1
  curl -fsSL -o "${compose_dir}/docker-compose.yml" \
    "${gh_proxy:-}github.com/immich-app/immich/releases/latest/download/docker-compose.yml" || return 1
  (
    cd "$compose_dir" || exit 1
    if [[ ! -f .env ]]; then
      curl -fsSL -o .env "${gh_proxy:-}github.com/immich-app/immich/releases/latest/download/example.env" || exit 1
      db_password="$(openssl rand -hex 16)" || exit 1
      luopo_app_marketplace_native_set_env_value .env DB_PASSWORD "$db_password" || exit 1
    fi
    luopo_app_marketplace_native_set_env_value .env IMMICH_PORT "${app_port}" || exit 1
    sed -i "s/2283:2283/${app_port}:2283/g" docker-compose.yml || exit 1
  ) || return 1
  project_name="$(luopo_app_compose_resolve_project "immich" "immich_server")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name"
}

luopo_app_marketplace_immich_update() {
  local app_port="$1"
  luopo_app_marketplace_immich_install "$app_port"
}

luopo_app_marketplace_immich_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "immich" "immich_server")"
  luopo_app_driver_compose_down "${app_root}/immich_server" "$project_name" "${app_root}/immich_server"
}

luopo_app_marketplace_immich_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "17" \
    "immich图片视频管理器" \
    "immich_server" \
    "" \
    "8085" \
    "高性能自托管照片和视频管理解决方案。" \
    "官网介绍: https://github.com/immich-app/immich" \
    "luopo_app_marketplace_immich_install" \
    "luopo_app_marketplace_immich_update" \
    "luopo_app_marketplace_immich_uninstall"
}
