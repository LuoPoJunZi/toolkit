#!/usr/bin/env bash
set -euo pipefail

# Panel and operations applications.

luopo_app_marketplace_portainer_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "portainer" "portainer/portainer-ce:lts" "${app_root}/portainer" "-" "-" -- \
    -p "${app_port}:9000" \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "${app_root}/portainer:/data" \
    --http-enabled
}

luopo_app_marketplace_portainer_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "portainer/portainer-ce:lts" \
    luopo_app_marketplace_portainer_install \
    "$app_port"
}

luopo_app_marketplace_portainer_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "portainer" "${app_root}/portainer" \
    "portainer/portainer-ce:lts" "portainer/portainer"
}

luopo_app_marketplace_portainer_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "6" \
    "portainer容器管理面板" \
    "portainer" \
    "portainer/portainer-ce:lts" \
    "8020" \
    "portainer 是一个轻量级的 Docker 容器管理面板" \
    "官网介绍: https://www.portainer.io/" \
    "luopo_app_marketplace_portainer_install" \
    "luopo_app_marketplace_portainer_update" \
    "luopo_app_marketplace_portainer_uninstall"
}

luopo_app_marketplace_npm_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "npm" "jc21/nginx-proxy-manager:latest" \
    "${app_root}/npm/data;${app_root}/npm/letsencrypt" "-" \
    "80|HTTP 80 端口冲突（可能与 Nginx/Caddy/LDNMP 冲突）;443|HTTPS 443 端口冲突（可能与 Nginx/Caddy/LDNMP 冲突）" -- \
    -p "${app_port}:81" \
    -p 80:80 \
    -p 443:443 \
    -v "${app_root}/npm/data:/data" \
    -v "${app_root}/npm/letsencrypt:/etc/letsencrypt"
}

luopo_app_marketplace_npm_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "jc21/nginx-proxy-manager:latest" \
    luopo_app_marketplace_npm_install \
    "$app_port"
}

luopo_app_marketplace_npm_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "npm" "${app_root}/npm" \
    "jc21/nginx-proxy-manager:latest"
}

luopo_app_marketplace_npm_post_install() {
  echo "初始用户名: admin@example.com"
  echo "初始密码: changeme"
}

luopo_app_marketplace_npm_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "2" \
    "NginxProxyManager可视化面板" \
    "npm" \
    "jc21/nginx-proxy-manager:latest" \
    "81" \
    "可视化反向代理与证书管理面板。" \
    "官网介绍: https://nginxproxymanager.com/" \
    "luopo_app_marketplace_npm_install" \
    "luopo_app_marketplace_npm_update" \
    "luopo_app_marketplace_npm_uninstall" \
    "luopo_app_marketplace_npm_post_install"
}

luopo_app_marketplace_qinglong_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "qinglong" "whyour/qinglong:latest" \
    "${app_root}/qinglong/data" "-" "-" -- \
    --hostname qinglong \
    -v "${app_root}/qinglong/data:/ql/data" \
    -p "${app_port}:5700"
}

luopo_app_marketplace_qinglong_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "whyour/qinglong:latest" \
    luopo_app_marketplace_qinglong_install \
    "$app_port"
}

luopo_app_marketplace_qinglong_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "qinglong" "${app_root}/qinglong" \
    "whyour/qinglong:latest"
}

luopo_app_marketplace_qinglong_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "4" \
    "青龙面板定时任务管理平台" \
    "qinglong" \
    "whyour/qinglong:latest" \
    "5700" \
    "青龙面板是常用的定时任务管理平台。" \
    "官网介绍: https://github.com/whyour/qinglong" \
    "luopo_app_marketplace_qinglong_install" \
    "luopo_app_marketplace_qinglong_update" \
    "luopo_app_marketplace_qinglong_uninstall"
}

luopo_app_marketplace_vscode_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "vscode-web" "codercom/code-server" \
    "${app_root}/vscode-web" "-" "-" -- \
    -p "${app_port}:8080" \
    -v "${app_root}/vscode-web:/home/coder/.local/share/code-server"
}

luopo_app_marketplace_vscode_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "codercom/code-server" \
    luopo_app_marketplace_vscode_install \
    "$app_port"
}

luopo_app_marketplace_vscode_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "vscode-web" "${app_root}/vscode-web" \
    "codercom/code-server"
}

luopo_app_marketplace_vscode_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "8" \
    "VScode网页版" \
    "vscode-web" \
    "codercom/code-server" \
    "8021" \
    "强大的在线代码编辑工具。" \
    "官网介绍: https://github.com/coder/code-server" \
    "luopo_app_marketplace_vscode_install" \
    "luopo_app_marketplace_vscode_update" \
    "luopo_app_marketplace_vscode_uninstall"
}

luopo_app_marketplace_dockge_install() {
  local app_port="$1"
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_install "dockge" "louislam/dockge" \
    "${app_root}/dockge/data;${app_root}/dockge/stacks" "-" "-" -- \
    -p "${app_port}:5001" \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "${app_root}/dockge/data:/app/data" \
    -v "${app_root}/dockge/stacks:${app_root}/dockge/stacks" \
    -e "DOCKGE_STACKS_DIR=${app_root}/dockge/stacks"
}

luopo_app_marketplace_dockge_update() {
  local app_port="$1"
  luopo_app_marketplace_native_update_container \
    "louislam/dockge" \
    luopo_app_marketplace_dockge_install \
    "$app_port"
}

luopo_app_marketplace_dockge_uninstall() {
  local app_root
  app_root="$(luopo_app_data_root)"
  luopo_app_driver_container_uninstall "dockge" "${app_root}/dockge" \
    "louislam/dockge"
}

luopo_app_marketplace_dockge_menu() {
  luopo_app_marketplace_native_docker_app_menu \
    "7" \
    "Dockge容器堆栈管理面板" \
    "dockge" \
    "louislam/dockge" \
    "8027" \
    "可视化 docker-compose 容器堆栈管理面板。" \
    "官网介绍: https://github.com/louislam/dockge" \
    "luopo_app_marketplace_dockge_install" \
    "luopo_app_marketplace_dockge_update" \
    "luopo_app_marketplace_dockge_uninstall"
}

luopo_app_marketplace_onepanel_state() {
  if command -v 1pctl >/dev/null 2>&1; then
    echo "已安装"
  else
    echo "未安装"
  fi
}

luopo_app_marketplace_onepanel_menu() {
  local choice state
  luopo_app_marketplace_bootstrap || return 1
  while true; do
    clear
    state="$(luopo_app_marketplace_onepanel_state)"
    ui_frame_line
    echo "1Panel新一代管理面板 ${state}"
    ui_frame_line
    echo "现代化 Linux 服务器运维管理面板。"
    echo "官网介绍: https://github.com/1Panel-dev/1Panel"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "面板操作" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装/更新" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "查看面板信息" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "修改面板密码" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "查看服务状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "查看服务日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "卸载" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0

    case "$choice" in
      1)
        if ! luopo_install_package bash curl; then
          echo "依赖安装失败，已取消 1Panel 安装。"
        elif luopo_app_download_and_run_script "https://resource.fit2cloud.com/1panel/package/v2/quick_start.sh"; then
          luopo_app_marketplace_native_add_app_id "1" || echo "状态记录保存失败。"
        else
          echo "1Panel 安装/更新失败，未写入安装记录。"
        fi
        ;;
      2)
        if command -v 1pctl >/dev/null 2>&1; then
          1pctl user-info
        else
          echo "未检测到 1Panel，请先安装。"
        fi
        ;;
      3)
        if command -v 1pctl >/dev/null 2>&1; then
          1pctl update password
        else
          echo "未检测到 1Panel。"
        fi
        ;;
      4)
        systemctl status 1panel --no-pager -l 2>/dev/null \
          || systemctl status 1panel.service --no-pager -l 2>/dev/null \
          || echo "未检测到 1Panel systemd 服务。"
        ;;
      5)
        journalctl -u 1panel -n 80 --no-pager 2>/dev/null \
          || journalctl -u 1panel.service -n 80 --no-pager 2>/dev/null \
          || echo "未检测到 1Panel 日志。"
        ;;
      6)
        if command -v 1pctl >/dev/null 2>&1; then
          if luopo_app_marketplace_confirm_uninstall "1Panel" \
            && { 1pctl uninstall || ! command -v 1pctl >/dev/null 2>&1; }; then
            luopo_app_marketplace_native_remove_app_id "1" || echo "状态记录清理失败。"
          else
            echo "1Panel 卸载已取消或失败，保留安装记录。"
          fi
        else
          echo "未检测到 1Panel，未执行卸载。"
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

luopo_app_marketplace_nezha_install() {
  luopo_install_package curl unzip jq || return 1
  luopo_app_download_and_run_script "${gh_proxy:-}raw.githubusercontent.com/nezhahq/scripts/refs/heads/main/install.sh"
}

luopo_app_marketplace_nezha_refresh_record() {
  if docker inspect --type container nezha-dashboard >/dev/null 2>&1; then
    luopo_app_marketplace_native_add_app_id "3" || return 1
  else
    luopo_app_marketplace_native_remove_app_id "3" || return 1
  fi
}

luopo_app_marketplace_nezha_menu() {
  local choice state
  luopo_app_marketplace_bootstrap || return 1
  while true; do
    clear
    state="$(luopo_app_marketplace_native_app_state "nezha-dashboard")"
    ui_frame_line
    echo "哪吒探针VPS监控面板 ${state}"
    ui_frame_line
    echo "轻量服务器监控面板，支持多节点状态、告警与流量监控。"
    echo "官网介绍: https://github.com/nezhahq/nezha"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "探针管理" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "运行官方安装/管理脚本" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "查看容器状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "查看 Dashboard 日志" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "查看 Agent 日志" "${gl_bai:-}"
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
        if luopo_app_marketplace_nezha_install; then
          luopo_app_marketplace_nezha_refresh_record || echo "状态记录更新失败。"
        else
          echo "哪吒探针脚本执行失败。"
        fi
        ;;
      2)
        docker ps -a --filter name=nezha --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
        ;;
      3)
        docker logs --tail 80 nezha-dashboard 2>/dev/null || echo "未检测到 nezha-dashboard 容器。"
        ;;
      4)
        docker logs --tail 80 nezha-agent 2>/dev/null || echo "未检测到 nezha-agent 容器。"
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

luopo_app_marketplace_safeline_install() {
  luopo_app_download_and_run_script "https://waf-ce.chaitin.cn/release/latest/setup.sh" || return 1
  docker exec safeline-mgt resetadmin || true
}

luopo_app_marketplace_safeline_update() {
  luopo_app_download_and_run_script "https://waf-ce.chaitin.cn/release/latest/upgrade.sh"
}

luopo_app_marketplace_safeline_uninstall() {
  luopo_app_driver_compose_down "/data/safeline" "safeline" "/data/safeline"
}

luopo_app_marketplace_safeline_post_install() {
  echo "如需重置管理员密码，可进入容器后执行: docker exec safeline-mgt resetadmin"
}

luopo_app_marketplace_safeline_menu() {
  local choice state
  luopo_app_marketplace_bootstrap || return 1
  while true; do
    clear
    state="$(luopo_app_marketplace_native_app_state "safeline-mgt")"
    ui_frame_line
    echo "雷池WAF防火墙面板 ${state}"
    ui_frame_line
    echo "雷池 SafeLine 社区版 Web 应用防火墙。"
    echo "官网介绍: https://github.com/chaitin/SafeLine"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "防火墙管理" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "更新" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "重置管理员密码" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "查看容器状态" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "查看管理日志" "${gl_bai:-}"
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
        if luopo_app_marketplace_safeline_install; then
          luopo_app_marketplace_native_add_app_id "5" || echo "状态记录保存失败。"
          luopo_app_marketplace_safeline_post_install
        else
          echo "雷池 WAF 安装失败，未写入安装记录。"
        fi
        ;;
      2)
        if ! luopo_app_marketplace_native_install_docker_runtime; then
          break_end
          continue
        fi
        if luopo_app_marketplace_safeline_update; then
          luopo_app_marketplace_native_add_app_id "5" || echo "状态记录保存失败。"
        else
          echo "雷池 WAF 更新失败，请检查网络和官方升级脚本。"
        fi
        ;;
      3)
        docker exec safeline-mgt resetadmin 2>/dev/null || echo "未检测到 safeline-mgt 容器。"
        ;;
      4)
        docker ps -a --filter name=safeline --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
        ;;
      5)
        docker logs --tail 80 safeline-mgt 2>/dev/null || echo "未检测到 safeline-mgt 容器。"
        ;;
      6)
        if luopo_app_marketplace_safeline_uninstall; then
          luopo_app_marketplace_native_remove_app_id "5" || echo "状态记录清理失败。"
        else
          echo "雷池 WAF 卸载失败，保留安装记录。"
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
