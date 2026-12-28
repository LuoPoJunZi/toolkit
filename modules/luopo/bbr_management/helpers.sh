#!/usr/bin/env bash
set -euo pipefail

luopo_bbr_bootstrap() {
  return 0
}

luopo_bbr_finish() {
  break_end
}

luopo_bbr_invalid_choice() {
  echo "无效的输入!"
  press_enter
}

luopo_bbr_current_algorithms() {
  local congestion_algorithm queue_algorithm
  congestion_algorithm="$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo unknown)"
  queue_algorithm="$(sysctl -n net.core.default_qdisc 2>/dev/null || echo unknown)"
  echo "$congestion_algorithm $queue_algorithm"
}

luopo_bbr_detect_x86_64_level() {
  local cpuinfo_file="${1:-/proc/cpuinfo}"
  if [[ ! -r "$cpuinfo_file" ]]; then
    echo 1
    return 0
  fi

  awk '
    /^flags[[:space:]]*:/ {
      for (i = 2; i <= NF; i++) {
        f[$i] = 1
      }
      found = 1
      exit
    }
    END {
      if (!found) { print 1; exit }
      v2 = (f["cx16"] && f["lahf_lm"] && f["popcnt"] && f["sse4_1"] && f["sse4_2"] && f["ssse3"])
      v3 = (v2 && f["avx"] && f["avx2"] && f["bmi1"] && f["bmi2"] && f["f16c"] && f["fma"] && f["movbe"] && f["xsave"] && (f["abm"] || f["lzcnt"]))
      if (v3) print 3
      else if (v2) print 2
      else print 1
    }
  ' "$cpuinfo_file"
}

luopo_bbr_xanmod_status() {
  local kernel_ver
  kernel_ver="$(uname -r 2>/dev/null || echo unknown)"
  if [[ "$kernel_ver" == *xanmod* ]]; then
    echo "XanMod 运行中 (${kernel_ver})"
    return 0
  fi
  if command -v dpkg-query >/dev/null 2>&1 && dpkg-query -W -f='${Status}\n' 'linux-xanmod*' 2>/dev/null | grep -q 'install ok installed'; then
    echo "XanMod 已安装，待重启生效 (当前: ${kernel_ver})"
    return 0
  fi
  echo "未安装 XanMod (${kernel_ver})"
}

luopo_bbr_run_external_suite() {
  local tmp_dir url downloaded=0

  clear
  send_stats "bbr管理"
  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    if ! install curl; then
      echo "缺少下载工具 curl/wget，无法启动 BBR 管理脚本。" >&2
      luopo_bbr_finish
      return 1
    fi
  fi

  tmp_dir="$(mktemp -d)" || return 1
  url="${gh_proxy:-}raw.githubusercontent.com/ylx2016/Linux-NetSpeed/master/tcpx.sh"

  if command -v curl >/dev/null 2>&1; then
    if curl -fsSL --connect-timeout 10 "$url" -o "$tmp_dir/tcpx.sh"; then
      downloaded=1
    fi
  fi
  if ((downloaded == 0)) && command -v wget >/dev/null 2>&1; then
    if wget -qO "$tmp_dir/tcpx.sh" "$url"; then
      downloaded=1
    fi
  fi

  if ((downloaded == 0)) || [[ ! -s "$tmp_dir/tcpx.sh" ]]; then
    rm -rf -- "$tmp_dir"
    echo "BBR 管理脚本下载失败: $url" >&2
    luopo_bbr_finish
    return 1
  fi

  chmod +x "$tmp_dir/tcpx.sh"
  (
    cd "$tmp_dir" || exit 1
    bash "$tmp_dir/tcpx.sh"
  ) || true
  rm -rf -- "$tmp_dir"
  return 0
}
