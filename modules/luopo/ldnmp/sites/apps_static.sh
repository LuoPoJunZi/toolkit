#!/usr/bin/env bash
set -euo pipefail

# Standalone app and static-site installation actions built on sites/recipes.sh.

luopo_ldnmp_install_bitwarden() {
  luopo_ldnmp_deploy_proxied_container \
    "Bitwarden" "bitwarden" "vaultwarden/server" "3280" "80" "bitwarden/data" "/data"
}

luopo_ldnmp_install_halo() {
  luopo_ldnmp_deploy_proxied_container \
    "Halo" "halo" "halohub/halo:2" "8010" "8090" ".halo2" "/root/.halo2"
}

luopo_ldnmp_install_ai_prompt_generator() {
  local web_root site_dir
  web_root="$(luopo_ldnmp_web_root)"
  clear
  webname="AI绘画提示词生成器"
  send_stats "安装$webname"
  echo "开始部署 $webname"
  luopo_ldnmp_prepare_static_site || return 1
  curl -fsSL -o "${web_root}/conf.d/${yuming}.conf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/html.conf" || return 1
  sed -i "s/yuming.com/${yuming}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  nginx_http_on
  site_dir="${web_root}/html/${yuming}"
  luopo_ldnmp_fetch_and_extract "$site_dir" \
    "${gh_proxy:-}github.com/kejilion/Website_source_code/raw/refs/heads/main/ai_prompt_generator.zip" "zip" || return 1
  docker exec nginx chown -R nginx:nginx /var/www/html || true
  docker exec nginx nginx -s reload || true
  nginx_web_on
  break_end
}

luopo_ldnmp_custom_static_site() {
  local web_root site_dir url_download latest_zip index_lujing
  web_root="$(luopo_ldnmp_web_root)"
  clear
  webname="静态站点"
  send_stats "安装$webname"
  echo "开始部署 $webname"
  luopo_ldnmp_prepare_static_site || return 1
  curl -fsSL -o "${web_root}/conf.d/${yuming}.conf" "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/html.conf" || return 1
  sed -i "s/yuming.com/${yuming}/g" "${web_root}/conf.d/${yuming}.conf" || return 1
  nginx_http_on

  site_dir="${web_root}/html/${yuming}"
  mkdir -p "$site_dir" || return 1
  clear
  echo -e "[${gl_huang:-}1/2${gl_bai:-}] 上传静态源码"
  echo "请将 zip 源码包放到 ${site_dir} 目录，或输入下载链接:"
  read -r -p "下载链接 (回车跳过): " url_download || return 0
  if [[ -n "$url_download" ]]; then
    luopo_ldnmp_fetch_and_extract "$site_dir" "$url_download" "zip" || return 1
  else
    latest_zip="$(luopo_ldnmp_latest_file "$site_dir" '*.zip')"
    if [[ -n "$latest_zip" ]]; then
      (
        cd "$site_dir" || exit 1
        unzip -o "$latest_zip" || exit 1
        rm -f -- "$latest_zip"
      ) || return 1
    else
      echo "未检测到 zip 源码包，将继续配置站点目录。"
    fi
  fi

  clear
  echo -e "[${gl_huang:-}2/2${gl_bai:-}] index.html 所在路径"
  find "$site_dir" -name "index.html" -exec dirname {} \; 2>/dev/null || true
  read -r -p "请输入 index.html 的路径 (例如 ${site_dir}/index/): " index_lujing || return 0
  if [[ -n "$index_lujing" ]]; then
    sed -i "s#root /var/www/html/${yuming}/#root ${index_lujing}#g" "${web_root}/conf.d/${yuming}.conf" || return 1
    sed -i "s#${web_root}/#/var/www/#g" "${web_root}/conf.d/${yuming}.conf" || return 1
  fi

  docker exec nginx chown -R nginx:nginx /var/www/html || true
  docker exec nginx nginx -s reload || true
  nginx_web_on
  break_end
}
