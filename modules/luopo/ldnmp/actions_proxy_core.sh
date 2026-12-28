#!/usr/bin/env bash
set -euo pipefail

luopo_ldnmp_reverse_proxy_ip_port() {
  local target_port target_host ssh_port
  luopo_ldnmp_proxy_site || return 1
  target_port="${LUOPO_LAST_PROXY_PORT:-}"
  target_host="${LUOPO_LAST_PROXY_HOST:-127.0.0.1}"

  if [[ -n "$target_port" && ("$target_host" == "127.0.0.1" || "$target_host" == "localhost" || "$target_host" == "::1") ]]; then
    ssh_port="$(luopo_detect_ssh_port 2>/dev/null || echo 22)"
    if [[ "$target_port" != "80" && "$target_port" != "443" && "$target_port" != "$ssh_port" ]]; then
      find_container_by_host_port "$target_port"
      if [[ -z "${docker_name:-}" ]]; then
        close_port "$target_port" || true
        echo "已阻止 IP+端口访问该服务 (${target_port})"
      else
        ip_address
        close_port "$target_port" || true
        block_container_port "$docker_name" "${ipv4_address:-}" || true
      fi
    fi
  fi
  break_end
}

luopo_ldnmp_redirect_site() {
  local web_root reverseproxy
  web_root="$(luopo_ldnmp_web_root)"
  clear
  webname="站点重定向"
  send_stats "安装$webname"
  echo "开始部署 $webname"
  add_yuming || return 1
  repeat_add_yuming || return 1
  read -r -p "请输入跳转目标域名 (输入0取消): " reverseproxy || return 1
  if [[ -z "$reverseproxy" || "$reverseproxy" == "0" ]]; then
    echo "已取消"
    return 0
  fi
  luopo_ldnmp_validate_domain "$reverseproxy" || {
    echo "非法的跳转目标域名: $reverseproxy" >&2
    return 1
  }
  nginx_install_status || return 1
  install_ssltls || return 1
  certs_status || return 1

  mkdir -p "${web_root}/conf.d" || return 1
  curl -fsSL -o "${web_root}/conf.d/${yuming}.conf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/rewrite.conf" || return 1
  sed -i "s/yuming.com/${yuming}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  sed -i "s/baidu.com/${reverseproxy}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  nginx_http_on
  if ! docker exec nginx nginx -t >/dev/null 2>&1; then
    echo "Nginx 配置校验失败。" >&2
    return 1
  fi
  docker exec nginx nginx -s reload || return 1
  nginx_web_on
  break_end
}

luopo_ldnmp_reverse_proxy_domain() {
  local web_root fandai_yuming
  web_root="$(luopo_ldnmp_web_root)"
  clear
  webname="反向代理-域名"
  send_stats "安装$webname"
  echo "开始部署 $webname"
  add_yuming || return 1
  repeat_add_yuming || return 1
  echo -e "域名格式: ${gl_huang:-}google.com${gl_bai:-}"
  read -r -p "请输入你的反代域名 (输入0取消): " fandai_yuming || return 1
  if [[ -z "$fandai_yuming" || "$fandai_yuming" == "0" ]]; then
    echo "已取消"
    return 0
  fi
  luopo_ldnmp_validate_domain "$fandai_yuming" || {
    echo "非法的反代域名: $fandai_yuming" >&2
    return 1
  }
  nginx_install_status || return 1
  install_ssltls || return 1
  certs_status || return 1

  mkdir -p "${web_root}/conf.d" || return 1
  curl -fsSL -o "${web_root}/conf.d/${yuming}.conf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/reverse-proxy-domain.conf" || return 1
  sed -i "s/yuming.com/${yuming}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  sed -i "s|fandaicom|${fandai_yuming}|g" "${web_root}/conf.d/${yuming}.conf" || return 1
  nginx_http_on
  if ! docker exec nginx nginx -t >/dev/null 2>&1; then
    echo "Nginx 配置校验失败。" >&2
    return 1
  fi
  docker exec nginx nginx -s reload || return 1
  nginx_web_on
  break_end
}

luopo_ldnmp_reverse_proxy_load_balance() {
  local web_root reverseproxy_port backend upstream_servers server
  local -a servers=()
  web_root="$(luopo_ldnmp_web_root)"
  clear
  webname="反向代理-负载均衡"
  send_stats "安装$webname"
  echo "开始部署 $webname"
  add_yuming || return 1
  repeat_add_yuming || return 1
  luopo_ldnmp_check_ip_and_get_access_port "$yuming" || return 1

  read -r -p "请输入多个后端 IP:端口，用空格隔开（例如 127.0.0.1:3000 127.0.0.1:3002）: " reverseproxy_port || return 1
  read -r -a servers <<<"$reverseproxy_port"
  if ((${#servers[@]} == 0)); then
    echo "后端地址不能为空" >&2
    return 1
  fi

  nginx_install_status || return 1
  install_ssltls || return 1
  certs_status || return 1

  luopo_ldnmp_write_domain_conf "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/reverse-proxy-backend.conf" || return 1
  backend="$(dd if=/dev/urandom bs=256 count=1 2>/dev/null | LC_ALL=C tr -dc 'A-Za-z' | cut -c1-8)"
  sed -i "s/backend_yuming_com/backend_${backend}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  upstream_servers=""
  for server in "${servers[@]}"; do
    upstream_servers="${upstream_servers}    server ${server};\\n"
  done
  sed -i "s/# 动态添加/${upstream_servers}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  luopo_ldnmp_update_nginx_listen_port "$yuming" "${access_port:-}" || return 1
  nginx_http_on
  if ! docker exec nginx nginx -t >/dev/null 2>&1; then
    echo "Nginx 配置校验失败。" >&2
    return 1
  fi
  docker exec nginx nginx -s reload >/dev/null 2>&1 || true
  nginx_web_on
  break_end
}
