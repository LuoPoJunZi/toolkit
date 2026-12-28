#!/usr/bin/env bash
set -euo pipefail

# Certificate management and remote desktop access applications.

luopo_app_marketplace_lucky_install() {
  local app_port="$1"
  local app_root i running=""
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "lucky" "gdy666/lucky:v2" \
    "${app_root}/lucky/conf" "-" "-" -- \
    --network host \
    -v "${app_root}/lucky/conf:/app/conf" \
    -v /var/run/docker.sock:/var/run/docker.sock || return 1

  echo "正在等待 Lucky 初始化..."
  for i in 1 2 3 4 5 6 7 8 9 10; do
    running="$(docker inspect -f '{{.State.Running}}' lucky 2>/dev/null || true)"
    if [[ "$running" == "true" ]]; then
      break
    fi
    if ((i < 10)); then
      sleep 1
    fi
  done
  if [[ "$running" != "true" ]]; then
    echo "Lucky 容器未能正常启动。" >&2
    return 1
  fi
  docker exec lucky /app/lucky -rSetHttpAdminPort "${app_port}" || return 1
  open_port "${app_port}" || true
}

luopo_app_marketplace_lucky_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "gdy666/lucky:v2" \
    luopo_app_marketplace_lucky_install \
    "$app_port"
}

luopo_app_marketplace_lucky_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "lucky" "${app_root}/lucky" \
    "gdy666/lucky:v2"
}

luopo_app_marketplace_lucky_post_install() {
  echo "默认账号密码: 666"
}

luopo_app_marketplace_lucky_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "31" \
    "Lucky大内网穿透工具" \
    "lucky" \
    "gdy666/lucky:v2" \
    "8112" \
    "大内网穿透及端口转发管理工具，支持 DDNS、反向代理、WOL 等功能。" \
    "官网介绍: https://github.com/gdy666/lucky" \
    "luopo_app_marketplace_lucky_install" \
    "luopo_app_marketplace_lucky_update" \
    "luopo_app_marketplace_lucky_uninstall" \
    "luopo_app_marketplace_lucky_post_install"
}

luopo_app_marketplace_allinssl_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "allinssl" "allinssl/allinssl:latest" \
    "${app_root}/allinssl/data" "-" "-" -- \
    -p "${app_port}:8888" \
    -v "${app_root}/allinssl/data:/www/allinssl/data" \
    -e ALLINSSL_USER=allinssl \
    -e ALLINSSL_PWD=allinssldocker \
    -e ALLINSSL_URL=allinssl
}

luopo_app_marketplace_allinssl_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "allinssl/allinssl:latest" \
    luopo_app_marketplace_allinssl_install \
    "$app_port"
}

luopo_app_marketplace_allinssl_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "allinssl" "${app_root}/allinssl" \
    "allinssl/allinssl:latest"
}

luopo_app_marketplace_allinssl_post_install() {
  echo "安全入口: /allinssl"
  echo "用户名: allinssl"
  echo "密码: allinssldocker"
}

luopo_app_marketplace_allinssl_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "29" \
    "AllinSSL证书管理平台" \
    "allinssl" \
    "allinssl/allinssl:latest" \
    "8068" \
    "开源免费的 SSL 证书自动化管理平台。" \
    "官网介绍: https://allinssl.com" \
    "luopo_app_marketplace_allinssl_install" \
    "luopo_app_marketplace_allinssl_update" \
    "luopo_app_marketplace_allinssl_uninstall" \
    "luopo_app_marketplace_allinssl_post_install"
}

luopo_app_marketplace_rustdesk_hbbs_install() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "hbbs" "rustdesk/rustdesk-server" \
    "${app_root}/hbbs/data" "-" "-" -- \
    --network host \
    -v "${app_root}/hbbs/data:/root" \
    -- \
    hbbs
}

luopo_app_marketplace_rustdesk_hbbs_update() {
  luopo_app_marketplace_native_update_container \
    "rustdesk/rustdesk-server" \
    luopo_app_marketplace_rustdesk_hbbs_install
}

luopo_app_marketplace_rustdesk_hbbs_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  if command -v docker >/dev/null 2>&1 && docker inspect --type container hbbr >/dev/null 2>&1; then
    luopo_app_driver_container_uninstall "hbbs" "${app_root}/hbbs"
  else
    luopo_app_driver_container_uninstall "hbbs" "${app_root}/hbbs" "rustdesk/rustdesk-server"
  fi
}

luopo_app_marketplace_rustdesk_hbbs_post_install() {
  echo "RustDesk 服务端日志:"
  docker logs hbbs 2>/dev/null || true
}

luopo_app_marketplace_rustdesk_hbbs_menu() {
  local choice state app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_marketplace_bootstrap || return 1
  while true; do
    clear
    state="$(luopo_app_marketplace_native_app_state "hbbs")"
    ui_frame_line
    echo "RustDesk远程桌面服务端 ${state}"
    ui_frame_line
    echo "RustDesk ID 注册服务器，建议与中继端配套使用。"
    echo "官网介绍: https://github.com/rustdesk/rustdesk-server"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "服务管理" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "更新" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看公钥" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "查看容器状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "查看服务日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "卸载" "${gl_bai:-}"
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
        if ! docker pull rustdesk/rustdesk-server; then
          echo "RustDesk 服务端镜像下载失败。"
        elif luopo_app_marketplace_rustdesk_hbbs_install; then
          luopo_app_marketplace_native_add_app_id "24" || echo "状态记录保存失败。"
          luopo_app_marketplace_rustdesk_hbbs_post_install
        else
          echo "RustDesk 服务端安装失败，未写入安装记录。"
        fi
        ;;
      2)
        if ! luopo_app_marketplace_native_install_docker_runtime; then
          break_end
          continue
        fi
        if luopo_app_marketplace_rustdesk_hbbs_update; then
          luopo_app_marketplace_native_add_app_id "24" || echo "状态记录保存失败。"
        else
          echo "RustDesk 服务端更新失败，原有容器已保留。"
        fi
        ;;
      3)
        if [[ -f "${app_root}/hbbs/data/id_ed25519.pub" ]]; then
          cat "${app_root}/hbbs/data/id_ed25519.pub"
        else
          echo "未找到 RustDesk 公钥文件。"
        fi
        ;;
      4)
        docker ps -a --filter name=hbbs --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
        ;;
      5)
        docker logs --tail 80 hbbs 2>/dev/null || echo "未检测到 hbbs 容器。"
        ;;
      6)
        if luopo_app_marketplace_rustdesk_hbbs_uninstall; then
          luopo_app_marketplace_native_remove_app_id "24" || echo "状态记录清理失败。"
        else
          echo "RustDesk 服务端卸载失败，保留安装记录。"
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

luopo_app_marketplace_rustdesk_hbbr_install() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "hbbr" "rustdesk/rustdesk-server" \
    "${app_root}/hbbr/data" "-" "-" -- \
    --network host \
    -v "${app_root}/hbbr/data:/root" \
    -- \
    hbbr
}

luopo_app_marketplace_rustdesk_hbbr_update() {
  luopo_app_marketplace_native_update_container \
    "rustdesk/rustdesk-server" \
    luopo_app_marketplace_rustdesk_hbbr_install
}

luopo_app_marketplace_rustdesk_hbbr_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  if command -v docker >/dev/null 2>&1 && docker inspect --type container hbbs >/dev/null 2>&1; then
    luopo_app_driver_container_uninstall "hbbr" "${app_root}/hbbr"
  else
    luopo_app_driver_container_uninstall "hbbr" "${app_root}/hbbr" "rustdesk/rustdesk-server"
  fi
}

luopo_app_marketplace_rustdesk_hbbr_menu() {
  local choice state
  luopo_app_marketplace_bootstrap || return 1
  while true; do
    clear
    state="$(luopo_app_marketplace_native_app_state "hbbr")"
    ui_frame_line
    echo "RustDesk远程桌面中继端 ${state}"
    ui_frame_line
    echo "RustDesk 中继服务器，用于改善远程桌面连接质量。"
    echo "官网介绍: https://github.com/rustdesk/rustdesk-server"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "服务管理" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "更新" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看容器状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "查看服务日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "卸载" "${gl_bai:-}"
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
        if ! docker pull rustdesk/rustdesk-server; then
          echo "RustDesk 中继端镜像下载失败。"
        elif luopo_app_marketplace_rustdesk_hbbr_install; then
          luopo_app_marketplace_native_add_app_id "25" || echo "状态记录保存失败。"
        else
          echo "RustDesk 中继端安装失败，未写入安装记录。"
        fi
        ;;
      2)
        if ! luopo_app_marketplace_native_install_docker_runtime; then
          break_end
          continue
        fi
        if luopo_app_marketplace_rustdesk_hbbr_update; then
          luopo_app_marketplace_native_add_app_id "25" || echo "状态记录保存失败。"
        else
          echo "RustDesk 中继端更新失败，原有容器已保留。"
        fi
        ;;
      3)
        docker ps -a --filter name=hbbr --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
        ;;
      4)
        docker logs --tail 80 hbbr 2>/dev/null || echo "未检测到 hbbr 容器。"
        ;;
      5)
        if luopo_app_marketplace_rustdesk_hbbr_uninstall; then
          luopo_app_marketplace_native_remove_app_id "25" || echo "状态记录清理失败。"
        else
          echo "RustDesk 中继端卸载失败，保留安装记录。"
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
