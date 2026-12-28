#!/usr/bin/env bash
set -euo pipefail

# LDNMP environment and nginx-only installation actions.

luopo_ldnmp_install_all() {
  send_stats "安装LDNMP环境"
  root_use || return 1
  clear
  echo -e "${gl_huang:-}开始安装LDNMP环境...${gl_bai:-}"
  check_disk_space 3 /home || return 1
  ldnmp_install_status_one || return 0
  install_dependency || return 1
  install_docker || return 1
  install_certbot || return 1
  install_ldnmp_conf || return 1
  install_ldnmp || return 1
  break_end
}

luopo_ldnmp_install_nginx_only() {
  local nginx_version
  send_stats "安装nginx环境"
  root_use || return 1
  if command -v docker >/dev/null 2>&1 && docker inspect nginx >/dev/null 2>&1; then
    echo -e "${gl_huang:-}提示: ${gl_bai:-}Nginx 环境已安装，如需升级请使用「37. 更新LDNMP环境」。"
    break_end
    return 0
  fi
  clear
  echo -e "${gl_huang:-}nginx未安装，开始安装nginx环境...${gl_bai:-}"
  ldnmp_install_status_one || return 0
  install_dependency || return 1
  install_docker || return 1
  install_certbot || return 1
  install_ldnmp_conf || return 1
  nginx_upgrade || return 1
  clear
  nginx_version="$(docker exec nginx nginx -v 2>&1 | sed -nE 's|.*nginx/([0-9]+\.[0-9]+\.[0-9]+).*|\1|p' | head -n 1 || true)"
  echo "nginx已安装完成"
  echo -e "当前版本: ${gl_huang:-}v${nginx_version:-N/A}${gl_bai:-}"
  echo
  break_end
}
