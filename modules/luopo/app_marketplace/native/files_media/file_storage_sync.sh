#!/usr/bin/env bash
set -euo pipefail

# File manager, object-list, static-file, and sync applications.

luopo_app_marketplace_filebrowser_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "filebrowser" "hurlenko/filebrowser" \
    "${app_root}/filebrowser/data;${app_root}/filebrowser/config" "-" "-" -- \
    -p "${app_port}:8080" \
    -v "${app_root}/filebrowser/data:/data" \
    -v "${app_root}/filebrowser/config:/config" \
    -e FB_BASEURL=/filebrowser
}

luopo_app_marketplace_filebrowser_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "hurlenko/filebrowser" \
    luopo_app_marketplace_filebrowser_install \
    "$app_port"
}

luopo_app_marketplace_filebrowser_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "filebrowser" "${app_root}/filebrowser" \
    "hurlenko/filebrowser"
}

luopo_app_marketplace_filebrowser_post_install() {
  echo "查看日志命令: docker logs filebrowser"
}

luopo_app_marketplace_filebrowser_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "13" \
    "FileBrowser文件管理器" \
    "filebrowser" \
    "hurlenko/filebrowser" \
    "8092" \
    "基于 Web 的文件管理器，适合做轻量文件浏览与管理。" \
    "官网介绍: https://filebrowser.org/" \
    "luopo_app_marketplace_filebrowser_install" \
    "luopo_app_marketplace_filebrowser_update" \
    "luopo_app_marketplace_filebrowser_uninstall" \
    "luopo_app_marketplace_filebrowser_post_install"
}

luopo_app_marketplace_zfile_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "zfile" "zhaojun1998/zfile:latest" \
    "${app_root}/zfile/db;${app_root}/zfile/logs;${app_root}/zfile/file;file:${app_root}/zfile/application.properties" "-" "-" -- \
    -p "${app_port}:8080" \
    -v "${app_root}/zfile/db:/root/.zfile-v4/db" \
    -v "${app_root}/zfile/logs:/root/.zfile-v4/logs" \
    -v "${app_root}/zfile/file:/data/file" \
    -v "${app_root}/zfile/application.properties:/root/.zfile-v4/application.properties"
}

luopo_app_marketplace_zfile_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "zhaojun1998/zfile:latest" \
    luopo_app_marketplace_zfile_install \
    "$app_port"
}

luopo_app_marketplace_zfile_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "zfile" "${app_root}/zfile" \
    "zhaojun1998/zfile:latest"
}

luopo_app_marketplace_zfile_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "18" \
    "ZFile在线网盘" \
    "zfile" \
    "zhaojun1998/zfile:latest" \
    "8109" \
    "ZFile 是适合个人或小团队的在线网盘程序。" \
    "官网介绍: https://github.com/zfile-dev/zfile" \
    "luopo_app_marketplace_zfile_install" \
    "luopo_app_marketplace_zfile_update" \
    "luopo_app_marketplace_zfile_uninstall"
}

luopo_app_marketplace_dufs_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "dufs" "sigoden/dufs" \
    "${app_root}/dufs" "-" "-" -- \
    -v "${app_root}/dufs:/data" \
    -p "${app_port}:5000" \
    -- \
    /data -A
}

luopo_app_marketplace_dufs_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "sigoden/dufs" \
    luopo_app_marketplace_dufs_install \
    "$app_port"
}

luopo_app_marketplace_dufs_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "dufs" "${app_root}/dufs" \
    "sigoden/dufs"
}

luopo_app_marketplace_dufs_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "14" \
    "Dufs极简静态文件服务器" \
    "dufs" \
    "sigoden/dufs" \
    "8093" \
    "极简静态文件服务器，支持文件上传和下载。" \
    "官网介绍: https://github.com/sigoden/dufs" \
    "luopo_app_marketplace_dufs_install" \
    "luopo_app_marketplace_dufs_update" \
    "luopo_app_marketplace_dufs_uninstall"
}

luopo_app_marketplace_syncthing_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "syncthing" "syncthing/syncthing:latest" \
    "${app_root}/syncthing" "-" "22000|Syncthing 同步端口冲突" -- \
    --hostname=my-syncthing \
    -p "${app_port}:8384" \
    -p 22000:22000/tcp \
    -p 22000:22000/udp \
    -p 21027:21027/udp \
    -v "${app_root}/syncthing:/var/syncthing"
}

luopo_app_marketplace_syncthing_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "syncthing/syncthing:latest" \
    luopo_app_marketplace_syncthing_install \
    "$app_port"
}

luopo_app_marketplace_syncthing_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "syncthing" "${app_root}/syncthing" \
    "syncthing/syncthing:latest"
}

luopo_app_marketplace_syncthing_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "15" \
    "Syncthing点对点文件同步工具" \
    "syncthing" \
    "syncthing/syncthing:latest" \
    "8100" \
    "开源点对点文件同步工具，完全去中心化。" \
    "官网介绍: https://github.com/syncthing/syncthing" \
    "luopo_app_marketplace_syncthing_install" \
    "luopo_app_marketplace_syncthing_update" \
    "luopo_app_marketplace_syncthing_uninstall"
}

luopo_app_marketplace_openlist_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "openlist" "openlistteam/openlist:latest-aria2" \
    "${app_root}/openlist" "777" "-" -- \
    -e PUID=0 \
    -e PGID=0 \
    -e UMASK=022 \
    -v "${app_root}/openlist:/opt/openlist/data" \
    -p "${app_port}:5244"
}

luopo_app_marketplace_openlist_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "openlistteam/openlist:latest-aria2" \
    luopo_app_marketplace_openlist_install \
    "$app_port"
}

luopo_app_marketplace_openlist_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "openlist" "${app_root}/openlist" \
    "openlistteam/openlist:latest-aria2"
}

luopo_app_marketplace_openlist_post_install() {
  echo "生成随机管理员密码命令: docker exec openlist ./openlist admin random"
}

luopo_app_marketplace_openlist_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "12" \
    "OpenList多存储文件列表程序" \
    "openlist" \
    "openlistteam/openlist:latest-aria2" \
    "5244" \
    "支持多种存储后端的文件列表与网盘程序。" \
    "官网介绍: https://github.com/OpenListTeam/OpenList" \
    "luopo_app_marketplace_openlist_install" \
    "luopo_app_marketplace_openlist_update" \
    "luopo_app_marketplace_openlist_uninstall" \
    "luopo_app_marketplace_openlist_post_install"
}
