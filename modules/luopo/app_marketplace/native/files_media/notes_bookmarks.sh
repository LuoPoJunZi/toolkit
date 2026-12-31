#!/usr/bin/env bash
set -euo pipefail

# Notes, bookmarks, and personal knowledge applications.

luopo_app_marketplace_memos_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "memos" "neosmemo/memos:stable" \
    "${app_root}/memos" "-" "-" -- \
    -p "${app_port}:5230" \
    -v "${app_root}/memos:/var/opt/memos"
}

luopo_app_marketplace_memos_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "neosmemo/memos:stable" \
    luopo_app_marketplace_memos_install \
    "$app_port"
}

luopo_app_marketplace_memos_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "memos" "${app_root}/memos" \
    "neosmemo/memos:stable"
}

luopo_app_marketplace_memos_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "61" \
    "Memos网页备忘录" \
    "memos" \
    "neosmemo/memos:stable" \
    "8023" \
    "Memos 是一款轻量级、自托管的备忘录中心。" \
    "官网介绍: https://github.com/usememos/memos" \
    "luopo_app_marketplace_memos_install" \
    "luopo_app_marketplace_memos_update" \
    "luopo_app_marketplace_memos_uninstall"
}

luopo_app_marketplace_siyuan_install() {
  local app_port="$1"
  local app_passwd="${2:-}"
  local app_root auth_file
  app_root="$(luopo_app_data_root)"
  auth_file="${app_root}/siyuan/access_auth_code"

  if [[ -z "$app_passwd" && -f "$auth_file" ]]; then
    app_passwd="$(cat "$auth_file")"
  fi
  if [[ -z "$app_passwd" ]]; then
    app_passwd="$(luopo_app_marketplace_native_container_arg siyuan "--accessAuthCode=" || true)"
  fi
  if [[ -z "$app_passwd" ]]; then
    read -r -p "设置思源笔记登录密码: " app_passwd || return 1
  fi
  if [[ -z "$app_passwd" ]]; then
    echo "登录密码不能为空"
    return 1
  fi

  mkdir -p "${app_root}/siyuan/workspace" || return 1
  printf '%s\n' "$app_passwd" >"$auth_file" || return 1
  chmod 600 "$auth_file" || return 1
  docker rm -f siyuan >/dev/null 2>&1 || true
  docker run -d \
    --name siyuan \
    --restart=always \
    -v "${app_root}/siyuan/workspace:/siyuan/workspace" \
    -p "${app_port}:6806" \
    -e PUID=1001 \
    -e PGID=1002 \
    b3log/siyuan \
    --workspace=/siyuan/workspace/ \
    --accessAuthCode="${app_passwd}" || return 1
}

luopo_app_marketplace_siyuan_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "b3log/siyuan" \
    luopo_app_marketplace_siyuan_install \
    "$app_port"
}

luopo_app_marketplace_siyuan_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "siyuan" "${app_root}/siyuan" \
    "b3log/siyuan"
}

luopo_app_marketplace_siyuan_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "64" \
    "思源笔记" \
    "siyuan" \
    "b3log/siyuan" \
    "8105" \
    "隐私优先的知识管理系统。" \
    "官网介绍: https://github.com/siyuan-note/siyuan" \
    "luopo_app_marketplace_siyuan_install" \
    "luopo_app_marketplace_siyuan_update" \
    "luopo_app_marketplace_siyuan_uninstall"
}

luopo_app_marketplace_karakeep_install() {
  local app_port="$1"
  local app_root compose_dir env_file project_name nextauth_secret meili_key
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/karakeep/docker"
  env_file="${compose_dir}/.env"

  luopo_install_package git openssl || return 1
  luopo_app_marketplace_native_repo_sync "${gh_proxy:-}github.com/karakeep-app/karakeep.git" "${app_root}/karakeep" || return 1
  if [[ ! -f "$env_file" ]]; then
    cp "${compose_dir}/.env.sample" "$env_file" || return 1
    nextauth_secret="$(openssl rand -base64 32)" || return 1
    meili_key="$(openssl rand -hex 16)" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" NEXTAUTH_SECRET "$nextauth_secret" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" MEILI_MASTER_KEY "$meili_key" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" NEXTAUTH_URL "http://localhost:${app_port}" || return 1
  fi
  luopo_app_marketplace_native_set_env_value "$env_file" KARAKEEP_PORT "${app_port}" || return 1
  sed -i "s/3000:3000/${app_port}:3000/g" "${compose_dir}/docker-compose.yml" || return 1
  project_name="$(luopo_app_compose_resolve_project "karakeep" "karakeep-web-1" "docker-web-1")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name"
}

luopo_app_marketplace_karakeep_update() {
  local app_port="$1"
  luopo_app_marketplace_karakeep_install "$app_port"
}

luopo_app_marketplace_karakeep_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "karakeep" "karakeep-web-1" "docker-web-1")"
  luopo_app_driver_compose_down "${app_root}/karakeep/docker" "$project_name" "${app_root}/karakeep"
}

luopo_app_marketplace_karakeep_menu() {
  local container_name="karakeep-web-1"
  if command -v docker >/dev/null 2>&1 && docker inspect --type container docker-web-1 >/dev/null 2>&1; then
    container_name="docker-web-1"
  fi
  luopo_app_marketplace_native_docker_app_menu \
    "65" \
    "Karakeep书签管理" \
    "$container_name" \
    "" \
    "8110" \
    "自托管书签应用，带有 AI 辅助能力。" \
    "官网介绍: https://github.com/karakeep-app/karakeep" \
    "luopo_app_marketplace_karakeep_install" \
    "luopo_app_marketplace_karakeep_update" \
    "luopo_app_marketplace_karakeep_uninstall"
}

luopo_app_marketplace_linkwarden_install() {
  local app_port="$1"
  local admin_password="" nextauth_secret postgres_password current_url=""
  local app_root compose_dir env_file project_name
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/linkwarden"
  env_file="${compose_dir}/.env"

  luopo_install_package curl openssl || return 1
  mkdir -p "$compose_dir" || return 1
  curl -fsSL "${gh_proxy:-}raw.githubusercontent.com/linkwarden/linkwarden/refs/heads/main/docker-compose.yml" \
    -o "${compose_dir}/docker-compose.yml" || return 1
  if [[ ! -f "$env_file" ]]; then
    curl -fsSL "${gh_proxy:-}raw.githubusercontent.com/linkwarden/linkwarden/refs/heads/main/.env.sample" \
      -o "$env_file" || return 1
    admin_password="$(openssl rand -hex 8)" || return 1
    nextauth_secret="$(openssl rand -base64 32)" || return 1
    postgres_password="$(openssl rand -base64 16)" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" NEXTAUTH_SECRET "${nextauth_secret}" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" POSTGRES_PASSWORD "${postgres_password}" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" ADMIN_EMAIL "admin@example.com" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" ADMIN_PASSWORD "${admin_password}" || return 1
    luopo_app_marketplace_native_set_env_value "$env_file" NEXTAUTH_URL "http://localhost:${app_port}" || return 1
  else
    current_url="$(awk -F= '$1 == "NEXTAUTH_URL" { sub(/^[^=]*=/, ""); print; exit }' "$env_file")"
    if [[ -z "$current_url" || "$current_url" =~ ^http://localhost(:[0-9]+)?/?$ ]]; then
      luopo_app_marketplace_native_set_env_value "$env_file" NEXTAUTH_URL "http://localhost:${app_port}" || return 1
    fi
  fi
  sed -i "s/3000:3000/${app_port}:3000/g" "${compose_dir}/docker-compose.yml" || return 1
  if ! grep -q '^NEXT_PUBLIC_CREDENTIALS_ENABLED=' "$env_file" 2>/dev/null; then
    luopo_app_marketplace_native_set_env_value "$env_file" NEXT_PUBLIC_CREDENTIALS_ENABLED "true" || return 1
  fi
  project_name="$(luopo_app_compose_resolve_project "linkwarden" "linkwarden-linkwarden-1")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name" || return 1
  if [[ -n "$admin_password" ]]; then
    echo "默认管理员: admin@example.com"
    echo "默认密码: ${admin_password}"
  else
    echo "已保留现有 Linkwarden 配置与管理员凭据。"
  fi
}

luopo_app_marketplace_linkwarden_update() {
  local app_port="$1"
  luopo_app_marketplace_linkwarden_install "$app_port"
}

luopo_app_marketplace_linkwarden_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "linkwarden" "linkwarden-linkwarden-1")"
  luopo_app_driver_compose_down "${app_root}/linkwarden" "$project_name" "${app_root}/linkwarden"
}

luopo_app_marketplace_linkwarden_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "62" \
    "linkwarden书签管理" \
    "linkwarden-linkwarden-1" \
    "" \
    "8080" \
    "团队与个人书签归档管理工具。" \
    "官网介绍: https://github.com/linkwarden/linkwarden" \
    "luopo_app_marketplace_linkwarden_install" \
    "luopo_app_marketplace_linkwarden_update" \
    "luopo_app_marketplace_linkwarden_uninstall"
}
