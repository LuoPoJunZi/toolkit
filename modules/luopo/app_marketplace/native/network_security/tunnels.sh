#!/usr/bin/env bash
set -euo pipefail

# FRP tunnel server/client applications (multi-arch snowdreamtech images).

luopo_app_marketplace_frp_dir() {
  printf '%s\n' "${LUOPO_FRP_DIR:-/home/frp}"
}

luopo_app_marketplace_frps_write_config() {
  local frp_dir conf_file token dashboard_user dashboard_pwd tmp_file
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  conf_file="${frp_dir}/frps.toml"
  token="$(openssl rand -hex 16)" || return 1
  dashboard_user="admin"
  dashboard_pwd="$(openssl rand -hex 8)" || return 1

  mkdir -p "$frp_dir" || return 1
  tmp_file="$(mktemp "${conf_file}.tmp.XXXXXX")" || return 1
  if ! cat >"$tmp_file" <<EOF || ! chmod 600 "$tmp_file" || ! mv -f -- "$tmp_file" "$conf_file"; then
bindPort = 8055
auth.method = "token"
auth.token = "${token}"
webServer.addr = "0.0.0.0"
webServer.port = 8056
webServer.user = "${dashboard_user}"
webServer.password = "${dashboard_pwd}"
EOF
    rm -f -- "$tmp_file"
    return 1
  fi
  echo "FRP 服务端 token: ${token}"
  echo "Dashboard 用户名: ${dashboard_user}"
  echo "Dashboard 密码: ${dashboard_pwd}"
}

luopo_app_marketplace_frps_install() {
  local frp_dir conf_file
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  conf_file="${frp_dir}/frps.toml"
  install openssl || return 1
  if [[ ! -f "$conf_file" ]]; then
    luopo_app_marketplace_frps_write_config || return 1
  fi
  luopo_app_driver_container_install "frps" "snowdreamtech/frps:latest" "-" "-" "-" -- \
    --network host \
    -v "${conf_file}:/etc/frp/frps.toml" || return 1
  open_port 8055 8056 || true
}

luopo_app_marketplace_frps_update() {
  luopo_app_marketplace_native_update_container \
    "snowdreamtech/frps:latest" \
    luopo_app_marketplace_frps_install
}

luopo_app_marketplace_frps_uninstall() {
  local frp_dir
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  if command -v docker >/dev/null 2>&1; then
    if ! docker info >/dev/null 2>&1; then
      echo "Docker 服务不可用，已取消卸载以保护现有配置。" >&2
      return 1
    fi
    docker rm -f frps >/dev/null 2>&1 || true
    docker rmi -f snowdreamtech/frps:latest >/dev/null 2>&1 || true
  fi
  rm -f -- "${frp_dir}/frps.toml"
  rmdir "$frp_dir" 2>/dev/null || true
  echo "应用已卸载"
}

luopo_app_marketplace_frps_menu() {
  local choice state frp_dir
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  luopo_app_marketplace_bootstrap || return 1
  while true; do
    clear
    state="$(luopo_app_marketplace_native_app_state "frps")"
    ui_frame_line
    echo "FRP内网穿透服务端 ${state}"
    ui_frame_line
    echo "FRP 服务端，默认监听 8055，Dashboard 端口 8056。"
    echo "官网介绍: https://github.com/fatedier/frp"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "服务管理" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "更新" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看配置" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "重新生成配置" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "查看容器状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "查看服务日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "7." "${gl_bai:-}" "卸载" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0

    case "$choice" in
      1)
        if ! luopo_app_marketplace_native_install_docker_runtime; then
          break_end
          continue
        fi
        if ! docker pull snowdreamtech/frps:latest; then
          echo "FRP 服务端镜像下载失败。"
        elif luopo_app_marketplace_frps_install; then
          luopo_app_marketplace_native_add_app_id "26" || echo "状态记录保存失败。"
        else
          echo "FRP 服务端安装失败，未写入安装记录。"
        fi
        ;;
      2)
        if ! luopo_app_marketplace_native_install_docker_runtime; then
          break_end
          continue
        fi
        if luopo_app_marketplace_frps_update; then
          luopo_app_marketplace_native_add_app_id "26" || echo "状态记录保存失败。"
        else
          echo "FRP 服务端更新失败，原有容器已保留。"
        fi
        ;;
      3)
        if [[ -f "${frp_dir}/frps.toml" ]]; then
          cat "${frp_dir}/frps.toml"
        else
          echo "未找到 ${frp_dir}/frps.toml"
        fi
        ;;
      4)
        if ui_confirm_yn "重新生成会覆盖现有 FRP 服务端配置和 token，确认继续？"; then
          if luopo_app_marketplace_frps_write_config && luopo_app_marketplace_native_install_docker_runtime && luopo_app_marketplace_frps_update; then
            luopo_app_marketplace_native_add_app_id "26" || echo "状态记录保存失败。"
          else
            echo "FRP 服务端重新配置失败，请检查镜像与配置。"
          fi
        else
          echo "已取消"
        fi
        ;;
      5)
        docker ps -a --filter name=frps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
        ;;
      6)
        docker logs --tail 80 frps 2>/dev/null || echo "未检测到 frps 容器。"
        ;;
      7)
        if luopo_app_marketplace_frps_uninstall; then
          luopo_app_marketplace_native_remove_app_id "26" || echo "状态记录清理失败。"
        else
          echo "FRP 服务端卸载失败，保留安装记录。"
        fi
        ;;
      0)
        return 0
        ;;
      *)
        echo "无效的输入!"
        ;;
    esac
    break_end
  done
}

luopo_app_marketplace_frpc_write_config() {
  local frp_dir conf_file server_addr token tmp_file
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  conf_file="${frp_dir}/frpc.toml"
  read -r -p "请输入 FRP 服务端 IP/域名（输入0取消）: " server_addr || return 1
  [[ -n "$server_addr" && "$server_addr" != "0" ]] || return 1
  read -r -p "请输入 FRP 服务端 token（输入0取消）: " token || return 1
  [[ -n "$token" && "$token" != "0" ]] || return 1

  mkdir -p "$frp_dir" || return 1
  tmp_file="$(mktemp "${conf_file}.tmp.XXXXXX")" || return 1
  if ! cat >"$tmp_file" <<EOF || ! chmod 600 "$tmp_file" || ! mv -f -- "$tmp_file" "$conf_file"; then
serverAddr = "${server_addr}"
serverPort = 8055
auth.method = "token"
auth.token = "${token}"
EOF
    rm -f -- "$tmp_file"
    return 1
  fi
}

luopo_app_marketplace_frpc_parse_services() {
  local conf_file="$1"
  [[ -f "$conf_file" ]] || return 0

  awk '
    function flush() {
      if (mode != "" && name != "") {
        printf "%s|%s|%s|%s|%s\n", name, (ptype == "" ? "tcp" : ptype), local_ip, local_port, remote_port
      }
      mode = ""
      name = ""
      ptype = ""
      local_ip = ""
      local_port = ""
      remote_port = ""
    }
    function clean(val) {
      sub(/^[[:space:]]+/, "", val)
      sub(/[[:space:]]+$/, "", val)
      gsub(/^["'\'']|["'\'']$/, "", val)
      return val
    }
    /^[[:space:]]*\[\[proxies\]\][[:space:]]*$/ {
      flush()
      mode = "modern"
      next
    }
    /^[[:space:]]*\[[^\[\]]+\][[:space:]]*$/ {
      flush()
      sec = $0
      sub(/^[[:space:]]*\[/, "", sec)
      sub(/\][[:space:]]*$/, "", sec)
      if (sec != "common") {
        mode = "legacy"
        name = sec
      }
      next
    }
    mode != "" && /^[[:space:]]*[A-Za-z_]+[[:space:]]*=/ {
      key = $0
      sub(/=.*/, "", key)
      sub(/^[[:space:]]+/, "", key)
      sub(/[[:space:]]+$/, "", key)
      val = $0
      sub(/^[^=]*=/, "", val)
      val = clean(val)
      if (key == "name") name = val
      else if (key == "type") ptype = val
      else if (key == "localIP" || key == "local_ip") local_ip = val
      else if (key == "localPort" || key == "local_port") local_port = val
      else if (key == "remotePort" || key == "remote_port") remote_port = val
    }
    END { flush() }
  ' "$conf_file"
}

luopo_app_marketplace_frpc_list_services() {
  local frp_dir conf_file rows name ptype local_ip local_port remote_port
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  conf_file="${frp_dir}/frpc.toml"
  [[ -f "$conf_file" ]] || return 0

  rows="$(luopo_app_marketplace_frpc_parse_services "$conf_file")"
  if [[ -z "$rows" ]]; then
    echo "当前暂无已配置的穿透服务"
    return 0
  fi

  printf '%-16s %-8s %-20s %s\n' "服务名称" "协议" "内网地址" "外网端口"
  while IFS='|' read -r name ptype local_ip local_port remote_port; do
    [[ -n "$name" ]] || continue
    printf '%-16s %-8s %-20s %s\n' "$name" "$ptype" "${local_ip}:${local_port}" "$remote_port"
  done <<<"$rows"
}

luopo_app_marketplace_frpc_restart_if_present() {
  if command -v docker >/dev/null 2>&1 && docker inspect --type container frpc >/dev/null 2>&1; then
    docker restart frpc >/dev/null 2>&1 || echo "frpc 容器重启失败，请手动检查。" >&2
  fi
}

luopo_app_marketplace_frpc_add_service() {
  local frp_dir conf_file service_name service_type local_ip local_port remote_port existing tmp_file
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  conf_file="${frp_dir}/frpc.toml"

  if [[ ! -f "$conf_file" ]]; then
    echo "未找到 ${conf_file}，请先安装或初始化 FRP 客户端配置。"
    return 1
  fi

  read -r -p "请输入服务名称 (仅支持字母/数字/_/-，输入0取消): " service_name || return 0
  [[ "$service_name" == "0" ]] && return 0
  if [[ ! "$service_name" =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "服务名称不合法，仅支持字母、数字、下划线和短横线。"
    return 1
  fi

  existing="$(luopo_app_marketplace_frpc_parse_services "$conf_file" | awk -F'|' '{print $1}')"
  if [[ -n "$existing" ]] && grep -qxF -- "$service_name" <<<"$existing"; then
    echo "服务 ${service_name} 已存在，请更换名称。"
    return 1
  fi

  read -r -p "请输入转发协议 (tcp/udp，回车默认 tcp，输入0取消): " service_type || return 0
  [[ "$service_type" == "0" ]] && return 0
  service_type="${service_type:-tcp}"
  service_type="${service_type,,}"
  if [[ "$service_type" != "tcp" && "$service_type" != "udp" ]]; then
    echo "不支持的协议类型: ${service_type}（仅支持 tcp 或 udp）。"
    return 1
  fi

  read -r -p "请输入内网 IP (回车默认 127.0.0.1，输入0取消): " local_ip || return 0
  [[ "$local_ip" == "0" ]] && return 0
  local_ip="${local_ip:-127.0.0.1}"

  read -r -p "请输入内网端口 (1-65535，输入0取消): " local_port || return 0
  [[ "$local_port" == "0" ]] && return 0
  if ! luopo_app_marketplace_native_valid_port "$local_port"; then
    echo "内网端口必须为 1-65535 之间的整数。"
    return 1
  fi
  local_port="$((10#$local_port))"

  read -r -p "请输入外网端口 (1-65535，输入0取消): " remote_port || return 0
  [[ "$remote_port" == "0" ]] && return 0
  if ! luopo_app_marketplace_native_valid_port "$remote_port"; then
    echo "外网端口必须为 1-65535 之间的整数。"
    return 1
  fi
  remote_port="$((10#$remote_port))"

  tmp_file="$(mktemp "${conf_file}.tmp.XXXXXX")" || return 1
  if ! cat "$conf_file" >"$tmp_file" \
    || ! cat >>"$tmp_file" <<EOF || ! chmod 600 "$tmp_file" || ! mv -f -- "$tmp_file" "$conf_file"; then

[[proxies]]
name = "${service_name}"
type = "${service_type}"
localIP = "${local_ip}"
localPort = ${local_port}
remotePort = ${remote_port}
EOF
    rm -f -- "$tmp_file"
    return 1
  fi

  echo "已添加穿透服务: ${service_name} (${service_type} ${local_ip}:${local_port} -> :${remote_port})"
  luopo_app_marketplace_frpc_restart_if_present
}

luopo_app_marketplace_frpc_remove_service() {
  local frp_dir conf_file choice target_name i tmp_file
  local -a entries=() names=()
  local name ptype local_ip local_port remote_port

  frp_dir="$(luopo_app_marketplace_frp_dir)"
  conf_file="${frp_dir}/frpc.toml"
  if [[ ! -f "$conf_file" ]]; then
    echo "未找到 ${conf_file}。"
    return 0
  fi

  while IFS='|' read -r name ptype local_ip local_port remote_port; do
    [[ -n "$name" ]] || continue
    names+=("$name")
    entries+=("${name} (${ptype} ${local_ip}:${local_port} -> :${remote_port})")
  done < <(luopo_app_marketplace_frpc_parse_services "$conf_file")

  if ((${#names[@]} == 0)); then
    echo "当前暂无可删除的穿透服务。"
    return 0
  fi

  echo "已配置的穿透服务:"
  for i in "${!entries[@]}"; do
    printf '%-4s %s\n' "$((i + 1))." "${entries[i]}"
  done
  read -r -p "请输入要删除的服务编号（输入0取消）: " choice || return 0
  [[ "$choice" == "0" ]] && return 0
  if [[ ! "$choice" =~ ^[0-9]+$ ]] || ((10#$choice < 1 || 10#$choice > ${#names[@]})); then
    echo "无效的编号!"
    return 1
  fi

  target_name="${names[$((10#$choice - 1))]}"
  if ! ui_confirm_yn "确认删除穿透服务 ${target_name}？"; then
    echo "已取消"
    return 0
  fi

  tmp_file="$(mktemp "${conf_file}.tmp.XXXXXX")" || return 1
  if ! awk -v target="$target_name" '
    function emit_block() {
      if (buf == "") return
      if (!skip) printf "%s", buf
      buf = ""
      skip = 0
      in_proxy = 0
    }
    function clean(val) {
      sub(/^[[:space:]]+/, "", val)
      sub(/[[:space:]]+$/, "", val)
      gsub(/^["'\'']|["'\'']$/, "", val)
      return val
    }
    /^[[:space:]]*\[\[proxies\]\][[:space:]]*$/ {
      emit_block()
      in_proxy = 1
      buf = $0 "\n"
      next
    }
    /^[[:space:]]*\[[^\[\]]+\][[:space:]]*$/ {
      emit_block()
      sec = $0
      sub(/^[[:space:]]*\[/, "", sec)
      sub(/\][[:space:]]*$/, "", sec)
      if (sec == target) {
        in_proxy = 1
        skip = 1
        buf = $0 "\n"
      } else {
        print
      }
      next
    }
    in_proxy {
      buf = buf $0 "\n"
      if ($0 ~ /^[[:space:]]*name[[:space:]]*=/) {
        val = $0
        sub(/^[^=]*=/, "", val)
        if (clean(val) == target) skip = 1
      }
      next
    }
    { print }
    END { emit_block() }
  ' "$conf_file" >"$tmp_file" || ! chmod 600 "$tmp_file" || ! mv -f -- "$tmp_file" "$conf_file"; then
    rm -f -- "$tmp_file"
    return 1
  fi

  echo "已删除穿透服务: ${target_name}"
  luopo_app_marketplace_frpc_restart_if_present
}

luopo_app_marketplace_frpc_install() {
  local frp_dir conf_file
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  conf_file="${frp_dir}/frpc.toml"
  if [[ ! -f "$conf_file" ]]; then
    luopo_app_marketplace_frpc_write_config || return 1
  fi
  luopo_app_driver_container_install "frpc" "snowdreamtech/frpc:latest" "-" "-" "-" -- \
    --network host \
    -v "${conf_file}:/etc/frp/frpc.toml"
}

luopo_app_marketplace_frpc_update() {
  luopo_app_marketplace_native_update_container \
    "snowdreamtech/frpc:latest" \
    luopo_app_marketplace_frpc_install
}

luopo_app_marketplace_frpc_uninstall() {
  local frp_dir
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  if command -v docker >/dev/null 2>&1; then
    if ! docker info >/dev/null 2>&1; then
      echo "Docker 服务不可用，已取消卸载以保护现有配置。" >&2
      return 1
    fi
    docker rm -f frpc >/dev/null 2>&1 || true
    docker rmi -f snowdreamtech/frpc:latest >/dev/null 2>&1 || true
  fi
  rm -f -- "${frp_dir}/frpc.toml"
  rmdir "$frp_dir" 2>/dev/null || true
  echo "应用已卸载"
}

luopo_app_marketplace_frpc_menu() {
  local choice state frp_dir
  frp_dir="$(luopo_app_marketplace_frp_dir)"
  luopo_app_marketplace_bootstrap || return 1
  while true; do
    clear
    state="$(luopo_app_marketplace_native_app_state "frpc")"
    ui_frame_line
    echo "FRP内网穿透客户端 ${state}"
    ui_frame_line
    echo "FRP 客户端，连接服务端后可配置内网穿透规则。"
    echo "官网介绍: https://github.com/fatedier/frp"
    if [[ -f "${frp_dir}/frpc.toml" ]]; then
      ui_sep_line "${gl_kjlan:-}"
      luopo_app_marketplace_frpc_list_services
    fi
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "服务管理" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "更新" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "卸载" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "穿透规则与配置" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "添加对外穿透服务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "删除对外穿透服务" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "查看配置文件" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "7." "${gl_bai:-}" "重新生成基础配置" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "8." "${gl_bai:-}" "查看容器状态与日志" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0

    case "$choice" in
      1)
        if ! luopo_app_marketplace_native_install_docker_runtime; then
          break_end
          continue
        fi
        if ! docker pull snowdreamtech/frpc:latest; then
          echo "FRP 客户端镜像下载失败。"
        elif luopo_app_marketplace_frpc_install; then
          luopo_app_marketplace_native_add_app_id "27" || echo "状态记录保存失败。"
        else
          echo "FRP 客户端安装失败，未写入安装记录。"
        fi
        ;;
      2)
        if ! luopo_app_marketplace_native_install_docker_runtime; then
          break_end
          continue
        fi
        if luopo_app_marketplace_frpc_update; then
          luopo_app_marketplace_native_add_app_id "27" || echo "状态记录保存失败。"
        else
          echo "FRP 客户端更新失败，原有容器已保留。"
        fi
        ;;
      3)
        if luopo_app_marketplace_frpc_uninstall; then
          luopo_app_marketplace_native_remove_app_id "27" || echo "状态记录清理失败。"
        else
          echo "FRP 客户端卸载失败，保留安装记录。"
        fi
        ;;
      4)
        luopo_app_marketplace_frpc_add_service || true
        ;;
      5)
        luopo_app_marketplace_frpc_remove_service || true
        ;;
      6)
        if [[ -f "${frp_dir}/frpc.toml" ]]; then
          cat "${frp_dir}/frpc.toml"
        else
          echo "未找到 ${frp_dir}/frpc.toml"
        fi
        ;;
      7)
        if ui_confirm_yn "重新生成会覆盖现有 FRP 客户端基础配置与穿透规则，确认继续？"; then
          if luopo_app_marketplace_frpc_write_config && luopo_app_marketplace_native_install_docker_runtime && luopo_app_marketplace_frpc_update; then
            luopo_app_marketplace_native_add_app_id "27" || echo "状态记录保存失败。"
          else
            echo "FRP 客户端重新配置失败，请检查镜像与配置。"
          fi
        else
          echo "已取消"
        fi
        ;;
      8)
        docker ps -a --filter name=frpc --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
        echo "----------------------------------------"
        docker logs --tail 80 frpc 2>/dev/null || echo "未检测到 frpc 容器。"
        ;;
      0)
        return 0
        ;;
      *)
        echo "无效的输入!"
        ;;
    esac
    break_end
  done
}
