#!/usr/bin/env bash
set -euo pipefail

# Declarative LDNMP site and proxied-container recipes.

luopo_ldnmp_fetch_and_extract() {
  local dest_dir="$1"
  local url="$2"
  local archive_type="$3"
  local tmp_archive

  mkdir -p "$dest_dir" || return 1
  tmp_archive="$(mktemp "${TMPDIR:-/tmp}/luopo-site.XXXXXX")" || return 1
  if ! curl -fsSL -o "$tmp_archive" "$url" || [[ ! -s "$tmp_archive" ]]; then
    rm -f -- "$tmp_archive"
    echo "源码包下载失败: $url" >&2
    return 1
  fi

  case "$archive_type" in
    zip)
      if ! (
        cd "$dest_dir" || exit 1
        unzip -o "$tmp_archive" >/dev/null || exit 1
      ); then
        rm -f -- "$tmp_archive"
        return 1
      fi
      ;;
    tgz)
      if ! (
        cd "$dest_dir" || exit 1
        tar -zxf "$tmp_archive" || exit 1
      ); then
        rm -f -- "$tmp_archive"
        return 1
      fi
      ;;
    *)
      rm -f -- "$tmp_archive"
      echo "不支持的压缩格式: $archive_type" >&2
      return 1
      ;;
  esac

  rm -f -- "$tmp_archive"
}

luopo_ldnmp_print_db_creds() {
  local prefix="${1:-}"
  local extra_line="${2:-}"
  echo "数据库地址: mysql"
  echo "数据库端口: 3306"
  echo "数据库名: ${dbname:-}"
  echo "用户名: ${dbuse:-}"
  echo "密码: ${dbusepasswd:-}"
  if [[ -n "$prefix" ]]; then
    echo "表前缀: ${prefix}"
  fi
  if [[ -n "$extra_line" ]]; then
    echo "$extra_line"
  fi
}

luopo_ldnmp_deploy_php_recipe() {
  local target_webname="$1"
  local conf_template_url="$2"
  local source_url="$3"
  local archive_type="$4"
  local post_hook_fn="${5:-}"
  local creds_fn="${6:-}"
  local site_dir

  webname="$target_webname"
  clear
  send_stats "安装$webname"
  echo "开始部署 $webname"
  luopo_ldnmp_prepare_php_site || return 1
  luopo_ldnmp_write_domain_conf "$conf_template_url" || return 1
  nginx_http_on

  site_dir="$(luopo_ldnmp_web_root)/html/${yuming}"
  luopo_ldnmp_fetch_and_extract "$site_dir" "$source_url" "$archive_type" || return 1
  if [[ -n "$post_hook_fn" ]]; then
    "$post_hook_fn" "$site_dir" || return 1
  fi

  restart_ldnmp || return 1
  if [[ -n "$creds_fn" ]]; then
    "$creds_fn"
  else
    ldnmp_web_on
    luopo_ldnmp_print_db_creds "" ""
  fi
  break_end
}

luopo_ldnmp_deploy_proxied_container() {
  local target_webname="$1"
  local container_name="$2"
  local image_name="$3"
  local host_port="$4"
  local container_port="$5"
  local data_subpath="$6"
  local container_mount="$7"
  local data_dir

  webname="$target_webname"
  clear
  send_stats "安装$webname"
  echo "开始部署 $webname"
  add_yuming || return 1
  repeat_add_yuming || return 1
  install_docker || return 1
  docker pull "$image_name" || return 1

  data_dir="$(luopo_ldnmp_web_root)/html/${yuming}/${data_subpath}"
  mkdir -p "$data_dir" || return 1
  docker rm -f "$container_name" >/dev/null 2>&1 || true
  docker run -d \
    --name "$container_name" \
    --restart=always \
    -p "${host_port}:${container_port}" \
    -v "${data_dir}:${container_mount}" \
    "$image_name" || return 1

  luopo_ldnmp_proxy_site "$yuming" 127.0.0.1 "$host_port" || return 1
  break_end
}
