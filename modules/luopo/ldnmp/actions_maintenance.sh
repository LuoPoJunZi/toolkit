#!/usr/bin/env bash
set -euo pipefail

luopo_ldnmp_backup_all() {
  local web_root backup_dir backup_filename tmp_file remote_ip target_port
  web_root="$(luopo_ldnmp_web_root)"
  backup_dir="$(dirname "$web_root")"
  clear
  send_stats "LDNMP环境备份"

  if [[ ! -d "$web_root" ]]; then
    echo "未检测到 $web_root，暂无站点数据可备份。"
    break_end
    return 0
  fi

  backup_filename="web_$(date +"%Y%m%d%H%M%S").tar.gz"
  tmp_file="$(mktemp "${backup_dir}/.luopo-web-backup.XXXXXX")" || return 1
  echo -e "${gl_kjlan:-}正在备份 $backup_filename ...${gl_bai:-}"
  if ! tar -czf "$tmp_file" -C "$backup_dir" "$(basename "$web_root")" \
    || ! mv -f -- "$tmp_file" "${backup_dir}/${backup_filename}"; then
    rm -f -- "$tmp_file"
    echo "备份失败，未生成不完整的备份文件。" >&2
    break_end
    return 1
  fi

  echo "备份文件已创建: ${backup_dir}/${backup_filename}"
  if ui_confirm_yn "要传送备份数据到远程服务器吗？"; then
    read -r -p "请输入远端服务器IP: " remote_ip || {
      break_end
      return 0
    }
    read -r -p "目标服务器SSH端口 [默认22]: " target_port || {
      break_end
      return 0
    }
    target_port="${target_port:-22}"
    if [[ -z "$remote_ip" ]]; then
      echo "远端服务器IP不能为空，已取消传送。"
    else
      ssh-keygen -f "$HOME/.ssh/known_hosts" -R "$remote_ip" >/dev/null 2>&1 || true
      if scp -P "$target_port" -o StrictHostKeyChecking=no "${backup_dir}/${backup_filename}" "root@${remote_ip}:/home/"; then
        echo "文件已传送至远程服务器 /home/ 目录。"
      else
        echo "远程传送失败，请检查 SSH 连通性。"
      fi
    fi
  fi
  break_end
}

luopo_ldnmp_scheduled_remote_backup() {
  local useip usepasswd target_port dingshi weekday hour env_file runner_file cron_expr
  clear
  send_stats "定时远程备份"
  read -r -p "输入远程服务器IP (输入0取消): " useip || return 0
  [[ "$useip" == "0" || -z "$useip" ]] && return 0
  read -r -p "输入远程服务器SSH端口 [默认22]: " target_port || return 0
  target_port="${target_port:-22}"
  if ! luopo_ldnmp_valid_port "$target_port"; then
    echo "端口无效。" >&2
    break_end
    return 1
  fi
  read -r -s -p "输入远程服务器密码: " usepasswd || return 0
  echo
  [[ -n "$usepasswd" ]] || {
    echo "密码不能为空。"
    break_end
    return 1
  }

  env_file="$HOME/.luopo-web-remote-backup.env"
  runner_file="$HOME/.luopo-web-remote-backup.sh"
  umask 077
  cat >"$env_file" <<EOF
REMOTE_IP='${useip//\'/}'
REMOTE_PORT='${target_port}'
SSHPASS='${usepasswd//\'/}'
EOF
  chmod 600 "$env_file"

  cat >"$runner_file" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
source "$HOME/.luopo-web-remote-backup.env"
backup_file="/home/web_$(date +%Y%m%d%H%M%S).tar.gz"
tmp_file="$(mktemp /home/.luopo-web-backup.XXXXXX)"
trap 'rm -f -- "$tmp_file"' EXIT
tar -czf "$tmp_file" -C /home web
mv -f -- "$tmp_file" "$backup_file"
export SSHPASS
sshpass -e scp -P "$REMOTE_PORT" -o StrictHostKeyChecking=no "$backup_file" "root@${REMOTE_IP}:/home/"
EOF
  chmod 700 "$runner_file"

  echo "----------------------------------------"
  echo "1. 每周备份"
  echo "2. 每天备份"
  read -r -p "请输入你的选择: " dingshi || {
    break_end
    return 0
  }
  case "$dingshi" in
    1)
      read -r -p "选择每周备份的星期几 (0-6，0代表星期日): " weekday || return 0
      if [[ ! "$weekday" =~ ^[0-6]$ ]]; then
        echo "星期几必须为 0-6。"
        break_end
        return 1
      fi
      cron_expr="0 0 * * ${weekday} ${runner_file} # luopo-web-remote-backup"
      ;;
    2)
      read -r -p "选择每天备份的时间（小时，0-23）: " hour || return 0
      if [[ ! "$hour" =~ ^([0-9]|1[0-9]|2[0-3])$ ]]; then
        echo "小时必须为 0-23。"
        break_end
        return 1
      fi
      cron_expr="0 ${hour} * * * ${runner_file} # luopo-web-remote-backup"
      ;;
    *)
      echo "已取消"
      break_end
      return 0
      ;;
  esac

  luopo_install_package sshpass || {
    break_end
    return 1
  }
  check_crontab_installed || {
    break_end
    return 1
  }
  luopo_crontab_upsert "luopo-web-remote-backup" "$cron_expr" || return 1
  echo "定时远程备份已设置: $cron_expr"
  break_end
}

luopo_ldnmp_restore_all() {
  local web_root backup_dir filename backup_path=""
  root_use || return 1
  web_root="$(luopo_ldnmp_web_root)"
  backup_dir="$(dirname "$web_root")"
  send_stats "LDNMP环境还原"
  echo "可用的站点备份"
  echo "----------------------------------------"
  luopo_ldnmp_list_files_by_mtime "$backup_dir" '*.gz'
  echo
  read -r -p "回车还原最新备份，输入文件名/路径还原指定备份，输入0退出: " filename || return 0
  [[ "$filename" == "0" ]] && return 0

  if [[ -z "$filename" ]]; then
    filename="$(luopo_ldnmp_latest_file "$backup_dir" '*.tar.gz')"
  elif [[ "$filename" != /* ]]; then
    filename="${backup_dir}/${filename}"
  fi

  if [[ -z "$filename" || ! -f "$filename" ]]; then
    echo "没有找到压缩包。"
    break_end
    return 0
  fi

  if ! ui_confirm_yn "还原将替换 ${web_root} 中的站点数据，确认继续？"; then
    echo "已取消"
    break_end
    return 0
  fi

  if ! tar -tzf "$filename" >/dev/null 2>&1; then
    echo "备份文件损坏或不可读取，未执行还原。" >&2
    break_end
    return 1
  fi

  if [[ -d "$web_root" ]]; then
    (
      cd "$web_root" || exit 1
      docker compose down >/dev/null 2>&1 || true
    )
    backup_path="${web_root}.bak.$$"
    mv "$web_root" "$backup_path" || return 1
  fi

  echo -e "${gl_kjlan:-}正在解压 $filename ...${gl_bai:-}"
  if ! tar -xzf "$filename" -C "$backup_dir"; then
    echo "解压失败，正在回滚原有站点目录..." >&2
    rm -rf -- "$web_root"
    if [[ -n "$backup_path" && -d "$backup_path" ]]; then
      mv "$backup_path" "$web_root"
    fi
    break_end
    return 1
  fi

  if [[ -n "$backup_path" && -d "$backup_path" ]]; then
    rm -rf -- "$backup_path"
  fi
  install_dependency || return 1
  install_docker || return 1
  install_certbot || return 1
  install_ldnmp || return 1
  break_end
}

luopo_ldnmp_upgrade_php() {
  local web_root version compose_file backup_file tmp_ext
  web_root="$(luopo_ldnmp_web_root)"
  compose_file="${web_root}/docker-compose.yml"
  [[ -f "$compose_file" ]] || {
    echo "未找到 $compose_file" >&2
    return 1
  }

  read -r -p "请输入 php 版本号（如: 7.4 8.0 8.1 8.2 8.3，回车 8.3）: " version || return 0
  version="${version:-8.3}"
  backup_file="$(mktemp "${compose_file}.bak.XXXXXX")" || return 1
  cp -f "$compose_file" "$backup_file" || {
    rm -f -- "$backup_file"
    return 1
  }
  sed -i -e 's|kjlion/||g' -e "s|image: php:[^[:space:]]*|image: php:${version}-fpm-alpine|" "$compose_file"

  if ! (
    cd "$web_root" || exit 1
    docker compose pull php || exit 1
    docker compose up -d --force-recreate php || exit 1
  ); then
    mv -f "$backup_file" "$compose_file"
    echo "PHP 拉取或重建失败，已回滚 docker-compose.yml，保留原容器配置。" >&2
    return 1
  fi
  rm -f -- "$backup_file"

  docker exec php chown -R www-data:www-data /var/www/html >/dev/null 2>&1 || true
  tmp_ext="$(mktemp)" || return 1
  if curl -fsSL -o "$tmp_ext" "${gh_proxy:-}github.com/mlocati/docker-php-extension-installer/releases/latest/download/install-php-extensions"; then
    docker exec php mkdir -p /usr/local/bin/ >/dev/null 2>&1 || true
    docker cp "$tmp_ext" php:/usr/local/bin/install-php-extensions >/dev/null 2>&1 || true
    docker exec php chmod +x /usr/local/bin/install-php-extensions >/dev/null 2>&1 || true
    docker exec php install-php-extensions mysqli pdo_mysql gd intl zip exif bcmath opcache redis imagick soap || true
  fi
  rm -f -- "$tmp_ext"

  docker exec php sh -c 'printf "upload_max_filesize=50M\n" > /usr/local/etc/php/conf.d/uploads.ini
printf "post_max_size=50M\n" > /usr/local/etc/php/conf.d/post.ini
printf "memory_limit=512M\n" > /usr/local/etc/php/conf.d/memory.ini
printf "max_execution_time=1200\n" > /usr/local/etc/php/conf.d/max_execution_time.ini
printf "max_input_time=600\n" > /usr/local/etc/php/conf.d/max_input_time.ini
printf "max_input_vars=5000\n" > /usr/local/etc/php/conf.d/max_input_vars.ini' >/dev/null 2>&1 || true

  fix_phpfpm_conf php
  docker restart php nginx >/dev/null 2>&1 || true
  echo "更新 php 完成 (v${version})"
}

luopo_ldnmp_upgrade_mysql() {
  local web_root version compose_file backup_file
  web_root="$(luopo_ldnmp_web_root)"
  compose_file="${web_root}/docker-compose.yml"
  [[ -f "$compose_file" ]] || {
    echo "未找到 $compose_file" >&2
    return 1
  }

  read -r -p "请输入 mysql 版本号（如: 8.0 8.3 8.4 9.0，回车 latest）: " version || return 0
  version="${version:-latest}"
  backup_file="$(mktemp "${compose_file}.bak.XXXXXX")" || return 1
  cp -f "$compose_file" "$backup_file" || {
    rm -f -- "$backup_file"
    return 1
  }
  sed -i "s|image: mysql[^[:space:]]*|image: mysql:${version}|" "$compose_file"

  if ! (
    cd "$web_root" || exit 1
    docker compose pull mysql || exit 1
    docker compose up -d --force-recreate mysql || exit 1
  ); then
    mv -f "$backup_file" "$compose_file"
    echo "MySQL 拉取或重建失败，已回滚 docker-compose.yml。" >&2
    return 1
  fi
  rm -f -- "$backup_file"
  docker restart mysql >/dev/null 2>&1 || true
  echo "更新 mysql 完成 (${version})"
}

luopo_ldnmp_update_menu() {
  local sub_choice web_root
  root_use || return 1
  web_root="$(luopo_ldnmp_web_root)"
  while true; do
    clear
    send_stats "更新LDNMP环境"
    ui_frame_line
    echo "更新LDNMP环境"
    ui_frame_line
    ldnmp_v
    echo "发现新版本的组件:"
    check_docker_image_update nginx
    [[ -n "${update_status:-}" ]] && echo -e "${gl_huang:-}nginx $update_status${gl_bai:-}"
    check_docker_image_update php
    [[ -n "${update_status:-}" ]] && echo -e "${gl_huang:-}php $update_status${gl_bai:-}"
    check_docker_image_update mysql
    [[ -n "${update_status:-}" ]] && echo -e "${gl_huang:-}mysql $update_status${gl_bai:-}"
    check_docker_image_update redis
    [[ -n "${update_status:-}" ]] && echo -e "${gl_huang:-}redis $update_status${gl_bai:-}"
    ui_sep_line "${gl_huang:-}"
    ui_category_header "组件更新" "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "1." "${gl_bai:-}" "更新 nginx" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "2." "${gl_bai:-}" "更新 mysql" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "3." "${gl_bai:-}" "更新 php" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "4." "${gl_bai:-}" "更新 redis" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "5." "${gl_bai:-}" "更新完整环境" "${gl_bai:-}"
    ui_sep_line "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) nginx_upgrade ;;
      2) luopo_ldnmp_upgrade_mysql ;;
      3) luopo_ldnmp_upgrade_php ;;
      4)
        if (
          cd "$web_root" || exit 1
          docker compose pull redis || exit 1
          docker compose up -d --force-recreate redis || exit 1
        ); then
          echo "更新 redis 完成"
        else
          echo "更新 redis 失败"
        fi
        ;;
      5)
        if ui_confirm_yn "长时间不更新环境的用户请谨慎，确定完整更新 LDNMP 环境吗？"; then
          if (
            cd "$web_root" || exit 1
            docker compose pull || exit 1
            docker compose up -d --force-recreate || exit 1
          ); then
            echo "完整环境更新完成"
          else
            echo "完整环境更新失败，请检查上方错误。"
          fi
        else
          echo "已取消"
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

luopo_ldnmp_uninstall() {
  local web_root
  root_use || return 1
  web_root="$(luopo_ldnmp_web_root)"
  send_stats "卸载LDNMP环境"
  if ! ui_confirm_yn "强烈建议先备份全部网站数据，确定卸载并删除所有网站数据吗？"; then
    echo "已取消"
    break_end
    return 0
  fi

  if [[ -d "$web_root" ]]; then
    if command -v docker >/dev/null 2>&1; then
      if ! docker info >/dev/null 2>&1; then
        echo "Docker 服务不可用，已取消卸载以保护现有数据。" >&2
        break_end
        return 1
      fi
      (
        cd "$web_root" || exit 1
        docker compose down --rmi all || true
        if [[ -f docker-compose.phpmyadmin.yml ]]; then
          docker compose -f docker-compose.phpmyadmin.yml down --rmi all >/dev/null 2>&1 || true
        fi
      )
    fi
    rm -rf -- "$web_root"
    luopo_crontab_remove_pattern "auto_cert_renewal.sh" || true
    luopo_crontab_remove_pattern "logrotate" || true
    echo "LDNMP 环境已卸载"
  else
    echo "未检测到 ${web_root}，LDNMP 环境可能未安装。"
  fi
  break_end
}
