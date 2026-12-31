#!/usr/bin/env bash
set -euo pipefail

luopo_ldnmp_list_all_sites() {
  local web_root cert_file conf_file filename domain expire_date formatted_date
  web_root="$(luopo_ldnmp_web_root)"

  for cert_file in "${web_root}"/certs/*_cert.pem; do
    [[ -f "$cert_file" ]] || continue
    domain="$(basename "$cert_file" | sed 's/_cert\.pem$//')"
    expire_date="$(openssl x509 -noout -enddate -in "$cert_file" 2>/dev/null | awk -F= '{print $2}' || true)"
    formatted_date="$(date -d "$expire_date" '+%Y-%m-%d' 2>/dev/null || echo N/A)"
    printf '%-28s %s\n' "$domain" "HTTPS 到期: $formatted_date"
  done

  for conf_file in "${web_root}"/conf.d/*.conf; do
    [[ -f "$conf_file" ]] || continue
    filename="$(basename "$conf_file")"
    case "$filename" in
      default.conf | map.conf | 00-*.conf) continue ;;
    esac
    domain="${filename%.conf}"
    if [[ ! -f "${web_root}/certs/${domain}_cert.pem" ]]; then
      printf '%-28s %s\n' "$domain" "HTTP / 端口站点"
    fi
  done
}

luopo_ldnmp_clone_site() {
  local web_root old_domain new_domain old_db new_db dbrootpasswd table column
  local -a tables=() columns=()
  web_root="$(luopo_ldnmp_web_root)"

  read -r -p "请输入旧站点域名 (输入0取消): " old_domain || return 0
  [[ "$old_domain" == "0" ]] && return 0
  read -r -p "请输入新站点域名 (输入0取消): " new_domain || return 0
  [[ "$new_domain" == "0" ]] && return 0

  luopo_ldnmp_validate_domain "$old_domain" || {
    echo "旧域名不合法。" >&2
    return 1
  }
  luopo_ldnmp_validate_domain "$new_domain" || {
    echo "新域名不合法。" >&2
    return 1
  }
  if [[ ! -f "${web_root}/conf.d/${old_domain}.conf" ]]; then
    echo "未找到源站点配置: ${old_domain}.conf" >&2
    return 1
  fi

  yuming="$new_domain"
  repeat_add_yuming || return 0
  install_certbot || true
  install_ssltls || return 1
  certs_status || return 1

  if [[ -d "${web_root}/html/${old_domain}" ]]; then
    cp -a "${web_root}/html/${old_domain}" "${web_root}/html/${new_domain}" || return 1
  fi

  old_db="${old_domain//[^A-Za-z0-9]/_}"
  new_db="${new_domain//[^A-Za-z0-9]/_}"
  dbrootpasswd="$(luopo_ldnmp_db_cred "MYSQL_ROOT_PASSWORD")"
  if [[ -n "$dbrootpasswd" ]] && command -v docker >/dev/null 2>&1 && docker inspect mysql >/dev/null 2>&1; then
    if docker exec mysql mysql -u root -p"$dbrootpasswd" -e "USE \`${old_db}\`;" >/dev/null 2>&1; then
      add_db || return 1
      docker exec mysql mysqldump -u root -p"$dbrootpasswd" "$old_db" \
        | docker exec -i mysql mysql -u root -p"$dbrootpasswd" "$new_db" || return 1
      mapfile -t tables < <(docker exec mysql mysql -u root -p"$dbrootpasswd" -D "$new_db" -N -e 'SHOW TABLES;' 2>/dev/null || true)
      for table in "${tables[@]}"; do
        [[ -n "$table" ]] || continue
        mapfile -t columns < <(docker exec mysql mysql -u root -p"$dbrootpasswd" -D "$new_db" -N -e "SHOW COLUMNS FROM \`${table}\`;" 2>/dev/null | awk '{print $1}' || true)
        for column in "${columns[@]}"; do
          [[ -n "$column" ]] || continue
          docker exec mysql mysql -u root -p"$dbrootpasswd" -D "$new_db" \
            -e "UPDATE \`${table}\` SET \`${column}\` = REPLACE(\`${column}\`, '${old_domain}', '${new_domain}') WHERE \`${column}\` LIKE '%${old_domain}%';" >/dev/null 2>&1 || true
        done
      done
    fi
  fi

  if [[ -d "${web_root}/html/${new_domain}" ]]; then
    find "${web_root}/html/${new_domain}" -type f \( -name '*.php' -o -name '*.env' -o -name '*.ini' -o -name '*.conf' \) \
      -exec sed -i -e "s|${old_db}|${new_db}|g" -e "s|${old_domain}|${new_domain}|g" {} + 2>/dev/null || true
  fi

  cp "${web_root}/conf.d/${old_domain}.conf" "${web_root}/conf.d/${new_domain}.conf" || return 1
  sed -i "s|${old_domain}|${new_domain}|g" "${web_root}/conf.d/${new_domain}.conf" || return 1
  restart_ldnmp || return 1
  echo "站点克隆完成: ${old_domain} -> ${new_domain}"
}

luopo_ldnmp_alias_site() {
  local web_root old_domain new_domain
  web_root="$(luopo_ldnmp_web_root)"

  read -r -p "请输入现有站点域名 (输入0取消): " old_domain || return 0
  [[ "$old_domain" == "0" ]] && return 0
  read -r -p "请输入要关联的新域名 (输入0取消): " new_domain || return 0
  [[ "$new_domain" == "0" ]] && return 0

  luopo_ldnmp_validate_domain "$old_domain" || return 1
  luopo_ldnmp_validate_domain "$new_domain" || return 1
  if [[ ! -f "${web_root}/conf.d/${old_domain}.conf" ]]; then
    echo "未找到源站点配置: ${old_domain}.conf" >&2
    return 1
  fi

  yuming="$new_domain"
  install_certbot || true
  install_ssltls || return 1
  certs_status || return 1

  cp "${web_root}/conf.d/${old_domain}.conf" "${web_root}/conf.d/${new_domain}.conf" || return 1
  sed -i \
    -e "s|server_name ${old_domain}|server_name ${new_domain}|g" \
    -e "s|/etc/nginx/certs/${old_domain}_cert.pem|/etc/nginx/certs/${new_domain}_cert.pem|g" \
    -e "s|/etc/nginx/certs/${old_domain}_key.pem|/etc/nginx/certs/${new_domain}_key.pem|g" \
    "${web_root}/conf.d/${new_domain}.conf" || return 1
  if ! docker exec nginx nginx -t >/dev/null 2>&1; then
    rm -f -- "${web_root}/conf.d/${new_domain}.conf"
    echo "Nginx 配置校验失败，已回滚。" >&2
    return 1
  fi
  docker exec nginx nginx -s reload || return 1
  echo "关联站点已创建: ${new_domain} -> ${old_domain}"
}

luopo_ldnmp_phpmyadmin_menu() {
  local web_root choice pma_port dbrootpasswd compose_pma
  web_root="$(luopo_ldnmp_web_root)"
  compose_pma="${web_root}/docker-compose.phpmyadmin.yml"
  dbrootpasswd="$(luopo_ldnmp_db_cred "MYSQL_ROOT_PASSWORD")"

  while true; do
    clear
    ui_frame_line
    echo "数据库与 phpMyAdmin 管理"
    ui_frame_line
    if [[ -n "$dbrootpasswd" ]] && command -v docker >/dev/null 2>&1 && docker inspect mysql >/dev/null 2>&1; then
      docker exec mysql mysql -u root -p"$dbrootpasswd" -e 'SHOW DATABASES;' 2>/dev/null || echo "无法读取数据库列表"
    else
      echo "未检测到 MySQL 容器"
    fi
    ui_sep_line "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "1." "${gl_bai:-}" "查看 MySQL root 凭据" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "2." "${gl_bai:-}" "启动/更新 phpMyAdmin" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "3." "${gl_bai:-}" "停止并卸载 phpMyAdmin" "${gl_bai:-}"
    ui_sep_line "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0
    case "$choice" in
      1)
        echo "MYSQL_ROOT_PASSWORD: ${dbrootpasswd:-未配置}"
        echo "MYSQL_USER: $(luopo_ldnmp_db_cred "MYSQL_USER")"
        echo "MYSQL_PASSWORD: $(luopo_ldnmp_db_cred "MYSQL_PASSWORD")"
        ;;
      2)
        read -r -p "请输入 phpMyAdmin 访问端口 (默认 8088，输入0取消): " pma_port || return 0
        [[ "$pma_port" == "0" ]] && continue
        pma_port="${pma_port:-8088}"
        if ! luopo_ldnmp_valid_port "$pma_port"; then
          echo "端口无效。"
        else
          cat >"$compose_pma" <<EOF
services:
  phpmyadmin:
    image: phpmyadmin:latest
    container_name: phpmyadmin
    restart: unless-stopped
    environment:
      PMA_HOST: mysql
      PMA_PORT: 3306
    ports:
      - "${pma_port}:80"
    networks:
      - web
networks:
  web:
    external: true
EOF
          if (
            cd "$web_root" || exit 1
            docker compose -f "$compose_pma" pull || exit 1
            docker compose -f "$compose_pma" up -d || exit 1
          ); then
            echo "phpMyAdmin 已启动，端口: ${pma_port}"
          else
            echo "phpMyAdmin 启动失败，请检查 Docker 网络配置。"
          fi
        fi
        ;;
      3)
        if [[ -f "$compose_pma" ]]; then
          (
            cd "$web_root" || exit 1
            docker compose -f "$compose_pma" down --rmi all || true
          )
          rm -f -- "$compose_pma"
          echo "phpMyAdmin 已卸载"
        else
          echo "未检测到 phpMyAdmin 部署文件。"
        fi
        ;;
      0) return 0 ;;
      *)
        luopo_ldnmp_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_ldnmp_site_status() {
  local web_root cert_count db_count dbrootpasswd sub_choice
  root_use || return 1
  web_root="$(luopo_ldnmp_web_root)"
  while true; do
    clear
    cert_count="$(luopo_ldnmp_certificate_count)"
    db_count="0"
    dbrootpasswd="$(luopo_ldnmp_db_cred "MYSQL_ROOT_PASSWORD")"
    if [[ -n "$dbrootpasswd" ]] && command -v docker >/dev/null 2>&1 && docker inspect mysql >/dev/null 2>&1; then
      db_count="$(docker exec mysql mysql -u root -p"$dbrootpasswd" -e 'SHOW DATABASES;' 2>/dev/null | grep -Evc 'Database|information_schema|mysql|performance_schema|sys' || true)"
    fi

    ui_frame_line
    echo "LDNMP站点数据管理"
    ui_frame_line
    ldnmp_v
    echo "证书站点: $cert_count    数据库: $db_count"
    ui_sep_line "${gl_huang:-}"
    luopo_ldnmp_list_all_sites
    ui_sep_line "${gl_huang:-}"
    echo "站点目录: ${web_root}/html"
    echo "配置/证书: ${web_root}/{conf.d,certs}"
    ui_sep_line "${gl_huang:-}"
    ui_category_header "站点与证书操作" "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "1." "${gl_bai:-}" "申请/更新域名证书" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "2." "${gl_bai:-}" "克隆站点域名" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "3." "${gl_bai:-}" "创建关联站点" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "4." "${gl_bai:-}" "清理站点缓存" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "5." "${gl_bai:-}" "查看访问日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "6." "${gl_bai:-}" "查看错误日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "7." "${gl_bai:-}" "编辑全局配置" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "8." "${gl_bai:-}" "编辑站点配置" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "9." "${gl_bai:-}" "管理站点数据库 (phpMyAdmin)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "10." "${gl_bai:-}" "站点访问分析报告 (GoAccess)" "${gl_bai:-}"
    ui_sep_line "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "20." "${gl_bai:-}" "删除指定站点数据" "${gl_bai:-}"
    ui_sep_line "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        if add_yuming && install_ssltls; then
          certs_status || true
        fi
        ;;
      2) luopo_ldnmp_clone_site ;;
      3) luopo_ldnmp_alias_site ;;
      4)
        docker exec nginx sh -c 'rm -rf /var/cache/nginx/*' >/dev/null 2>&1 || true
        echo "站点缓存已清理"
        ;;
      5)
        if [[ -f "${web_root}/log/nginx/access.log" ]]; then
          tail -n 200 "${web_root}/log/nginx/access.log"
        else
          docker logs --tail=200 nginx 2>/dev/null || echo "暂无访问日志"
        fi
        ;;
      6)
        if [[ -f "${web_root}/log/nginx/error.log" ]]; then
          tail -n 200 "${web_root}/log/nginx/error.log"
        else
          docker logs --tail=200 nginx 2>/dev/null || echo "暂无错误日志"
        fi
        ;;
      7)
        luopo_install_package nano
        nano "${web_root}/nginx.conf"
        if docker exec nginx nginx -t; then
          docker exec nginx nginx -s reload >/dev/null 2>&1 || true
        else
          echo "Nginx 全局配置校验失败，未执行重载。"
        fi
        ;;
      8) luopo_ldnmp_edit_site_conf ;;
      9)
        luopo_ldnmp_phpmyadmin_menu
        continue
        ;;
      10)
        if luopo_install_package goaccess && [[ -f "${web_root}/log/nginx/access.log" ]]; then
          goaccess --log-format=COMBINED "${web_root}/log/nginx/access.log"
        else
          echo "未找到访问日志或 GoAccess 安装失败。"
        fi
        ;;
      20) luopo_ldnmp_delete_site_prompt ;;
      0) return 0 ;;
      *)
        luopo_ldnmp_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_ldnmp_edit_site_conf() {
  local web_root config_path choice conf i
  local -a configs=()
  web_root="$(luopo_ldnmp_web_root)"
  for config_path in "${web_root}"/conf.d/*.conf; do
    [[ -f "$config_path" ]] || continue
    configs+=("$(basename "$config_path")")
  done
  if ((${#configs[@]} == 0)); then
    echo "暂无可编辑的站点配置。"
    return 0
  fi

  echo "可用站点配置:"
  for i in "${!configs[@]}"; do
    printf '%-4s %s\n' "$((i + 1))." "${configs[i]}"
  done
  read -r -p "请输入编号（输入0取消）: " choice || return 0
  [[ "$choice" == "0" ]] && return 0
  if [[ ! "$choice" =~ ^[0-9]+$ ]] || ((10#$choice < 1 || 10#$choice > ${#configs[@]})); then
    echo "无效的编号!"
    return 1
  fi
  conf="${web_root}/conf.d/${configs[$((10#$choice - 1))]}"
  luopo_install_package nano
  nano "$conf"
  if docker exec nginx nginx -t; then
    docker exec nginx nginx -s reload >/dev/null 2>&1 || true
  else
    echo "Nginx 配置校验失败，未执行重载。"
  fi
}

luopo_ldnmp_delete_site_prompt() {
  local web_root conf domain choice i
  local -a domains=()
  web_root="$(luopo_ldnmp_web_root)"
  for conf in "${web_root}"/conf.d/*.conf; do
    [[ -f "$conf" ]] || continue
    domain="$(basename "$conf" .conf)"
    case "$domain" in
      default | map | 00-*) continue ;;
    esac
    domains+=("$domain")
  done
  if ((${#domains[@]} > 0)); then
    echo "当前站点:"
    for i in "${!domains[@]}"; do
      printf '%-4s %s\n' "$((i + 1))." "${domains[i]}"
    done
    read -r -p "请输入要删除的编号或域名（输入0取消）: " choice || return 0
    [[ "$choice" == "0" ]] && return 0
    if [[ "$choice" =~ ^[0-9]+$ ]] && ((10#$choice >= 1 && 10#$choice <= ${#domains[@]})); then
      domain="${domains[$((10#$choice - 1))]}"
    else
      domain="$choice"
    fi
  else
    read -r -p "请输入要删除的站点域名（输入0取消）: " domain || return 0
    [[ -n "$domain" && "$domain" != "0" ]] || return 0
  fi

  luopo_ldnmp_validate_domain "$domain" || {
    echo "非法的站点域名: $domain" >&2
    return 1
  }
  if ! ui_confirm_yn "确认删除 ${domain} 的站点/证书/配置/数据库？"; then
    echo "已取消"
    return 0
  fi
  luopo_ldnmp_delete_site "$domain"
  echo "站点已删除: $domain"
}
