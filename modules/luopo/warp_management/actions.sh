#!/usr/bin/env bash
set -euo pipefail

luopo_warp_launch_menu() {
  local script_path status=0

  clear
  send_stats "warp管理"
  if ! luopo_install_package wget; then
    echo "缺少 wget，无法下载 WARP 管理脚本。" >&2
    press_enter
    return 1
  fi
  script_path="$(mktemp)" || return 1

  if ! wget -qO "$script_path" https://gitlab.com/fscarmen/warp/-/raw/main/menu.sh; then
    echo "WARP 管理脚本下载失败。" >&2
    rm -f -- "$script_path"
    press_enter
    return 1
  fi

  bash "$script_path" || status=$?
  rm -f -- "$script_path"
  return "$status"
}

luopo_warp_status() {
  echo "WARP 状态信息"
  echo "----------------------------------------"
  if command -v warp-cli >/dev/null 2>&1; then
    warp-cli status || true
  else
    echo "未检测到 warp-cli。"
  fi

  if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files 2>/dev/null | grep -q '^warp-svc'; then
    echo
    systemctl --no-pager --full status warp-svc 2>/dev/null | sed -n '1,12p' || true
  fi
}

luopo_warp_ip_info() {
  echo "当前 IP 与出口信息"
  echo "----------------------------------------"
  if command -v curl >/dev/null 2>&1; then
    echo "IPv4: $(curl -4 -fsSL --max-time 8 https://ip.sb 2>/dev/null || echo N/A)"
    echo "IPv6: $(curl -6 -fsSL --max-time 8 https://ip.sb 2>/dev/null || echo N/A)"
    echo
    curl -fsSL --max-time 10 https://ipinfo.io 2>/dev/null || true
  else
    echo "缺少 curl，无法查询公网 IP。"
  fi
}

luopo_warp_connectivity_test() {
  echo "IPv4 / IPv6 连通性检测"
  echo "----------------------------------------"
  if command -v ping >/dev/null 2>&1; then
    ping -4 -c 3 1.1.1.1 || true
    echo
    ping -6 -c 3 2606:4700:4700::1111 || true
  else
    echo "缺少 ping，无法检测连通性。"
  fi
}

luopo_warp_install_or_update() {
  echo "将打开 WARP 官方管理脚本，请在脚本内选择安装或更新。"
  luopo_warp_launch_menu
}

luopo_warp_uninstall() {
  echo "将打开 WARP 官方管理脚本，请在脚本内选择卸载。"
  luopo_warp_launch_menu
}

luopo_warp_start() {
  if command -v warp-cli >/dev/null 2>&1; then
    warp-cli connect || true
  elif command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files 2>/dev/null | grep -q '^warp-svc'; then
    systemctl start warp-svc || true
  else
    echo "未检测到本机 WARP 服务，请先使用官方管理脚本安装。"
  fi
}

luopo_warp_stop() {
  if command -v warp-cli >/dev/null 2>&1; then
    warp-cli disconnect || true
  elif command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files 2>/dev/null | grep -q '^warp-svc'; then
    systemctl stop warp-svc || true
  else
    echo "未检测到本机 WARP 服务。"
  fi
}

luopo_warp_restart() {
  if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files 2>/dev/null | grep -q '^warp-svc'; then
    systemctl restart warp-svc || true
  elif command -v warp-cli >/dev/null 2>&1; then
    warp-cli disconnect || true
    sleep 2
    warp-cli connect || true
  else
    echo "未检测到本机 WARP 服务。"
  fi
}

luopo_warp_mode_menu() {
  local choice=""

  if ! command -v warp-cli >/dev/null 2>&1; then
    echo "未检测到 warp-cli，无法直接切换模式。"
    echo "你可以打开官方管理脚本进行模式切换。"
    press_enter
    return 0
  fi

  while true; do
    clear
    ui_frame_line
    echo "切换 WARP 模式"
    ui_frame_line
    menu_item "1" "warp"
    menu_item "2" "doh"
    menu_item "3" "proxy"
    ui_sep_line "${gl_kjlan:-}"
    menu_item "0" "返回上级菜单"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0
    case "$choice" in
      1)
        warp-cli mode warp || true
        press_enter
        return 0
        ;;
      2)
        warp-cli mode doh || true
        press_enter
        return 0
        ;;
      3)
        warp-cli mode proxy || true
        press_enter
        return 0
        ;;
      0)
        return 0
        ;;
      *)
        echo "无效的输入!"
        press_enter
        ;;
    esac
  done
}

luopo_warp_dispatch_choice() {
  local choice="$1"
  local row number handler pause_mode

  if [[ "$choice" == "0" ]]; then
    return 1
  fi

  for row in "${LUOPO_WARP_ITEMS[@]}"; do
    case "$row" in
      --- | '##|'*)
        continue
        ;;
      *)
        IFS='|' read -r number _ handler pause_mode <<<"$row"
        if [[ "$number" == "$choice" ]]; then
          if ! "$handler"; then
            echo "WARP 操作执行失败，请查看上方输出。"
          fi
          if [[ "$pause_mode" == "pause" ]]; then
            press_enter
          fi
          return 0
        fi
        ;;
    esac
  done

  echo "无效的输入!"
  press_enter
  return 0
}
