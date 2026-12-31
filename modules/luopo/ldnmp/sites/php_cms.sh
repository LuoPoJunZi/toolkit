#!/usr/bin/env bash
set -euo pipefail

# PHP/CMS website installation actions built on sites/recipes.sh.

_luopo_ldnmp_wp_post_hook() {
  local site_dir="$1"
  local cfg="${site_dir}/wordpress/wp-config-sample.php"
  echo "define('FS_METHOD', 'direct'); define('WP_REDIS_HOST', 'redis'); define('WP_REDIS_PORT', '6379'); define('WP_REDIS_MAXTTL', 86400); define('WP_CACHE_KEY_SALT', '${yuming}_');" >>"$cfg"
  sed -i "s|database_name_here|${dbname}|g" "$cfg"
  sed -i "s|username_here|${dbuse}|g" "$cfg"
  sed -i "s|password_here|${dbusepasswd}|g" "$cfg"
  sed -i "s|localhost|mysql|g" "$cfg"
  patch_wp_url "https://${yuming}" "https://${yuming}"
  cp "$cfg" "${site_dir}/wordpress/wp-config.php"
}

luopo_ldnmp_install_wordpress() {
  local preset="${1:-}"
  local site_dir
  webname="WordPress"
  clear
  send_stats "安装$webname"
  echo "开始部署 $webname"
  if [[ -n "$preset" ]]; then
    yuming="$preset"
    luopo_ldnmp_validate_domain "$yuming" || return 1
    repeat_add_yuming || return 1
    ldnmp_install_status || return 1
    install_ssltls || return 1
    certs_status || return 1
    add_db || return 1
  else
    luopo_ldnmp_prepare_php_site || return 1
  fi
  luopo_ldnmp_write_domain_conf "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/wordpress.com.conf" || return 1
  nginx_http_on
  site_dir="$(luopo_ldnmp_web_root)/html/${yuming}"
  luopo_ldnmp_fetch_and_extract "$site_dir" \
    "${gh_proxy:-}github.com/kejilion/Website_source_code/raw/refs/heads/main/wp-latest.zip" "zip" || return 1
  _luopo_ldnmp_wp_post_hook "$site_dir" || return 1
  restart_ldnmp || return 1
  nginx_web_on
  break_end
}

_luopo_ldnmp_discuz_creds() {
  ldnmp_web_on
  luopo_ldnmp_print_db_creds "discuz_"
}

luopo_ldnmp_install_discuz() {
  luopo_ldnmp_deploy_php_recipe \
    "Discuz论坛" \
    "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/discuz.com.conf" \
    "${gh_proxy:-}github.com/kejilion/Website_source_code/raw/main/Discuz_X3.5_SC_UTF8_20250901.zip" \
    "zip" "" "_luopo_ldnmp_discuz_creds"
}

_luopo_ldnmp_kodbox_post_hook() {
  local site_dir="$1"
  local extracted_dir
  extracted_dir="$(find "$site_dir" -maxdepth 1 -type d -name 'kodbox*' ! -name kodbox | head -1)"
  if [[ -n "$extracted_dir" ]]; then
    rm -rf -- "${site_dir}/kodbox"
    mv -- "$extracted_dir" "${site_dir}/kodbox" || return 1
  fi
}

_luopo_ldnmp_kodbox_creds() {
  ldnmp_web_on
  luopo_ldnmp_print_db_creds "" "redis主机: redis"
}

luopo_ldnmp_install_kodbox() {
  luopo_ldnmp_deploy_php_recipe \
    "可道云桌面" \
    "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/kdy.com.conf" \
    "${gh_proxy:-}github.com/kalcaddle/kodbox/archive/refs/tags/1.50.02.zip" \
    "zip" "_luopo_ldnmp_kodbox_post_hook" "_luopo_ldnmp_kodbox_creds"
}

_luopo_ldnmp_maccms_post_hook() {
  local site_dir="$1"
  local maccms_dir
  maccms_dir="$(find "$site_dir" -maxdepth 1 -type d -name 'maccms10-*' | head -1)"
  if [[ -n "$maccms_dir" ]]; then
    cp -a "${maccms_dir}/." "${site_dir}/" || return 1
    rm -rf -- "$maccms_dir"
  fi
  luopo_ldnmp_fetch_and_extract "${site_dir}/template" \
    "${gh_proxy:-}github.com/kejilion/Website_source_code/raw/main/DYXS2.zip" "zip" || return 1
  cp "${site_dir}/template/DYXS2/asset/admin/Dyxs2.php" "${site_dir}/application/admin/controller" || return 1
  cp "${site_dir}/template/DYXS2/asset/admin/dycms.html" "${site_dir}/application/admin/view/system" || return 1
  if [[ -f "${site_dir}/admin.php" ]]; then
    mv -f "${site_dir}/admin.php" "${site_dir}/vip.php" || return 1
  fi
  curl -fsSL -o "${site_dir}/application/extra/maccms.php" \
    "${gh_proxy:-}raw.githubusercontent.com/kejilion/Website_source_code/main/maccms.php" || return 1
}

_luopo_ldnmp_maccms_creds() {
  ldnmp_web_on
  luopo_ldnmp_print_db_creds "mac_" "安装成功后登录后台地址: https://${yuming}/vip.php"
}

luopo_ldnmp_install_maccms() {
  luopo_ldnmp_deploy_php_recipe \
    "苹果CMS" \
    "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/maccms.com.conf" \
    "${gh_proxy:-}github.com/magicblack/maccms_down/raw/master/maccms10.zip" \
    "zip" "_luopo_ldnmp_maccms_post_hook" "_luopo_ldnmp_maccms_creds"
}

_luopo_ldnmp_dujiaoka_creds() {
  ldnmp_web_on
  luopo_ldnmp_print_db_creds
  echo "redis地址: redis (默认无密码，端口 6379)"
  echo "后台登录路径: /admin (admin / admin)"
  echo "如出现 error0，请设置 ADMIN_HTTPS=true: $(luopo_ldnmp_web_root)/html/${yuming}/dujiaoka/.env"
}

luopo_ldnmp_install_dujiaoka() {
  luopo_ldnmp_deploy_php_recipe \
    "独角数卡" \
    "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/dujiaoka.com.conf" \
    "${gh_proxy:-}github.com/assimon/dujiaoka/releases/download/2.0.6/2.0.6-antibody.tar.gz" \
    "tgz" "" "_luopo_ldnmp_dujiaoka_creds"
}

luopo_ldnmp_install_flarum() {
  clear
  webname="Flarum论坛"
  send_stats "安装$webname"
  echo "开始部署 $webname"
  luopo_ldnmp_prepare_php_site || return 1
  luopo_ldnmp_write_domain_conf "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/flarum.com.conf" || return 1
  nginx_http_on

  docker exec php rm -f /usr/local/etc/php/conf.d/optimized_php.ini || true
  mkdir -p "$(luopo_ldnmp_web_root)/html/${yuming}" || return 1
  docker exec php sh -c "php -r \"copy('https://getcomposer.org/installer', 'composer-setup.php');\" && php composer-setup.php && php -r \"unlink('composer-setup.php');\" && mv composer.phar /usr/local/bin/composer" || return 1
  docker exec php composer create-project flarum/flarum "/var/www/html/${yuming}" || return 1
  docker exec php sh -c "cd '/var/www/html/${yuming}' && composer require flarum-lang/chinese-simplified 'flarum/extension-manager:*' fof/polls fof/sitemap fof/oauth 'fof/best-answer:*' fof/upload fof/gamification 'fof/byobu:*' v17development/flarum-seo clarkwinkelmann/flarum-ext-emojionearea" || return 1

  restart_ldnmp || return 1
  ldnmp_web_on
  luopo_ldnmp_print_db_creds "flarum_"
  break_end
}

_luopo_ldnmp_typecho_creds() {
  clear
  ldnmp_web_on
  luopo_ldnmp_print_db_creds "typecho_"
}

luopo_ldnmp_install_typecho() {
  luopo_ldnmp_deploy_php_recipe \
    "Typecho" \
    "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/typecho.com.conf" \
    "${gh_proxy:-}github.com/typecho/typecho/releases/latest/download/typecho.zip" \
    "zip" "" "_luopo_ldnmp_typecho_creds"
}

luopo_ldnmp_install_linkstack() {
  local web_root site_dir
  web_root="$(luopo_ldnmp_web_root)"
  webname="LinkStack"
  clear
  send_stats "安装$webname"
  echo "开始部署 $webname"
  luopo_ldnmp_prepare_php_site || return 1
  luopo_ldnmp_write_domain_conf "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/refs/heads/main/index_php.conf" || return 1
  sed -i "s|/var/www/html/${yuming}/|/var/www/html/${yuming}/linkstack|g" "${web_root}/conf.d/${yuming}.conf" || return 1
  nginx_http_on
  site_dir="${web_root}/html/${yuming}"
  luopo_ldnmp_fetch_and_extract "$site_dir" \
    "${gh_proxy:-}github.com/linkstackorg/linkstack/releases/latest/download/linkstack.zip" "zip" || return 1
  restart_ldnmp || return 1
  clear
  ldnmp_web_on
  luopo_ldnmp_print_db_creds
  break_end
}

luopo_ldnmp_custom_dynamic_site() {
  local web_root site_dir url_download latest_zip index_lujing pho_v php_version="php"
  local php_extensions use_db url_download_db latest_gz latest_sql dbrootpasswd prefix
  local -a php_extension_args=()

  web_root="$(luopo_ldnmp_web_root)"
  clear
  webname="PHP动态站点"
  send_stats "安装$webname"
  echo "开始部署 $webname"
  luopo_ldnmp_prepare_php_site || return 1
  luopo_ldnmp_write_domain_conf "${gh_proxy:-}raw.githubusercontent.com/kejilion/nginx/main/index_php.conf" || return 1
  nginx_http_on
  site_dir="${web_root}/html/${yuming}"
  mkdir -p "$site_dir" || return 1

  clear
  echo -e "[${gl_huang:-}1/6${gl_bai:-}] 上传 PHP 源码"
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
  echo -e "[${gl_huang:-}2/6${gl_bai:-}] index.php 所在路径"
  find "$site_dir" -name "index.php" -exec dirname {} \; 2>/dev/null || true
  read -r -p "请输入 index.php 的路径 (例如 ${site_dir}/wordpress/): " index_lujing || return 0
  if [[ -n "$index_lujing" ]]; then
    sed -i "s#root /var/www/html/${yuming}/#root ${index_lujing}#g" "${web_root}/conf.d/${yuming}.conf" || return 1
    sed -i "s#${web_root}/#/var/www/#g" "${web_root}/conf.d/${yuming}.conf" || return 1
  fi

  clear
  echo -e "[${gl_huang:-}3/6${gl_bai:-}] 请选择 PHP 版本"
  read -r -p "1. php最新版 | 2. php7.4 : " pho_v || return 0
  if [[ "$pho_v" == "2" ]]; then
    sed -i "s#php:9000#php74:9000#g" "${web_root}/conf.d/${yuming}.conf" || return 1
    php_version="php74"
  fi

  clear
  echo -e "[${gl_huang:-}4/6${gl_bai:-}] 安装指定扩展"
  docker exec "$php_version" php -m || true
  read -r -p "输入需要安装的扩展名 (空格分隔，回车跳过): " php_extensions || return 0
  if [[ -n "$php_extensions" ]]; then
    read -r -a php_extension_args <<<"$php_extensions"
    docker exec "$php_version" install-php-extensions "${php_extension_args[@]}" || return 1
  fi

  clear
  echo -e "[${gl_huang:-}5/6${gl_bai:-}] 编辑站点配置"
  luopo_install_package nano || return 1
  nano "${web_root}/conf.d/${yuming}.conf"

  clear
  echo -e "[${gl_huang:-}6/6${gl_bai:-}] 数据库管理"
  read -r -p "1. 新建数据库  2. 导入现有 .gz 数据库备份: " use_db || return 0
  if [[ "$use_db" == "2" ]]; then
    read -r -p "请输入 .gz 备份下载链接 (回车扫描 /home): " url_download_db || return 0
    if [[ -n "$url_download_db" ]]; then
      curl -fsSL -o "/home/${dbname}_import.sql.gz" "$url_download_db" || return 1
      latest_gz="/home/${dbname}_import.sql.gz"
    else
      latest_gz="$(luopo_ldnmp_latest_file /home '*.gz')"
    fi
    if [[ -n "$latest_gz" && -f "$latest_gz" ]]; then
      gunzip -f "$latest_gz" || return 1
      latest_sql="${latest_gz%.gz}"
      if [[ -f "$latest_sql" ]]; then
        dbrootpasswd="$(luopo_ldnmp_db_cred "MYSQL_ROOT_PASSWORD")"
        docker exec -i mysql mysql -u root -p"$dbrootpasswd" "$dbname" <"$latest_sql" || return 1
        rm -f -- "$latest_sql"
        echo "数据库导入完成"
      fi
    else
      echo "未找到 .gz 数据库备份。"
    fi
  fi

  docker exec php rm -f /usr/local/etc/php/conf.d/optimized_php.ini || true
  restart_ldnmp || return 1
  ldnmp_web_on
  prefix="web$((RANDOM % 90 + 10))_"
  luopo_ldnmp_print_db_creds "$prefix"
  break_end
}
