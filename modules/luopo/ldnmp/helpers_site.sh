#!/usr/bin/env bash
set -euo pipefail

if ! declare -F ui_frame_line >/dev/null; then
  # shellcheck disable=SC1091
  source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/core/ui.sh"
fi

luopo_ldnmp_web_root() {
  printf '%s\n' "${LUOPO_WEB_ROOT:-/home/web}"
}

luopo_ldnmp_db_cred() {
  local key="$1"
  local compose_file
  compose_file="$(luopo_ldnmp_web_root)/docker-compose.yml"
  [[ -f "$compose_file" ]] || return 0
  awk -F: -v k="$key" '$0 ~ k ":" { sub(/^[^:]*:/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print; exit }' "$compose_file"
}

luopo_ldnmp_is_ip() {
  local value="$1"
  local ipv4_pattern='^[0-9]{1,3}(\.[0-9]{1,3}){3}$'
  local ipv6_pattern='^(([0-9A-Fa-f]{1,4}:){1,7}:|([0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}|::1)$'
  [[ "$value" =~ $ipv4_pattern || "$value" =~ $ipv6_pattern ]]
}

luopo_ldnmp_valid_port() {
  [[ "${1:-}" =~ ^[0-9]{1,5}$ ]] || return 1
  ((10#$1 >= 1 && 10#$1 <= 65535))
}

luopo_ldnmp_validate_domain() {
  local value="${1:-}"
  [[ -n "$value" && "$value" != "0" ]] || return 1
  [[ "$value" != *".."* && "$value" != *"/"* ]] || return 1
  if luopo_ldnmp_is_ip "$value"; then
    return 0
  fi
  [[ "$value" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]]
}

luopo_ldnmp_latest_file() {
  local directory="$1"
  local pattern="$2"
  local candidate latest=""

  [[ -d "$directory" ]] || return 0
  while IFS= read -r -d '' candidate; do
    if [[ -z "$latest" || "$candidate" -nt "$latest" ]]; then
      latest="$candidate"
    fi
  done < <(find "$directory" -maxdepth 1 -type f -name "$pattern" -print0 2>/dev/null)

  printf '%s\n' "$latest"
}

luopo_ldnmp_list_files_by_mtime() {
  local directory="$1"
  local pattern="$2"

  [[ -d "$directory" ]] || return 0
  find "$directory" -maxdepth 1 -type f -name "$pattern" -printf '%T@\t%p\0' 2>/dev/null \
    | sort -z -nr \
    | cut -z -f2- \
    | tr '\0' '\n'
}

luopo_ldnmp_delete_site() {
  local target_domain="$1"
  local web_root target_db dbrootpasswd
  luopo_ldnmp_validate_domain "$target_domain" || {
    echo "非法的站点域名/地址: $target_domain" >&2
    return 1
  }
  web_root="$(luopo_ldnmp_web_root)"

  rm -rf -- "${web_root}/html/${target_domain}" >/dev/null 2>&1 || true
  rm -f -- "${web_root}/conf.d/${target_domain}.conf" >/dev/null 2>&1 || true
  rm -f -- "${web_root}/certs/${target_domain}_key.pem" >/dev/null 2>&1 || true
  rm -f -- "${web_root}/certs/${target_domain}_cert.pem" >/dev/null 2>&1 || true

  if [[ -f "${web_root}/docker-compose.yml" ]] && command -v docker >/dev/null 2>&1 && docker inspect mysql >/dev/null 2>&1; then
    target_db="${target_domain//[^A-Za-z0-9]/_}"
    dbrootpasswd="$(luopo_ldnmp_db_cred "MYSQL_ROOT_PASSWORD")"
    if [[ -n "${dbrootpasswd:-}" ]]; then
      docker exec mysql mysql -u root -p"$dbrootpasswd" -e "DROP DATABASE IF EXISTS \`${target_db}\`;" >/dev/null 2>&1 || true
    fi
  fi

  if command -v docker >/dev/null 2>&1; then
    docker exec nginx nginx -s reload >/dev/null 2>&1 || true
  fi
}

repeat_add_yuming() {
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  if [[ -n "${yuming:-}" && (-e "${web_root}/conf.d/${yuming}.conf" || -d "${web_root}/html/${yuming}") ]]; then
    if ! ui_confirm_yn "检测到站点 ${yuming} 已存在，继续部署将清理旧站点配置与同名数据库，确认继续？"; then
      echo "已取消操作"
      return 1
    fi
    send_stats "域名重复使用"
    luopo_ldnmp_delete_site "$yuming" || return 1
  fi
}

add_yuming() {
  luopo_ldnmp_ip_address
  echo -e "先将域名解析到本机IP: ${gl_huang:-}${ipv4_address:-}  ${ipv6_address:-}${gl_bai:-}"
  read -r -p "请输入你的IP或者解析过的域名（输入0取消）: " yuming || return 1
  if [[ -z "${yuming:-}" || "$yuming" == "0" ]]; then
    echo "已取消"
    return 1
  fi
  if ! luopo_ldnmp_validate_domain "$yuming"; then
    echo "域名或 IP 格式不合法: $yuming" >&2
    return 1
  fi
}

luopo_ldnmp_check_ip_and_get_access_port() {
  local target_domain="$1"
  local ssl_choice=""

  access_port=""
  LUOPO_IP_SSL_MODE="http"
  if luopo_ldnmp_is_ip "$target_domain"; then
    read -r -p "请输入访问/监听端口，回车默认使用 80: " access_port || return 1
    access_port="${access_port:-80}"
    if ! luopo_ldnmp_valid_port "$access_port"; then
      echo "端口必须为 1-65535 之间的整数。" >&2
      return 1
    fi
    access_port="$((10#$access_port))"
    echo "请选择 IP 访问协议:"
    echo "1. HTTP 访问 [默认]"
    echo "2. 自签 IP-SAN 证书 HTTPS 访问"
    read -r -p "请选择 (1/2，回车默认1): " ssl_choice || return 1
    if [[ "$ssl_choice" == "2" ]]; then
      LUOPO_IP_SSL_MODE="https"
      if [[ "$access_port" == "80" ]]; then
        access_port="443"
      fi
    fi
  fi
}

luopo_ldnmp_update_nginx_listen_port() {
  local target_domain="$1"
  local target_port="$2"
  local web_root conf listen_opts=""
  web_root="$(luopo_ldnmp_web_root)"
  conf="${web_root}/conf.d/${target_domain}.conf"
  [[ -n "$target_port" ]] || return 0
  [[ -f "$conf" ]] || return 1

  if [[ "${LUOPO_IP_SSL_MODE:-http}" == "https" ]]; then
    listen_opts=" ssl"
  fi
  sed -i '/^[[:space:]]*listen[[:space:]]\+/d' "$conf" || return 1
  sed -i "/server {/a\\
    listen ${target_port}${listen_opts};\\
    listen [::]:${target_port}${listen_opts};
" "$conf" || return 1
}

add_db() {
  local dbrootpasswd
  dbname="${yuming//[^A-Za-z0-9]/_}"
  dbrootpasswd="$(luopo_ldnmp_db_cred "MYSQL_ROOT_PASSWORD")"
  dbuse="$(luopo_ldnmp_db_cred "MYSQL_USER")"
  dbusepasswd="$(luopo_ldnmp_db_cred "MYSQL_PASSWORD")"
  [[ -n "$dbrootpasswd" && -n "$dbuse" ]] || {
    echo "未读取到 MySQL 凭据配置。" >&2
    return 1
  }
  docker exec mysql mysql -u root -p"$dbrootpasswd" -e "CREATE DATABASE IF NOT EXISTS \`${dbname}\`; GRANT ALL PRIVILEGES ON \`${dbname}\`.* TO '${dbuse}'@'%';" >/dev/null 2>&1
}

restart_ldnmp() {
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  docker exec nginx chown -R nginx:nginx /var/www/html >/dev/null 2>&1 || true
  docker exec nginx mkdir -p /var/cache/nginx/proxy /var/cache/nginx/fastcgi >/dev/null 2>&1 || true
  docker exec nginx chown -R nginx:nginx /var/cache/nginx/proxy /var/cache/nginx/fastcgi >/dev/null 2>&1 || true
  docker exec php chown -R www-data:www-data /var/www/html >/dev/null 2>&1 || true
  docker exec php74 chown -R www-data:www-data /var/www/html >/dev/null 2>&1 || true
  (
    cd "$web_root" || exit 1
    docker compose restart || exit 1
  ) || return 1
}

luopo_ldnmp_generate_ip_cert() {
  local ip_addr="$1"
  local key_file="$2"
  local cert_file="$3"
  local san_ext="subjectAltName=IP:${ip_addr}"

  if command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
    openssl req -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
      -keyout "$key_file" -out "$cert_file" -days 5475 \
      -subj "/CN=${ip_addr}" -addext "$san_ext" \
      || openssl req -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
        -keyout "$key_file" -out "$cert_file" -days 5475 \
        -subj "/CN=${ip_addr}" || return 1
  else
    openssl genpkey -algorithm Ed25519 -out "$key_file" || return 1
    openssl req -x509 -key "$key_file" -out "$cert_file" -days 5475 \
      -subj "/CN=${ip_addr}" -addext "$san_ext" \
      || openssl req -x509 -key "$key_file" -out "$cert_file" -days 5475 \
        -subj "/CN=${ip_addr}" || return 1
  fi
}

install_ssltls() {
  local cert_dir="/etc/letsencrypt/live/${yuming}"
  local file_path="${cert_dir}/fullchain.pem"
  local web_root
  web_root="$(luopo_ldnmp_web_root)"

  docker stop nginx >/dev/null 2>&1 || true

  if [[ ! -f "$file_path" ]]; then
    mkdir -p "$cert_dir" || {
      docker start nginx >/dev/null 2>&1 || true
      return 1
    }
    if luopo_ldnmp_is_ip "$yuming"; then
      luopo_install_package openssl || {
        docker start nginx >/dev/null 2>&1 || true
        return 1
      }
      if ! luopo_ldnmp_generate_ip_cert "$yuming" "${cert_dir}/privkey.pem" "${cert_dir}/fullchain.pem"; then
        docker start nginx >/dev/null 2>&1 || true
        return 1
      fi
    else
      if ! install_docker \
        || ! docker run --rm -p 80:80 -v /etc/letsencrypt/:/etc/letsencrypt \
          certbot/certbot certonly --standalone -d "$yuming" \
          --email your@email.com --agree-tos --no-eff-email --force-renewal --key-type ecdsa; then
        docker start nginx >/dev/null 2>&1 || true
        return 1
      fi
    fi
  fi

  mkdir -p "${web_root}/certs" || {
    docker start nginx >/dev/null 2>&1 || true
    return 1
  }
  if ! cp "${cert_dir}/fullchain.pem" "${web_root}/certs/${yuming}_cert.pem" \
    || ! cp "${cert_dir}/privkey.pem" "${web_root}/certs/${yuming}_key.pem"; then
    docker start nginx >/dev/null 2>&1 || true
    return 1
  fi
  docker start nginx >/dev/null 2>&1 || true
}

certs_status() {
  sleep 1
  if [[ -f "/etc/letsencrypt/live/${yuming}/fullchain.pem" ]]; then
    send_stats "域名证书申请成功"
    return 0
  fi

  send_stats "域名证书申请失败"
  echo -e "${gl_hong:-}注意: ${gl_bai:-}证书申请失败，请检查域名解析、80/443端口和网络环境后重试。"
  return 1
}

ldnmp_install_status() {
  if ! docker inspect php >/dev/null 2>&1; then
    send_stats "请先安装LDNMP环境"
    if ! declare -F luopo_ldnmp_install_all >/dev/null; then
      # shellcheck disable=SC1091
      source "$LUOPO_LDNMP_DIR/sites/environment.sh" || return 1
    fi
    luopo_ldnmp_install_all || return 1
  fi
}

nginx_install_status() {
  if ! docker inspect nginx >/dev/null 2>&1; then
    send_stats "请先安装nginx环境"
    if ! declare -F luopo_ldnmp_install_nginx_only >/dev/null; then
      # shellcheck disable=SC1091
      source "$LUOPO_LDNMP_DIR/sites/environment.sh" || return 1
    fi
    luopo_ldnmp_install_nginx_only || return 1
  fi
}

nginx_http_on() {
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  # The escaped dollar sign is part of the Nginx directive being matched.
  # shellcheck disable=SC2016
  if luopo_ldnmp_is_ip "${yuming:-}" && [[ "${LUOPO_IP_SSL_MODE:-http}" != "https" ]]; then
    sed -i '/if (\$scheme = http) {/,/}/s/^/#/' "${web_root}/conf.d/${yuming}.conf" 2>/dev/null || true
  fi
}

ldnmp_web_on() {
  clear
  echo "您的 $webname 搭建好了！"
  echo "https://$yuming"
  echo "----------------------------------------"
  echo "$webname 安装信息如下: "
}

nginx_web_on() {
  local web_root scheme="https"
  web_root="$(luopo_ldnmp_web_root)"
  clear
  echo "您的 $webname 搭建好了！"

  # The escaped dollar sign is part of the Nginx directive being matched.
  # shellcheck disable=SC2016
  if luopo_ldnmp_is_ip "$yuming"; then
    if [[ "${LUOPO_IP_SSL_MODE:-http}" == "https" ]]; then
      scheme="https"
    else
      scheme="http"
    fi
    if [[ -n "${access_port:-}" && -f "${web_root}/conf.d/${yuming}.conf" ]]; then
      mv "${web_root}/conf.d/${yuming}.conf" "${web_root}/conf.d/${yuming}_${access_port}.conf"
    fi
    echo "${scheme}://${yuming}:${access_port:-80}"
  elif grep -q '^[[:space:]]*#.*if (\$scheme = http)' "${web_root}/conf.d/${yuming}.conf" 2>/dev/null; then
    echo "http://${yuming}"
  else
    echo "https://${yuming}"
  fi
}

luopo_ldnmp_write_domain_conf() {
  local template_url="$1"
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  mkdir -p "${web_root}/conf.d" || return 1
  curl -fsSL -o "${web_root}/conf.d/map.conf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/map.conf" || return 1
  curl -fsSL -o "${web_root}/conf.d/${yuming}.conf" "$template_url" || return 1
  sed -i "s/yuming.com/${yuming}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
}

luopo_ldnmp_prepare_php_site() {
  add_yuming || return 1
  repeat_add_yuming || return 1
  ldnmp_install_status || return 1
  install_ssltls || return 1
  certs_status || return 1
  add_db || return 1
}

luopo_ldnmp_prepare_static_site() {
  add_yuming || return 1
  repeat_add_yuming || return 1
  nginx_install_status || return 1
  install_ssltls || return 1
  certs_status || return 1
}

luopo_ldnmp_proxy_site() {
  local target_domain="${1:-}"
  local reverseproxy="${2:-}"
  local port="${3:-}"
  local web_root backend upstream_servers server reverseproxy_port

  web_root="$(luopo_ldnmp_web_root)"
  clear
  webname="反向代理-IP+端口"
  yuming="$target_domain"

  send_stats "安装$webname"
  echo "开始部署 $webname"
  if [[ -z "$yuming" ]]; then
    add_yuming || return 1
  else
    luopo_ldnmp_validate_domain "$yuming" || {
      echo "非法的域名或 IP: $yuming" >&2
      return 1
    }
  fi
  luopo_ldnmp_check_ip_and_get_access_port "$yuming" || return 1

  if [[ -z "$reverseproxy" ]]; then
    read -r -p "请输入你的反代IP (回车默认本机IP 127.0.0.1): " reverseproxy || return 1
    reverseproxy="${reverseproxy:-127.0.0.1}"
  fi
  if [[ -z "$port" ]]; then
    read -r -p "请输入你的反代端口: " port || return 1
  fi
  if ! luopo_ldnmp_valid_port "$port"; then
    echo "反代端口必须为 1-65535 之间的整数。" >&2
    return 1
  fi
  port="$((10#$port))"

  nginx_install_status || return 1
  install_ssltls || return 1
  certs_status || return 1

  luopo_ldnmp_write_domain_conf "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/reverse-proxy-backend.conf" || return 1
  backend="$(dd if=/dev/urandom bs=256 count=1 2>/dev/null | LC_ALL=C tr -dc 'A-Za-z' | cut -c1-8)"
  sed -i "s/backend_yuming_com/backend_${backend}/g" "${web_root}/conf.d/${yuming}.conf" || return 1

  reverseproxy_port="${reverseproxy}:${port}"
  upstream_servers=""
  for server in $reverseproxy_port; do
    upstream_servers="${upstream_servers}    server ${server};\\n"
  done
  sed -i "s/# 动态添加/${upstream_servers}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  sed -i '/remote_addr/d' "${web_root}/conf.d/${yuming}.conf" || return 1

  luopo_ldnmp_update_nginx_listen_port "$yuming" "${access_port:-}" || return 1
  nginx_http_on
  if ! docker exec nginx nginx -t >/dev/null 2>&1; then
    echo "Nginx 配置校验失败，请检查生成的反向代理配置。" >&2
    return 1
  fi
  docker exec nginx nginx -s reload >/dev/null 2>&1 || true

  LUOPO_LAST_PROXY_HOST="$reverseproxy"
  LUOPO_LAST_PROXY_PORT="$port"
  nginx_web_on
}

find_container_by_host_port() {
  local target_port="$1"
  docker_name="$(docker ps --format '{{.ID}} {{.Names}}' 2>/dev/null | while read -r id name; do
    if docker port "$id" 2>/dev/null | grep -q ":${target_port}"; then
      echo "$name"
      break
    fi
  done)"
}

check_docker_image_update() {
  local container_name="$1"
  local country container_info container_created full_image_name container_created_ts
  local api_url remote_date remote_ts image_repo image_tag repo_path
  update_status=""

  country="$(curl -s --max-time 2 ipinfo.io/country || true)"
  [[ "$country" == "CN" ]] && return 0

  container_info="$(docker inspect --format='{{.Created}},{{.Config.Image}}' "$container_name" 2>/dev/null || true)"
  [[ -n "$container_info" ]] || return 0

  container_created="$(echo "$container_info" | cut -d',' -f1)"
  full_image_name="$(echo "$container_info" | cut -d',' -f2)"
  container_created_ts="$(date -d "$container_created" +%s 2>/dev/null || true)"

  if [[ "$full_image_name" == ghcr.io* ]]; then
    repo_path="$(echo "$full_image_name" | sed 's|ghcr.io/||' | cut -d':' -f1)"
    api_url="https://api.github.com/repos/$repo_path/releases/latest"
    remote_date="$(curl -s "$api_url" | jq -r '.published_at' 2>/dev/null || true)"
  else
    image_repo="${full_image_name%%:*}"
    image_tag="${full_image_name##*:}"
    [[ "$image_repo" == "$image_tag" ]] && image_tag="latest"
    [[ "$image_repo" != */* ]] && image_repo="library/$image_repo"
    api_url="https://hub.docker.com/v2/repositories/$image_repo/tags/$image_tag"
    remote_date="$(curl -s "$api_url" | jq -r '.last_updated' 2>/dev/null || true)"
  fi

  if [[ -n "$remote_date" && "$remote_date" != "null" ]]; then
    remote_ts="$(date -d "$remote_date" +%s 2>/dev/null || true)"
    if [[ -n "$container_created_ts" && -n "$remote_ts" && "$container_created_ts" -lt "$remote_ts" ]]; then
      update_status="${gl_huang:-}发现新版本!${gl_bai:-}"
    fi
  fi
}
