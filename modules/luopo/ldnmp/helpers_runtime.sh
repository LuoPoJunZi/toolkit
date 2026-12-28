#!/usr/bin/env bash
set -euo pipefail

luopo_ldnmp_certificate_count() {
  local cert_file count=0

  for cert_file in /home/web/certs/*_cert.pem; do
    [[ -f "$cert_file" ]] || continue
    ((count += 1))
  done
  printf '%s\n' "$count"
}

ldnmp_v() {
  local nginx_version mysql_version php_version redis_version dbrootpasswd

  nginx_version="$(docker exec nginx nginx -v 2>&1 | sed -nE 's|.*nginx/([0-9]+\.[0-9]+\.[0-9]+).*|\1|p' | head -n 1 || true)"
  printf 'nginx : %bv%s%b' "${gl_huang:-}" "${nginx_version:-N/A}" "${gl_bai:-}"

  dbrootpasswd="$(awk -F: '/MYSQL_ROOT_PASSWORD:/ {sub(/^[[:space:]]+/, "", $2); gsub(/[[:space:]]/, "", $2); print $2; exit}' /home/web/docker-compose.yml 2>/dev/null || true)"
  if [[ -n "$dbrootpasswd" ]]; then
    mysql_version="$(docker exec mysql mysql -u root -p"$dbrootpasswd" -e 'SELECT VERSION();' 2>/dev/null | tail -n 1 || true)"
  fi
  printf '            mysql : %bv%s%b' "${gl_huang:-}" "${mysql_version:-N/A}" "${gl_bai:-}"

  php_version="$(docker exec php php -v 2>/dev/null | sed -nE 's|.*PHP ([0-9]+\.[0-9]+\.[0-9]+).*|\1|p' | head -n 1 || true)"
  printf '            php : %bv%s%b' "${gl_huang:-}" "${php_version:-N/A}" "${gl_bai:-}"

  redis_version="$(docker exec redis redis-server -v 2>&1 | sed -nE 's|.*v=+([0-9]+\.[0-9]+).*|\1|p' | head -n 1 || true)"
  printf '            redis : %bv%s%b\n' "${gl_huang:-}" "${redis_version:-N/A}" "${gl_bai:-}"
  echo "------------------------"
  echo
}

luopo_ldnmp_render_status_banner() {
  local cert_count db_count dbrootpasswd
  cert_count="$(luopo_ldnmp_certificate_count)"
  db_count="0"

  dbrootpasswd="$(awk -F: '/MYSQL_ROOT_PASSWORD:/ {sub(/^[[:space:]]+/, "", $2); gsub(/[[:space:]]/, "", $2); print $2; exit}' /home/web/docker-compose.yml 2>/dev/null || true)"
  if [[ -n "$dbrootpasswd" ]] && docker inspect mysql >/dev/null 2>&1; then
    db_count="$(docker exec mysql mysql -u root -p"$dbrootpasswd" -e 'SHOW DATABASES;' 2>/dev/null | grep -Evc 'Database|information_schema|mysql|performance_schema|sys' || true)"
  fi

  if command -v docker >/dev/null 2>&1 && docker ps --filter "name=nginx" --filter "status=running" | grep -q nginx; then
    printf '%b------------------------\n' "${gl_huang:-}"
    printf '%b环境已安装%b  站点: %b%s%b  数据库: %b%s%b\n' "${gl_lv:-}" "${gl_bai:-}" "${gl_lv:-}" "$cert_count" "${gl_bai:-}" "${gl_lv:-}" "$db_count" "${gl_bai:-}"
  fi
}

luopo_ldnmp_ip_address() {
  luopo_ip_address "$@"
}
