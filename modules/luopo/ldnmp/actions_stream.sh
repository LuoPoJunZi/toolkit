#!/usr/bin/env bash
set -euo pipefail

luopo_ldnmp_ensure_stream_block() {
  local web_root nginx_conf
  web_root="$(luopo_ldnmp_web_root)"
  nginx_conf="${web_root}/nginx.conf"
  mkdir -p "${web_root}/stream.d" || return 1
  [[ -f "$nginx_conf" ]] || return 0
  if ! grep -q '^[[:space:]]*stream[[:space:]]*{' "$nginx_conf"; then
    cat >>"$nginx_conf" <<'EOF'

stream {
    include /etc/nginx/stream.d/*.conf;
}
EOF
  fi
}

luopo_ldnmp_stream_proxy() {
  local sub_choice web_root
  root_use || return 1
  nginx_install_status || return 1
  web_root="$(luopo_ldnmp_web_root)"
  mkdir -p "${web_root}/stream.d" || return 1

  while true; do
    clear
    ui_frame_line
    echo "Stream四层代理转发"
    ui_frame_line
    luopo_ldnmp_stream_list
    ui_sep_line "${gl_huang:-}"
    ui_category_header "转发管理" "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "1." "${gl_bai:-}" "添加 TCP 转发" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "2." "${gl_bai:-}" "添加 UDP 转发" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "3." "${gl_bai:-}" "删除转发规则" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "4." "${gl_bai:-}" "校验并重载 Nginx" "${gl_bai:-}"
    ui_sep_line "${gl_huang:-}"
    printf '%b%-4s %b%s%b\n' "${gl_huang:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) luopo_ldnmp_stream_add tcp ;;
      2) luopo_ldnmp_stream_add udp ;;
      3) luopo_ldnmp_stream_delete ;;
      4)
        if docker exec nginx nginx -t && docker exec nginx nginx -s reload; then
          echo "Nginx 校验通过并已重载"
        else
          echo "Nginx 校验或重载失败，请检查配置。"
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

luopo_ldnmp_stream_list() {
  local stream_dir conf name proto listen backends
  stream_dir="$(luopo_ldnmp_web_root)/stream.d"
  if [[ ! -d "$stream_dir" ]] || [[ -z "$(find "$stream_dir" -maxdepth 1 -type f -name '*.conf' -print -quit 2>/dev/null)" ]]; then
    echo "暂无转发规则"
    return 0
  fi
  printf '%-20s %-6s %-16s %s\n' "服务名" "协议" "监听端口" "后端地址"
  for conf in "$stream_dir"/*.conf; do
    [[ -f "$conf" ]] || continue
    name="$(basename "$conf" .conf)"
    if grep -qi 'udp;' "$conf" 2>/dev/null; then
      proto="udp"
    else
      proto="tcp"
    fi
    listen="$(awk '/^[[:space:]]*listen[[:space:]]+/ && $2 !~ /^\[::\]/ { sub(/;/, "", $2); print $2; exit }' "$conf")"
    backends="$(awk '/^[[:space:]]*server[[:space:]]+/ { sub(/;/, "", $2); out = (out == "" ? $2 : out "," $2) } END { print out }' "$conf")"
    printf '%-20s %-6s %-16s %s\n' "$name" "$proto" "${listen:-N/A}" "${backends:-N/A}"
  done
}

luopo_ldnmp_stream_add() {
  local proto="$1"
  local web_root conf_file name listen_port backend_input server listen_v4 listen_v6 upstream_lines=""
  local -a backend_list=()

  web_root="$(luopo_ldnmp_web_root)"
  read -r -p "服务名（英文/数字/下划线/短横线，输入0取消）: " name || return 0
  [[ "$name" == "0" ]] && return 0
  read -r -p "本机监听端口 (1-65535，输入0取消): " listen_port || return 0
  [[ "$listen_port" == "0" ]] && return 0
  read -r -p "后端地址 IP:端口（多个用空格分隔，输入0取消）: " backend_input || return 0
  [[ "$backend_input" == "0" ]] && return 0

  if [[ ! "$name" =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "服务名不合法。"
    return 1
  fi
  if ! luopo_ldnmp_valid_port "$listen_port"; then
    echo "监听端口必须为 1-65535 之间的整数。"
    return 1
  fi
  listen_port="$((10#$listen_port))"

  read -r -a backend_list <<<"$backend_input"
  if ((${#backend_list[@]} == 0)); then
    echo "至少需要填写一个后端地址。"
    return 1
  fi
  for server in "${backend_list[@]}"; do
    upstream_lines+="    server ${server};"$'\n'
  done

  luopo_ldnmp_ensure_stream_block || return 1
  conf_file="${web_root}/stream.d/${name}.conf"
  if [[ "$proto" == "udp" ]]; then
    listen_v4="listen ${listen_port} udp;"
    listen_v6="listen [::]:${listen_port} udp;"
  else
    listen_v4="listen ${listen_port};"
    listen_v6="listen [::]:${listen_port};"
  fi

  cat >"$conf_file" <<EOF || return 1
upstream ${name}_backend {
${upstream_lines}}

server {
    ${listen_v4}
    ${listen_v6}
    proxy_pass ${name}_backend;
}
EOF

  if command -v docker >/dev/null 2>&1; then
    if ! docker exec nginx nginx -t >/dev/null 2>&1; then
      rm -f -- "$conf_file"
      echo "Nginx 校验失败，已自动回滚并删除 ${name}.conf。" >&2
      return 1
    fi
    docker exec nginx nginx -s reload >/dev/null 2>&1 || true
  fi
  echo "Stream 转发规则已添加: ${name} (${proto} :${listen_port})"
}

luopo_ldnmp_stream_delete() {
  local stream_dir conf choice target_name i
  local -a names=()
  stream_dir="$(luopo_ldnmp_web_root)/stream.d"
  [[ -d "$stream_dir" ]] || {
    echo "暂无转发规则"
    return 0
  }

  for conf in "$stream_dir"/*.conf; do
    [[ -f "$conf" ]] || continue
    names+=("$(basename "$conf" .conf)")
  done
  if ((${#names[@]} == 0)); then
    echo "暂无可删除的转发规则"
    return 0
  fi

  echo "已配置的 Stream 规则:"
  for i in "${!names[@]}"; do
    printf '%-4s %s\n' "$((i + 1))." "${names[i]}"
  done
  read -r -p "请输入要删除的规则编号（输入0取消）: " choice || return 0
  [[ "$choice" == "0" ]] && return 0
  if [[ ! "$choice" =~ ^[0-9]+$ ]] || ((10#$choice < 1 || 10#$choice > ${#names[@]})); then
    echo "无效的编号!"
    return 1
  fi

  target_name="${names[$((10#$choice - 1))]}"
  if ! ui_confirm_yn "确认删除 Stream 规则 ${target_name}？"; then
    echo "已取消"
    return 0
  fi
  rm -f -- "${stream_dir}/${target_name}.conf"
  if command -v docker >/dev/null 2>&1; then
    docker exec nginx nginx -s reload >/dev/null 2>&1 || true
  fi
  echo "Stream 转发规则已删除: ${target_name}"
}
