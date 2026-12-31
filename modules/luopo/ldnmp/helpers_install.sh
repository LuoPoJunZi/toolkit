#!/usr/bin/env bash
set -euo pipefail

ldnmp_install_status_one() {
  if docker inspect php >/dev/null 2>&1; then
    clear
    send_stats "无法再次安装LDNMP环境"
    echo -e "${gl_huang:-}提示: ${gl_bai:-}建站环境已安装。无需再次安装！"
    break_end
    return 1
  fi
}

luopo_ldnmp_stop_port_owner() {
  local port="$1"
  local pid
  local -a containers=() pids=()

  mapfile -t containers < <(docker ps --filter "publish=$port" --format "{{.ID}}" 2>/dev/null || true)
  if ((${#containers[@]} > 0)); then
    docker stop "${containers[@]}" >/dev/null 2>&1 || true
    return 0
  fi

  if command -v ss >/dev/null 2>&1; then
    mapfile -t pids < <(ss -H -lntp "sport = :$port" 2>/dev/null | awk '{
      while (match($0, /pid=[0-9]+/)) {
        print substr($0, RSTART + 4, RLENGTH - 4)
        $0 = substr($0, RSTART + RLENGTH)
      }
    }' | sort -u)
    for pid in "${pids[@]}"; do
      [[ "$pid" =~ ^[0-9]+$ ]] || continue
      kill -TERM "$pid" >/dev/null 2>&1 || true
    done
    if ((${#pids[@]} > 0)); then
      sleep 1
      for pid in "${pids[@]}"; do
        if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" >/dev/null 2>&1; then
          kill -KILL "$pid" >/dev/null 2>&1 || true
        fi
      done
    fi
  fi
}

check_port() {
  luopo_ldnmp_stop_port_owner 80
  luopo_ldnmp_stop_port_owner 443
}

install_dependency() {
  check_port
  check_swap
  prefer_ipv4 --quiet
  luopo_install_package wget unzip tar jq grep openssl curl || return 1
}

default_server_ssl() {
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  luopo_install_package openssl || return 1
  mkdir -p "${web_root}/certs" || return 1

  if command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
    openssl req -x509 -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 \
      -keyout "${web_root}/certs/default_server.key" \
      -out "${web_root}/certs/default_server.crt" \
      -days 5475 \
      -subj "/CN=default-server" || return 1
  else
    openssl genpkey -algorithm Ed25519 -out "${web_root}/certs/default_server.key" || return 1
    openssl req -x509 \
      -key "${web_root}/certs/default_server.key" \
      -out "${web_root}/certs/default_server.crt" \
      -days 5475 \
      -subj "/CN=default-server" || return 1
  fi

  openssl rand -out "${web_root}/certs/ticket12.key" 48 || return 1
  openssl rand -out "${web_root}/certs/ticket13.key" 80 || return 1
}

install_ldnmp_conf() {
  local web_root dbrootpasswd dbuse dbusepasswd
  web_root="$(luopo_ldnmp_web_root)"
  mkdir -p "${web_root}/html" "${web_root}/mysql" "${web_root}/certs" \
    "${web_root}/conf.d" "${web_root}/stream.d" "${web_root}/redis" \
    "${web_root}/log/nginx" "${web_root}/letsencrypt" || return 1
  touch "${web_root}/docker-compose.yml" || return 1

  curl -fsSL -o "${web_root}/nginx.conf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/nginx10.conf" || return 1
  curl -fsSL -o "${web_root}/conf.d/default.conf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/default10.conf" || return 1
  default_server_ssl || return 1

  curl -fsSL -o "${web_root}/docker-compose.yml" "${gh_proxy:-}raw.githubusercontent.com/kejilion/docker/main/LNMP-docker-compose-10.yml" || return 1
  dbrootpasswd="$(openssl rand -base64 16)" || return 1
  dbuse="$(openssl rand -hex 4)" || return 1
  dbusepasswd="$(openssl rand -base64 8)" || return 1

  sed -i "s#webroot#${dbrootpasswd}#g" "${web_root}/docker-compose.yml" || return 1
  sed -i "s#kejilionYYDS#${dbusepasswd}#g" "${web_root}/docker-compose.yml" || return 1
  sed -i "s#kejilion#${dbuse}#g" "${web_root}/docker-compose.yml" || return 1
}

update_docker_compose_with_db_creds() {
  local web_root dbrootpasswd dbuse dbusepasswd
  web_root="$(luopo_ldnmp_web_root)"
  if [[ ! -f "${web_root}/docker-compose.yml" ]]; then
    install_ldnmp_conf || return 1
  fi
  cp "${web_root}/docker-compose.yml" "${web_root}/docker-compose1.yml" || return 1

  if ! grep -q "letsencrypt" "${web_root}/docker-compose.yml"; then
    curl -fsSL -o "${web_root}/docker-compose.yml" "${gh_proxy:-}raw.githubusercontent.com/kejilion/docker/main/LNMP-docker-compose-10.yml" || return 1
    dbrootpasswd="$(awk -F: '/MYSQL_ROOT_PASSWORD:/ {sub(/^[^:]*:/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print; exit}' "${web_root}/docker-compose1.yml")"
    dbuse="$(awk -F: '/MYSQL_USER:/ {sub(/^[^:]*:/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print; exit}' "${web_root}/docker-compose1.yml")"
    dbusepasswd="$(awk -F: '/MYSQL_PASSWORD:/ {sub(/^[^:]*:/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print; exit}' "${web_root}/docker-compose1.yml")"
    sed -i "s#webroot#${dbrootpasswd}#g" "${web_root}/docker-compose.yml" || return 1
    sed -i "s#kejilionYYDS#${dbusepasswd}#g" "${web_root}/docker-compose.yml" || return 1
    sed -i "s#kejilion#${dbuse}#g" "${web_root}/docker-compose.yml" || return 1
  fi
}

fix_phpfpm_conf() {
  local container_name="$1"
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  docker exec "$container_name" sh -c "mkdir -p /run/$container_name && chmod 777 /run/$container_name" >/dev/null 2>&1 || return 0
  docker exec "$container_name" sh -c "grep -q '^\\[global\\]' /usr/local/etc/php-fpm.d/www.conf || sed -i '1i [global]\\ndaemonize = no' /usr/local/etc/php-fpm.d/www.conf"
  docker exec "$container_name" sh -c "sed -i '/^listen =/d' /usr/local/etc/php-fpm.d/www.conf"
  docker exec "$container_name" sh -c "printf '\\nlisten = /run/$container_name/php-fpm.sock\\nlisten.owner = www-data\\nlisten.group = www-data\\nlisten.mode = 0777\\n' >> /usr/local/etc/php-fpm.d/www.conf"
  docker exec "$container_name" sh -c "rm -f /usr/local/etc/php-fpm.d/zz-docker.conf"
  find "${web_root}/conf.d/" -type f -name "*.conf" -exec sed -i "s#fastcgi_pass ${container_name}:9000;#fastcgi_pass unix:/run/${container_name}/php-fpm.sock;#g" {} \; 2>/dev/null || true
}

install_ldnmp() {
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  update_docker_compose_with_db_creds || return 1
  (
    cd "$web_root" || exit 1
    docker compose up -d || exit 1
  ) || return 1
  sleep 1
  if check_crontab_installed; then
    luopo_crontab_upsert 'logrotate' '0 2 * * * docker exec nginx apk add logrotate && docker exec nginx logrotate -f /etc/logrotate.conf' || true
  fi

  fix_phpfpm_conf php
  fix_phpfpm_conf php74

  if curl -fsSL -o "${web_root}/custom_mysql_config.cnf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/main/custom_mysql_config-1.cnf" >/dev/null 2>&1; then
    docker cp "${web_root}/custom_mysql_config.cnf" mysql:/etc/mysql/conf.d/ >/dev/null 2>&1 || true
    rm -f -- "${web_root}/custom_mysql_config.cnf"
  fi

  restart_ldnmp || return 1
  sleep 2
  clear
  echo "LDNMP环境安装完毕"
  echo "----------------------------------------"
  ldnmp_v
}

install_certbot() {
  local cron_job="0 0 * * * ~/auto_cert_renewal.sh"
  curl -fsSL -o "$HOME/auto_cert_renewal.sh" "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/main/auto_cert_renewal.sh" || return 1
  chmod +x "$HOME/auto_cert_renewal.sh" || return 1
  check_crontab_installed || return 0
  luopo_crontab_upsert "$cron_job" "$cron_job" || true
  echo "续签任务已更新"
}

nginx_upgrade() {
  local ldnmp_pods="nginx"
  local web_root
  web_root="$(luopo_ldnmp_web_root)"
  (
    cd "$web_root" || exit 1
    docker compose pull "$ldnmp_pods" || exit 1
    docker compose up -d --force-recreate "$ldnmp_pods" || exit 1
  ) || return 1
  if check_crontab_installed; then
    luopo_crontab_upsert 'logrotate' '0 2 * * * docker exec nginx apk add logrotate && docker exec nginx logrotate -f /etc/logrotate.conf' || true
  fi
  docker exec nginx chown -R nginx:nginx /var/www/html >/dev/null 2>&1 || true
  docker exec nginx mkdir -p /var/cache/nginx/proxy /var/cache/nginx/fastcgi >/dev/null 2>&1 || true
  docker exec nginx chown -R nginx:nginx /var/cache/nginx/proxy /var/cache/nginx/fastcgi >/dev/null 2>&1 || true
  docker restart "$ldnmp_pods" >/dev/null 2>&1 || true
  send_stats "更新$ldnmp_pods"
  echo "更新${ldnmp_pods}完成"
}

patch_wp_url() {
  local home_url="$1"
  local site_url="$2"
  local target_dir
  target_dir="$(luopo_ldnmp_web_root)/html"

  find "$target_dir" -type f -name "wp-config-sample.php" 2>/dev/null | while read -r file; do
    sed -i "/define(['\"]WP_HOME['\"].*/d" "$file"
    sed -i "/define(['\"]WP_SITEURL['\"].*/d" "$file"
    awk -v insert="define('WP_HOME', '$home_url');\ndefine('WP_SITEURL', '$site_url');" '
      /Happy publishing/ { print insert }
      { print }
    ' "$file" >"$file.tmp" && mv -f "$file.tmp" "$file"
  done
}
