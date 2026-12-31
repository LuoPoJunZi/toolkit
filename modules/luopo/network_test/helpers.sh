#!/usr/bin/env bash
set -euo pipefail

luopo_network_test_bootstrap() {
  return 0
}

luopo_network_test_finish() {
  break_end
}

luopo_network_test_run() {
  local stat_name="$1"
  shift

  clear
  send_stats "$stat_name"
  set +e
  "$@"
  set -e
  luopo_network_test_finish
  return 0
}

luopo_network_test_download_script() {
  local url="$1"
  local dest="$2"

  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    luopo_install_package curl || return 1
  fi

  if command -v curl >/dev/null 2>&1; then
    if curl -fsSL --connect-timeout 15 "$url" -o "$dest"; then
      [[ -s "$dest" ]] && return 0
    fi
  fi

  if command -v wget >/dev/null 2>&1; then
    if wget -qO "$dest" "$url"; then
      [[ -s "$dest" ]] && return 0
    fi
  fi

  return 1
}

luopo_network_test_run_remote() {
  local stat_name="$1"
  local url="$2"
  local shell_bin="${3:-bash}"
  shift 3 || true
  local tmp_dir script_file

  clear
  send_stats "$stat_name"
  tmp_dir="$(mktemp -d)" || return 1
  script_file="$tmp_dir/test_script.sh"

  if ! luopo_network_test_download_script "$url" "$script_file"; then
    rm -rf -- "$tmp_dir"
    echo "测试脚本下载失败: $url" >&2
    luopo_network_test_finish
    return 1
  fi

  chmod +x "$script_file"
  set +e
  (
    cd "$tmp_dir" || exit 1
    "$shell_bin" "$script_file" "$@"
  )
  set -e
  rm -rf -- "$tmp_dir"
  luopo_network_test_finish
  return 0
}

luopo_network_test_print_target_ip_reference() {
  cat <<'EOF'
可参考的IP列表
----------------------------------------
北京电信: 219.141.136.12
北京联通: 202.106.50.1
北京移动: 221.179.155.161
上海电信: 202.96.209.133
上海联通: 210.22.97.1
上海移动: 211.136.112.200
广州电信: 58.60.188.222
广州联通: 210.21.196.6
广州移动: 120.196.165.24
成都电信: 61.139.2.69
成都联通: 119.6.6.6
成都移动: 211.137.96.205
湖南电信: 36.111.200.100
湖南联通: 42.48.16.100
湖南移动: 39.134.254.6
----------------------------------------
EOF
}

luopo_network_test_invalid_choice() {
  echo "无效的输入!"
  press_enter
}
