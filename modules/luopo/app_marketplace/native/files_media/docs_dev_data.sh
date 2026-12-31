#!/usr/bin/env bash
set -euo pipefail

# Password, code, document, and analytics applications.

luopo_app_marketplace_bitwarden_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "bitwarden" "vaultwarden/server" \
    "${app_root}/bitwarden/data" "-" "-" -- \
    -p "${app_port}:80" \
    -v "${app_root}/bitwarden/data:/data"
}

luopo_app_marketplace_bitwarden_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "vaultwarden/server" \
    luopo_app_marketplace_bitwarden_install \
    "$app_port"
}

luopo_app_marketplace_bitwarden_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "bitwarden" "${app_root}/bitwarden" \
    "vaultwarden/server"
}

luopo_app_marketplace_bitwarden_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "30" \
    "bitwarden密码管理器" \
    "bitwarden" \
    "vaultwarden/server" \
    "8072" \
    "你可以完全控制数据的自托管密码管理器。" \
    "官网介绍: https://bitwarden.com/" \
    "luopo_app_marketplace_bitwarden_install" \
    "luopo_app_marketplace_bitwarden_update" \
    "luopo_app_marketplace_bitwarden_uninstall"
}

luopo_app_marketplace_gitea_install() {
  local app_port="$1"
  local app_root compose_dir project_name
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/gitea"

  mkdir -p "${compose_dir}/gitea" "${compose_dir}/data" "${compose_dir}/postgres" || return 1
  curl -fsSL -o "${compose_dir}/docker-compose.yml" \
    "${gh_proxy:-}raw.githubusercontent.com/kejilion/docker/main/gitea-docker-compose.yml" || return 1
  sed -i "s/3000:3000/${app_port}:3000/g" "${compose_dir}/docker-compose.yml" || return 1
  project_name="$(luopo_app_compose_resolve_project "gitea" "gitea")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name"
}

luopo_app_marketplace_gitea_update() {
  local app_port="$1"
  luopo_app_marketplace_gitea_install "$app_port"
}

luopo_app_marketplace_gitea_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "gitea" "gitea")"
  luopo_app_driver_compose_down "${app_root}/gitea" "$project_name" "${app_root}/gitea"
}

luopo_app_marketplace_gitea_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "71" \
    "gitea私有代码仓库" \
    "gitea" \
    "" \
    "8091" \
    "轻量私有代码托管平台，提供接近 GitHub 的使用体验。" \
    "官网介绍: https://github.com/go-gitea/gitea" \
    "luopo_app_marketplace_gitea_install" \
    "luopo_app_marketplace_gitea_update" \
    "luopo_app_marketplace_gitea_uninstall"
}

luopo_app_marketplace_paperless_install() {
  local app_port="$1"
  local app_root compose_dir project_name
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/paperless"

  mkdir -p "${compose_dir}/export" "${compose_dir}/consume" || return 1
  curl -fsSL -o "${compose_dir}/docker-compose.yml" \
    "${gh_proxy:-}raw.githubusercontent.com/paperless-ngx/paperless-ngx/refs/heads/main/docker/compose/docker-compose.postgres-tika.yml" || return 1
  (
    cd "$compose_dir" || exit 1
    if [[ ! -f docker-compose.env ]]; then
      curl -fsSL -o docker-compose.env \
        "${gh_proxy:-}raw.githubusercontent.com/paperless-ngx/paperless-ngx/refs/heads/main/docker/compose/.env" || exit 1
    fi
    sed -i "s/8000:8000/${app_port}:8000/g" docker-compose.yml || exit 1
  ) || return 1
  project_name="$(luopo_app_compose_resolve_project "paperless" "paperless-webserver-1")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name"
}

luopo_app_marketplace_paperless_update() {
  local app_port="$1"
  luopo_app_marketplace_paperless_install "$app_port"
}

luopo_app_marketplace_paperless_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "paperless" "paperless-webserver-1")"
  luopo_app_driver_compose_down "${app_root}/paperless" "$project_name" "${app_root}/paperless"
}

luopo_app_marketplace_paperless_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "16" \
    "paperless文档管理平台" \
    "paperless-webserver-1" \
    "" \
    "8095" \
    "开源电子文档管理系统，适合纸质文件数字化与归档。" \
    "官网介绍: https://docs.paperless-ngx.com/" \
    "luopo_app_marketplace_paperless_install" \
    "luopo_app_marketplace_paperless_update" \
    "luopo_app_marketplace_paperless_uninstall"
}

luopo_app_marketplace_umami_install() {
  local app_port="$1"
  local app_root compose_dir project_name
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/umami"

  luopo_install_package git || return 1
  luopo_app_marketplace_native_repo_sync "${gh_proxy:-}github.com/umami-software/umami.git" "$compose_dir" || return 1
  sed -i "s/3000:3000/${app_port}:3000/g" "${compose_dir}/docker-compose.yml" || return 1
  project_name="$(luopo_app_compose_resolve_project "umami" "umami-umami-1")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name"
}

luopo_app_marketplace_umami_update() {
  local app_port="$1"
  luopo_app_marketplace_umami_install "$app_port"
}

luopo_app_marketplace_umami_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "umami" "umami-umami-1")"
  luopo_app_driver_compose_down "${app_root}/umami" "$project_name" "${app_root}/umami"
}

luopo_app_marketplace_umami_post_install() {
  echo "初始用户名: admin"
  echo "初始密码: umami"
}

luopo_app_marketplace_umami_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "63" \
    "Umami网站统计工具" \
    "umami-umami-1" \
    "" \
    "8103" \
    "开源、轻量、隐私友好的网站分析工具。" \
    "官网介绍: https://github.com/umami-software/umami" \
    "luopo_app_marketplace_umami_install" \
    "luopo_app_marketplace_umami_update" \
    "luopo_app_marketplace_umami_uninstall" \
    "luopo_app_marketplace_umami_post_install"
}
