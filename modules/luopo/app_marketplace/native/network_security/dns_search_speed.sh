#!/usr/bin/env bash
set -euo pipefail

# DNS, search, speed-test, ad-blocking, and IP toolbox applications.

luopo_app_marketplace_ddns_go_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "ddns-go" "jeessy/ddns-go" \
    "${app_root}/ddns-go" "-" "-" -- \
    -p "${app_port}:9876" \
    -v "${app_root}/ddns-go:/root"
}

luopo_app_marketplace_ddns_go_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "jeessy/ddns-go" \
    luopo_app_marketplace_ddns_go_install \
    "$app_port"
}

luopo_app_marketplace_ddns_go_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "ddns-go" "${app_root}/ddns-go" \
    "jeessy/ddns-go"
}

luopo_app_marketplace_ddns_go_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "28" \
    "ddns-go动态DNS管理工具" \
    "ddns-go" \
    "jeessy/ddns-go" \
    "8067" \
    "自动将公网 IP（IPv4/IPv6）实时更新到各大 DNS 服务商，实现动态域名解析。" \
    "官网介绍: https://github.com/jeessy2/ddns-go" \
    "luopo_app_marketplace_ddns_go_install" \
    "luopo_app_marketplace_ddns_go_update" \
    "luopo_app_marketplace_ddns_go_uninstall"
}

luopo_app_marketplace_searxng_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "searxng" "searxng/searxng" \
    "${app_root}/searxng" "-" "-" -- \
    -p "${app_port}:8080" \
    -v "${app_root}/searxng:/etc/searxng"
}

luopo_app_marketplace_searxng_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "searxng/searxng" \
    luopo_app_marketplace_searxng_install \
    "$app_port"
}

luopo_app_marketplace_searxng_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "searxng" "${app_root}/searxng" \
    "searxng/searxng"
}

luopo_app_marketplace_searxng_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "22" \
    "searxng聚合搜索站" \
    "searxng" \
    "searxng/searxng" \
    "8029" \
    "searxng 是一个私有、注重隐私的聚合搜索引擎。" \
    "官网介绍: https://docs.searxng.org/" \
    "luopo_app_marketplace_searxng_install" \
    "luopo_app_marketplace_searxng_update" \
    "luopo_app_marketplace_searxng_uninstall"
}

luopo_app_marketplace_librespeed_install() {
  local app_port="$1"
  luopo_app_driver_container_install "speedtest" "ghcr.io/librespeed/speedtest" "-" "-" "-" -- \
    -p "${app_port}:8080"
}

luopo_app_marketplace_librespeed_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "ghcr.io/librespeed/speedtest" \
    luopo_app_marketplace_librespeed_install \
    "$app_port"
}

luopo_app_marketplace_librespeed_uninstall() {
  luopo_app_driver_container_uninstall "speedtest" "-" \
    "ghcr.io/librespeed/speedtest"
}

luopo_app_marketplace_librespeed_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "69" \
    "LibreSpeed测速工具" \
    "speedtest" \
    "ghcr.io/librespeed/speedtest" \
    "8028" \
    "LibreSpeed 是用 JavaScript 实现的轻量级测速工具，即开即用。" \
    "官网介绍: https://github.com/librespeed/speedtest" \
    "luopo_app_marketplace_librespeed_install" \
    "luopo_app_marketplace_librespeed_update" \
    "luopo_app_marketplace_librespeed_uninstall"
}

luopo_app_marketplace_adguardhome_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "adguardhome" "adguard/adguardhome" \
    "${app_root}/adguardhome/work;${app_root}/adguardhome/conf" "-" \
    "53|DNS 53 端口冲突（可能被 systemd-resolved 占用，请停用 DNSStubListener 或释放端口后重试）" -- \
    -v "${app_root}/adguardhome/work:/opt/adguardhome/work" \
    -v "${app_root}/adguardhome/conf:/opt/adguardhome/conf" \
    -p 53:53/tcp \
    -p 53:53/udp \
    -p "${app_port}:3000/tcp"
}

luopo_app_marketplace_adguardhome_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "adguard/adguardhome" \
    luopo_app_marketplace_adguardhome_install \
    "$app_port"
}

luopo_app_marketplace_adguardhome_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "adguardhome" "${app_root}/adguardhome" \
    "adguard/adguardhome"
}

luopo_app_marketplace_adguardhome_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "21" \
    "AdGuardHome去广告软件" \
    "adguardhome" \
    "adguard/adguardhome" \
    "8017" \
    "网络级广告拦截与 DNS 管理工具。" \
    "官网介绍: https://github.com/AdguardTeam/AdGuardHome" \
    "luopo_app_marketplace_adguardhome_install" \
    "luopo_app_marketplace_adguardhome_update" \
    "luopo_app_marketplace_adguardhome_uninstall"
}

luopo_app_marketplace_myip_install() {
  local app_port="$1"
  luopo_app_driver_container_install "myip" "jason5ng32/myip:latest" "-" "-" "-" -- \
    -p "${app_port}:18966"
}

luopo_app_marketplace_myip_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "jason5ng32/myip:latest" \
    luopo_app_marketplace_myip_install \
    "$app_port"
}

luopo_app_marketplace_myip_uninstall() {
  luopo_app_driver_container_uninstall "myip" "-" \
    "jason5ng32/myip:latest"
}

luopo_app_marketplace_myip_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "23" \
    "MyIP工具箱" \
    "myip" \
    "jason5ng32/myip:latest" \
    "8037" \
    "多功能 IP 工具箱，可查看 IP 信息与网络连通性。" \
    "官网介绍: https://github.com/jason5ng32/MyIP" \
    "luopo_app_marketplace_myip_install" \
    "luopo_app_marketplace_myip_update" \
    "luopo_app_marketplace_myip_uninstall"
}
