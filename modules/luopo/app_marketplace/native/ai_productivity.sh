#!/usr/bin/env bash
set -euo pipefail

# Monitoring, AI, automation, and productivity applications.

luopo_app_marketplace_uptime_kuma_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "uptime-kuma" "louislam/uptime-kuma:latest" \
    "${app_root}/uptime-kuma/uptime-kuma-data" "-" "-" -- \
    -p "${app_port}:3001" \
    -v "${app_root}/uptime-kuma/uptime-kuma-data:/app/data"
}

luopo_app_marketplace_uptime_kuma_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "louislam/uptime-kuma:latest" \
    luopo_app_marketplace_uptime_kuma_install \
    "$app_port"
}

luopo_app_marketplace_uptime_kuma_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "uptime-kuma" "${app_root}/uptime-kuma" \
    "louislam/uptime-kuma:latest"
}

luopo_app_marketplace_uptime_kuma_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "9" \
    "UptimeKuma监控工具" \
    "uptime-kuma" \
    "louislam/uptime-kuma:latest" \
    "8022" \
    "Uptime Kuma 易于使用的自托管监控工具" \
    "官网介绍: https://github.com/louislam/uptime-kuma" \
    "luopo_app_marketplace_uptime_kuma_install" \
    "luopo_app_marketplace_uptime_kuma_update" \
    "luopo_app_marketplace_uptime_kuma_uninstall"
}

luopo_app_marketplace_beszel_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "beszel" "henrygd/beszel" \
    "${app_root}/beszel" "-" "-" -- \
    -v "${app_root}/beszel:/beszel_data" \
    -p "${app_port}:8090"
}

luopo_app_marketplace_beszel_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "henrygd/beszel" \
    luopo_app_marketplace_beszel_install \
    "$app_port"
}

luopo_app_marketplace_beszel_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "beszel" "${app_root}/beszel" \
    "henrygd/beszel"
}

luopo_app_marketplace_beszel_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "10" \
    "Beszel服务器监控" \
    "beszel" \
    "henrygd/beszel" \
    "8079" \
    "Beszel 轻量易用的服务器监控工具。" \
    "官网介绍: https://beszel.dev/zh/" \
    "luopo_app_marketplace_beszel_install" \
    "luopo_app_marketplace_beszel_update" \
    "luopo_app_marketplace_beszel_uninstall"
}

luopo_app_marketplace_komari_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "komari" "ghcr.io/komari-monitor/komari:latest" \
    "${app_root}/komari" "-" "-" -- \
    -p "${app_port}:25774" \
    -v "${app_root}/komari:/app/data" \
    -e ADMIN_USERNAME=admin \
    -e ADMIN_PASSWORD=1212156 \
    -e TZ=Asia/Shanghai
}

luopo_app_marketplace_komari_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "ghcr.io/komari-monitor/komari:latest" \
    luopo_app_marketplace_komari_install \
    "$app_port"
}

luopo_app_marketplace_komari_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "komari" "${app_root}/komari" \
    "ghcr.io/komari-monitor/komari:latest"
}

luopo_app_marketplace_komari_post_install() {
  echo "默认账号: admin"
  echo "默认密码: 1212156"
}

luopo_app_marketplace_komari_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "11" \
    "komari服务器监控工具" \
    "komari" \
    "ghcr.io/komari-monitor/komari:latest" \
    "8083" \
    "Komari 是轻量级的自托管服务器监控工具。" \
    "官网介绍: https://github.com/komari-monitor/komari" \
    "luopo_app_marketplace_komari_install" \
    "luopo_app_marketplace_komari_update" \
    "luopo_app_marketplace_komari_uninstall" \
    "luopo_app_marketplace_komari_post_install"
}

luopo_app_marketplace_stirling_pdf_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "s-pdf" "stirlingtools/stirling-pdf:latest" \
    "${app_root}/s-pdf/trainingData;${app_root}/s-pdf/extraConfigs;${app_root}/s-pdf/logs" "-" "-" -- \
    -p "${app_port}:8080" \
    -v "${app_root}/s-pdf/trainingData:/usr/share/tesseract-ocr/5/tessdata" \
    -v "${app_root}/s-pdf/extraConfigs:/configs" \
    -v "${app_root}/s-pdf/logs:/logs" \
    -e DOCKER_ENABLE_SECURITY=false
}

luopo_app_marketplace_stirling_pdf_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "stirlingtools/stirling-pdf:latest" \
    luopo_app_marketplace_stirling_pdf_install \
    "$app_port"
}

luopo_app_marketplace_stirling_pdf_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "s-pdf" "${app_root}/s-pdf" \
    "stirlingtools/stirling-pdf:latest" "frooodle/s-pdf:latest"
}

luopo_app_marketplace_stirling_pdf_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "67" \
    "StirlingPDF工具大全" \
    "s-pdf" \
    "stirlingtools/stirling-pdf:latest" \
    "8031" \
    "强大的本地托管 PDF 操作工具，支持拆分、合并、转换、压缩等。" \
    "官网介绍: https://github.com/Stirling-Tools/Stirling-PDF" \
    "luopo_app_marketplace_stirling_pdf_install" \
    "luopo_app_marketplace_stirling_pdf_update" \
    "luopo_app_marketplace_stirling_pdf_uninstall"
}

luopo_app_marketplace_drawio_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "drawio" "jgraph/drawio" \
    "${app_root}/drawio" "-" "-" -- \
    -p "${app_port}:8080" \
    -v "${app_root}/drawio:/var/lib/drawio"
}

luopo_app_marketplace_drawio_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "jgraph/drawio" \
    luopo_app_marketplace_drawio_install \
    "$app_port"
}

luopo_app_marketplace_drawio_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "drawio" "${app_root}/drawio" \
    "jgraph/drawio"
}

luopo_app_marketplace_drawio_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "68" \
    "drawio免费的在线图表软件" \
    "drawio" \
    "jgraph/drawio" \
    "8032" \
    "强大的在线图表绘制软件，支持思维导图、拓扑图和流程图。" \
    "官网介绍: https://www.drawio.com/" \
    "luopo_app_marketplace_drawio_install" \
    "luopo_app_marketplace_drawio_update" \
    "luopo_app_marketplace_drawio_uninstall"
}

luopo_app_marketplace_it_tools_install() {
  local app_port="$1"
  luopo_app_driver_container_install "it-tools" "corentinth/it-tools:latest" "-" "-" "-" -- \
    -p "${app_port}:80"
}

luopo_app_marketplace_it_tools_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "corentinth/it-tools:latest" \
    luopo_app_marketplace_it_tools_install \
    "$app_port"
}

luopo_app_marketplace_it_tools_uninstall() {
  luopo_app_driver_container_uninstall "it-tools" "-" \
    "corentinth/it-tools:latest"
}

luopo_app_marketplace_it_tools_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "66" \
    "it-tools工具箱" \
    "it-tools" \
    "corentinth/it-tools:latest" \
    "8064" \
    "面向开发者和 IT 工作者的实用工具合集。" \
    "官网介绍: https://github.com/CorentinTh/it-tools" \
    "luopo_app_marketplace_it_tools_install" \
    "luopo_app_marketplace_it_tools_update" \
    "luopo_app_marketplace_it_tools_uninstall"
}

luopo_app_marketplace_gpt_load_install() {
  local app_port="$1"
  local app_passwd="${2:-}"
  local app_root auth_file
  app_root="$(luopo_app_data_root)"
  auth_file="${app_root}/gpt-load/auth_key"

  if [[ -z "$app_passwd" && -f "$auth_file" ]]; then
    app_passwd="$(cat "$auth_file")"
  fi
  if [[ -z "$app_passwd" ]]; then
    app_passwd="$(luopo_app_marketplace_native_container_env gpt-load AUTH_KEY || true)"
  fi
  if [[ -z "$app_passwd" ]]; then
    read -r -p "设置 gpt-load 登录密钥（建议 sk- 开头）: " app_passwd || return 1
  fi
  if [[ -z "$app_passwd" ]]; then
    echo "登录密钥不能为空"
    return 1
  fi

  mkdir -p "${app_root}/gpt-load/data" || return 1
  printf '%s\n' "$app_passwd" >"$auth_file" || return 1
  chmod 600 "$auth_file" || return 1
  luopo_app_driver_container_install "gpt-load" "tbphp/gpt-load:latest" \
    "${app_root}/gpt-load/data" "-" "-" -- \
    -p "${app_port}:3001" \
    -e "AUTH_KEY=${app_passwd}" \
    -v "${app_root}/gpt-load/data:/app/data"
}

luopo_app_marketplace_gpt_load_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "tbphp/gpt-load:latest" \
    luopo_app_marketplace_gpt_load_install \
    "$app_port"
}

luopo_app_marketplace_gpt_load_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "gpt-load" "${app_root}/gpt-load" \
    "tbphp/gpt-load:latest"
}

luopo_app_marketplace_gpt_load_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "45" \
    "gpt-load高性能AI透明代理" \
    "gpt-load" \
    "tbphp/gpt-load:latest" \
    "8082" \
    "高性能 AI 接口透明代理服务。" \
    "官网介绍: https://www.gpt-load.com/" \
    "luopo_app_marketplace_gpt_load_install" \
    "luopo_app_marketplace_gpt_load_update" \
    "luopo_app_marketplace_gpt_load_uninstall"
}

luopo_app_marketplace_openwebui_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "open-webui" "ghcr.io/open-webui/open-webui:main" \
    "${app_root}/open-webui" "-" "-" -- \
    -p "${app_port}:8080" \
    -v "${app_root}/open-webui:/app/backend/data"
}

luopo_app_marketplace_openwebui_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "ghcr.io/open-webui/open-webui:main" \
    luopo_app_marketplace_openwebui_install \
    "$app_port"
}

luopo_app_marketplace_openwebui_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "open-webui" "${app_root}/open-webui" \
    "ghcr.io/open-webui/open-webui:main"
}

luopo_app_marketplace_openwebui_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "43" \
    "OpenWebUI自托管AI平台" \
    "open-webui" \
    "ghcr.io/open-webui/open-webui:main" \
    "8063" \
    "自托管大语言模型 Web UI，支持各类模型 API 接入。" \
    "官网介绍: https://github.com/open-webui/open-webui" \
    "luopo_app_marketplace_openwebui_install" \
    "luopo_app_marketplace_openwebui_update" \
    "luopo_app_marketplace_openwebui_uninstall"
}

luopo_app_marketplace_n8n_install() {
  local app_port="$1"
  local app_domain="${2:-}"
  local configure_proxy="0"
  local app_root domain_file
  app_root="$(luopo_app_data_root)"
  domain_file="${app_root}/n8n/domain.conf"

  if [[ -z "$app_domain" && -f "$domain_file" ]]; then
    app_domain="$(cat "$domain_file")"
  fi
  if [[ -z "$app_domain" ]]; then
    app_domain="$(luopo_app_marketplace_native_container_env n8n N8N_HOST || true)"
  fi
  if [[ -z "$app_domain" ]]; then
    luopo_app_marketplace_add_yuming || return 1
    app_domain="${yuming:-}"
    if [[ -z "$app_domain" || "$app_domain" == "0" ]]; then
      echo "已取消 n8n 安装。"
      return 1
    fi
    configure_proxy="1"
  fi

  mkdir -p "${app_root}/n8n" || return 1
  chmod -R 777 "${app_root}/n8n" || return 1
  printf '%s\n' "$app_domain" >"$domain_file" || return 1
  luopo_app_driver_container_install "n8n" "docker.n8n.io/n8nio/n8n" "-" "-" "-" -- \
    -p "${app_port}:5678" \
    -v "${app_root}/n8n:/home/node/.n8n" \
    -e "N8N_HOST=${app_domain}" \
    -e N8N_PORT=5678 \
    -e N8N_PROTOCOL=https \
    -e "WEBHOOK_URL=https://${app_domain}/" || return 1

  if [[ "$configure_proxy" == "1" ]]; then
    luopo_ldnmp_proxy_site "${app_domain}" 127.0.0.1 "${app_port}" || return 1
    luopo_app_marketplace_ip_address
    luopo_app_marketplace_block_container_port n8n "${ipv4_address:-}"
  fi
}

luopo_app_marketplace_n8n_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "docker.n8n.io/n8nio/n8n" \
    luopo_app_marketplace_n8n_install \
    "$app_port"
}

luopo_app_marketplace_n8n_uninstall() {
  local app_root domain_file saved_domain=""
  app_root="$(luopo_app_data_root)"
  domain_file="${app_root}/n8n/domain.conf"
  if [[ -f "$domain_file" ]]; then
    saved_domain="$(cat "$domain_file")"
  fi
  if [[ -n "$saved_domain" ]]; then
    luopo_app_marketplace_ip_address
    luopo_app_marketplace_delete_proxy_domain "$saved_domain"
    luopo_app_marketplace_clear_container_rules n8n "${ipv4_address:-}"
  fi
  luopo_app_driver_container_uninstall "n8n" "${app_root}/n8n" \
    "docker.n8n.io/n8nio/n8n"
}

luopo_app_marketplace_n8n_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "44" \
    "n8n自动化工作流平台" \
    "n8n" \
    "docker.n8n.io/n8nio/n8n" \
    "8065" \
    "强大的自动化工作流平台，适合自动化编排与 webhook 流程。" \
    "官网介绍: https://github.com/n8n-io/n8n" \
    "luopo_app_marketplace_n8n_install" \
    "luopo_app_marketplace_n8n_update" \
    "luopo_app_marketplace_n8n_uninstall"
}

luopo_app_marketplace_dify_install() {
  local app_port="$1"
  local app_root compose_dir env_file project_name
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/dify/docker"
  env_file="${compose_dir}/.env"

  luopo_install_package git || return 1
  luopo_app_marketplace_native_repo_sync "${gh_proxy:-}github.com/langgenius/dify.git" "${app_root}/dify" || return 1
  if [[ ! -f "$env_file" ]]; then
    cp "${compose_dir}/.env.example" "$env_file" || return 1
  fi
  luopo_app_marketplace_native_set_env_value "$env_file" EXPOSE_NGINX_PORT "${app_port}" || return 1
  if ! grep -q '^EXPOSE_NGINX_SSL_PORT=' "$env_file" 2>/dev/null; then
    luopo_app_marketplace_native_set_env_value "$env_file" EXPOSE_NGINX_SSL_PORT "8858" || return 1
  fi
  project_name="$(luopo_app_compose_resolve_project "dify" "dify-nginx-1" "docker-nginx-1")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name" || return 1
  chown -R 1001:1001 "${compose_dir}/volumes/app/storage" 2>/dev/null || true
  chmod -R 755 "${compose_dir}/volumes/app/storage" 2>/dev/null || true
}

luopo_app_marketplace_dify_update() {
  local app_port="$1"
  luopo_app_marketplace_dify_install "$app_port"
}

luopo_app_marketplace_dify_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "dify" "dify-nginx-1" "docker-nginx-1")"
  luopo_app_driver_compose_down "${app_root}/dify/docker" "$project_name" "${app_root}/dify"
}

luopo_app_marketplace_dify_menu() {
  local container_name="dify-nginx-1"
  if command -v docker >/dev/null 2>&1 && docker inspect --type container docker-nginx-1 >/dev/null 2>&1; then
    container_name="docker-nginx-1"
  fi
  luopo_app_marketplace_native_docker_app_menu \
    "41" \
    "Dify大模型知识库" \
    "$container_name" \
    "" \
    "8058" \
    "开源 LLM 应用开发平台，支持知识库、工作流与 Agent。" \
    "官网介绍: https://github.com/langgenius/dify" \
    "luopo_app_marketplace_dify_install" \
    "luopo_app_marketplace_dify_update" \
    "luopo_app_marketplace_dify_uninstall"
}

luopo_app_marketplace_newapi_install() {
  local app_port="$1"
  local app_root compose_dir project_name
  app_root="$(luopo_app_data_root)"
  compose_dir="${app_root}/new-api"

  luopo_install_package git || return 1
  luopo_app_marketplace_native_repo_sync "${gh_proxy:-}github.com/Calcium-Ion/new-api.git" "$compose_dir" || return 1
  sed -i \
    -e "s/- \"3000:3000\"/- \"${app_port}:3000\"/g" \
    -e 's/container_name: redis/container_name: redis-new-api/g' \
    -e 's/container_name: mysql/container_name: mysql-new-api/g' \
    "${compose_dir}/docker-compose.yml" || return 1
  project_name="$(luopo_app_compose_resolve_project "new-api" "new-api")"
  luopo_app_driver_compose_up "$compose_dir" "$project_name"
}

luopo_app_marketplace_newapi_update() {
  local app_port="$1"
  luopo_app_marketplace_newapi_install "$app_port"
}

luopo_app_marketplace_newapi_uninstall() {
  local app_root project_name
  app_root="$(luopo_app_data_root)"
  project_name="$(luopo_app_compose_resolve_project "new-api" "new-api")"
  luopo_app_driver_compose_down "${app_root}/new-api" "$project_name" "${app_root}/new-api"
}

luopo_app_marketplace_newapi_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "42" \
    "NewAPI大模型资产管理" \
    "new-api" \
    "" \
    "8059" \
    "OpenAI API 分发与额度管理面板。" \
    "官网介绍: https://github.com/Calcium-Ion/new-api" \
    "luopo_app_marketplace_newapi_install" \
    "luopo_app_marketplace_newapi_update" \
    "luopo_app_marketplace_newapi_uninstall"
}
