#!/usr/bin/env bash
set -euo pipefail

luopo_sysinfo_sep() {
  echo "========================================"
}

luopo_sysinfo_head() {
  local title="$1"
  printf '%b---- %s ----%b\n' "${gl_kjlan:-}" "$title" "${gl_bai:-}"
}

luopo_sysinfo_row() {
  local key="$1"
  local value="${2:-N/A}"
  printf '%-12s : %s\n' "$key" "${value:-N/A}"
}

luopo_sysinfo_compact_dns() {
  local dns_raw="$1"
  local count item formatted=""
  local -a items=()

  if [[ -z "$dns_raw" || "$dns_raw" == "N/A" ]]; then
    echo "N/A"
    return
  fi

  read -r -a items <<<"$dns_raw"
  count="${#items[@]}"

  if ((count <= 2)); then
    for item in "${items[@]}"; do
      formatted+="${formatted:+, }$item"
    done
    printf '%s\n' "$formatted"
    return
  fi

  echo "${items[0]}, ${items[1]} (+$((count - 2)))"
}

luopo_sysinfo_format_uptime() {
  local raw="$1"
  raw="${raw#up }"
  if [[ "${LANG_CHOICE:-zh}" == "en" ]]; then
    echo "${raw:-N/A}"
    return
  fi
  raw="${raw//weeks/周}"
  raw="${raw//week/周}"
  raw="${raw//days/天}"
  raw="${raw//day/天}"
  raw="${raw//hours/小时}"
  raw="${raw//hour/小时}"
  raw="${raw//minutes/分钟}"
  raw="${raw//minute/分钟}"
  raw="${raw//seconds/秒}"
  raw="${raw//second/秒}"
  raw="${raw//, / }"
  echo "${raw:-N/A}"
}

luopo_sysinfo_space_slash() {
  local v="$1"
  echo "${v//\// / }"
}

luopo_sysinfo_human_bytes() {
  local bytes="${1:-0}"
  local normalized out

  normalized="$(awk -v b="$bytes" 'BEGIN { if (b == "" || b == "nan") print 0; else printf "%.0f", b + 0 }')"

  if command -v numfmt >/dev/null 2>&1; then
    out="$(numfmt --to=iec --suffix=B "$normalized" 2>/dev/null || true)"
    if [[ -n "$out" ]]; then
      echo "$out"
      return
    fi
  fi

  awk -v n="$normalized" 'BEGIN {
    split("B KiB MiB GiB TiB PiB", u, " ");
    i = 1;
    while (n >= 1024 && i < 6) { n = n / 1024; i++ }
    if (i == 1) printf "%.0f%s\n", n, u[i];
    else printf "%.2f%s\n", n, u[i];
  }'
}

luopo_sysinfo_os_pretty() {
  local os_file pretty
  if [[ -n "${LUOPO_OS_PRETTY:-}" ]]; then
    echo "$LUOPO_OS_PRETTY"
    return
  fi

  os_file="${LUOPO_OS_RELEASE_FILE:-/etc/os-release}"
  if [[ -r "$os_file" ]]; then
    pretty="$(
      PRETTY_NAME=""
      NAME=""
      # shellcheck disable=SC1090
      source "$os_file" >/dev/null 2>&1 || true
      printf '%s\n' "${PRETTY_NAME:-${NAME:-Unknown}}"
    )"
    echo "${pretty:-Unknown}"
    return
  fi
  echo "Unknown"
}

luopo_sysinfo_cpu_model() {
  local cpuinfo model=""
  cpuinfo="${LUOPO_CPUINFO_FILE:-/proc/cpuinfo}"

  if [[ -r "$cpuinfo" ]]; then
    model="$(awk -F: '
      {
        key = $1
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", key)
        val = $0
        sub(/^[^:]*:[[:space:]]*/, "", val)
        if (key == "model name" && m1 == "") m1 = val
        else if (key == "Model" && m2 == "") m2 = val
        else if (key == "Hardware" && m3 == "") m3 = val
        else if (key == "Processor" && m4 == "") m4 = val
      }
      END {
        if (m1 != "") print m1
        else if (m2 != "") print m2
        else if (m3 != "") print m3
        else if (m4 != "") print m4
      }
    ' "$cpuinfo" 2>/dev/null || true)"
  fi

  if [[ -z "$model" ]] && command -v lscpu >/dev/null 2>&1; then
    model="$(LC_ALL=C lscpu 2>/dev/null | awk -F: '
      /^(Model name|BIOS Model name):/ {
        val = $0
        sub(/^[^:]*:[[:space:]]*/, "", val)
        if (val != "" && val != "-") { print val; exit }
      }
    ' || true)"
  fi

  echo "${model:-Unknown}"
}

luopo_sysinfo_cpu_freq() {
  local cpuinfo mhz khz
  cpuinfo="${LUOPO_CPUINFO_FILE:-/proc/cpuinfo}"

  if [[ -r "$cpuinfo" ]]; then
    mhz="$(awk -F: '/^cpu MHz[[:space:]]*:/ { gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit }' "$cpuinfo" 2>/dev/null || true)"
    if [[ -n "$mhz" ]]; then
      awk -v m="$mhz" 'BEGIN { printf "%.2f GHz", m / 1000 }'
      return
    fi
  fi

  if [[ -r /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq ]]; then
    khz="$(tr -d '[:space:]' </sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq 2>/dev/null || true)"
    if [[ "$khz" =~ ^[0-9]+$ ]]; then
      awk -v k="$khz" 'BEGIN { printf "%.2f GHz", k / 1000000 }'
      return
    fi
  fi

  if command -v lscpu >/dev/null 2>&1; then
    mhz="$(LC_ALL=C lscpu 2>/dev/null | awk -F: '
      /^(CPU max MHz|CPU MHz):/ {
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2)
        if ($2 ~ /^[0-9.]+$/) { print $2; exit }
      }
    ' || true)"
    if [[ -n "$mhz" ]]; then
      awk -v m="$mhz" 'BEGIN { printf "%.2f GHz", m / 1000 }'
      return
    fi
  fi

  echo "N/A"
}

luopo_sysinfo_cpu_usage() {
  local delay user1 nice1 sys1 idle1 iowait1 irq1 softirq1 steal1 total1 idle_total1
  local user2 nice2 sys2 idle2 iowait2 irq2 softirq2 steal2 total2 idle_total2
  local total_diff idle_diff

  if [[ ! -r /proc/stat ]]; then
    echo "N/A"
    return 0
  fi

  delay="${LUOPO_SYSINFO_SAMPLE_DELAY:-0.2}"

  read -r _ user1 nice1 sys1 idle1 iowait1 irq1 softirq1 steal1 _ </proc/stat
  total1=$((${user1:-0} + ${nice1:-0} + ${sys1:-0} + ${idle1:-0} + ${iowait1:-0} + ${irq1:-0} + ${softirq1:-0} + ${steal1:-0}))
  idle_total1=$((${idle1:-0} + ${iowait1:-0}))

  if [[ "$delay" != "0" ]]; then
    sleep "$delay"
  fi

  read -r _ user2 nice2 sys2 idle2 iowait2 irq2 softirq2 steal2 _ </proc/stat
  total2=$((${user2:-0} + ${nice2:-0} + ${sys2:-0} + ${idle2:-0} + ${iowait2:-0} + ${irq2:-0} + ${softirq2:-0} + ${steal2:-0}))
  idle_total2=$((${idle2:-0} + ${iowait2:-0}))

  total_diff=$((total2 - total1))
  idle_diff=$((idle_total2 - idle_total1))

  if ((total_diff <= 0)); then
    echo "0%"
    return
  fi

  awk -v t="$total_diff" -v i="$idle_diff" 'BEGIN { printf "%.0f%%", (1 - i / t) * 100 }'
}

luopo_sysinfo_mem_info() {
  local parsed total=0 used=0 swap_total=0 swap_used=0 mem_pct swap_pct

  if command -v free >/dev/null 2>&1; then
    parsed="$(LC_ALL=C free -m 2>/dev/null | awk '
      /^Mem:/ { mt = $2 + 0; mu = $3 + 0 }
      /^Swap:/ { st = $2 + 0; su = $3 + 0 }
      END { printf "%d %d %d %d\n", mt + 0, mu + 0, st + 0, su + 0 }
    ' || echo "0 0 0 0")"
    read -r total used swap_total swap_used <<<"$parsed"
  fi

  mem_pct="$(awk -v u="$used" -v t="$total" 'BEGIN { if (t > 0) printf "%.2f", (u / t) * 100; else print "0.00" }')"
  swap_pct="$(awk -v u="$swap_used" -v t="$swap_total" 'BEGIN { if (t > 0) printf "%.2f", (u / t) * 100; else print "0.00" }')"

  echo "${used}M/${total}M (${mem_pct}%)|${swap_used}M/${swap_total}M (${swap_pct}%)"
}

luopo_sysinfo_disk_info() {
  df -h / 2>/dev/null | awk 'NR == 2 { print $3 "/" $2 " (" $5 ")" }' || echo "N/A"
}

luopo_sysinfo_conn_counts() {
  local tcp=0 udp=0
  if command -v ss >/dev/null 2>&1; then
    tcp="$(ss -t -aH 2>/dev/null | wc -l | tr -d '[:space:]')"
    udp="$(ss -u -aH 2>/dev/null | wc -l | tr -d '[:space:]')"
  fi
  echo "${tcp:-0}|${udp:-0}"
}

luopo_sysinfo_network_totals() {
  local rx tx
  if [[ ! -r /proc/net/dev ]]; then
    echo "N/A|N/A"
    return 0
  fi
  read -r rx tx < <(awk -F'[: ]+' 'NR > 2 && $1 != "lo" { rx += $3; tx += $11 } END { printf "%.0f %.0f\n", rx + 0, tx + 0 }' /proc/net/dev)
  echo "$(luopo_sysinfo_human_bytes "$rx")|$(luopo_sysinfo_human_bytes "$tx")"
}

luopo_sysinfo_cc_algo() {
  local cc qdisc
  cc="$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "unknown")"
  qdisc="$(sysctl -n net.core.default_qdisc 2>/dev/null || echo "unknown")"
  echo "$cc $qdisc"
}

luopo_sysinfo_dns_servers() {
  awk '/^nameserver/ { print $2 }' /etc/resolv.conf 2>/dev/null | xargs echo || true
}

luopo_sysinfo_net_meta() {
  local json ipv4="" ipv6="" isp="" country="" city="" location

  if [[ "${LUOPO_SYSINFO_SKIP_NETWORK:-0}" == "1" ]]; then
    echo "N/A|N/A|N/A|N/A"
    return 0
  fi

  json="$(curl -fsS --max-time 2 https://ipinfo.io/json 2>/dev/null || true)"
  if [[ -n "$json" ]]; then
    ipv4="$(printf '%s' "$json" | sed -n 's/.*"ip"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
    isp="$(printf '%s' "$json" | sed -n 's/.*"org"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
    country="$(printf '%s' "$json" | sed -n 's/.*"country"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
    city="$(printf '%s' "$json" | sed -n 's/.*"city"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
  fi

  if [[ -z "$ipv4" ]]; then
    ipv4="$(curl -4 -fsS --max-time 2 https://api.ipify.org 2>/dev/null || true)"
  fi
  ipv6="$(curl -6 -fsS --max-time 2 https://api64.ipify.org 2>/dev/null || true)"

  location="${country:-N/A}"
  if [[ -n "$city" ]]; then
    location="${location} ${city}"
  fi

  echo "${ipv4:-N/A}|${ipv6:-N/A}|${isp:-N/A}|${location}"
}

show_system_info() {
  local hostname os_name kernel cpu_arch cpu_model cpu_cores cpu_freq cpu_usage loadavg conns
  local mem_swap mem_info swap_info disk_info net_totals rx_total tx_total
  local algo dns net_meta ipv4 ipv6 isp location
  local now_str up_raw up_disp tcp_count udp_count dns_compact
  local mem_pretty swap_pretty disk_pretty cpu_line flow_line

  hostname="$(hostname 2>/dev/null || echo "N/A")"
  os_name="$(luopo_sysinfo_os_pretty)"
  kernel="$(uname -r 2>/dev/null || echo "N/A")"
  cpu_arch="$(uname -m 2>/dev/null || echo "N/A")"
  cpu_model="$(luopo_sysinfo_cpu_model)"
  cpu_cores="$(nproc 2>/dev/null || echo "N/A")"
  cpu_freq="$(luopo_sysinfo_cpu_freq)"
  cpu_usage="$(luopo_sysinfo_cpu_usage)"
  if [[ -r /proc/loadavg ]]; then
    loadavg="$(awk '{ print $1 ", " $2 ", " $3 }' /proc/loadavg 2>/dev/null || echo "N/A")"
  else
    loadavg="N/A"
  fi
  conns="$(luopo_sysinfo_conn_counts)"

  mem_swap="$(luopo_sysinfo_mem_info)"
  mem_info="${mem_swap%%|*}"
  swap_info="${mem_swap##*|}"
  disk_info="$(luopo_sysinfo_disk_info)"

  net_totals="$(luopo_sysinfo_network_totals)"
  rx_total="${net_totals%%|*}"
  tx_total="${net_totals##*|}"
  rx_total="${rx_total:-N/A}"
  tx_total="${tx_total:-N/A}"

  algo="$(luopo_sysinfo_cc_algo)"
  dns="$(luopo_sysinfo_dns_servers)"

  net_meta="$(luopo_sysinfo_net_meta)"
  IFS='|' read -r ipv4 ipv6 isp location <<<"$net_meta"

  now_str="$(date '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null || echo "N/A")"
  up_raw="$(uptime -p 2>/dev/null || echo "N/A")"
  up_disp="$(luopo_sysinfo_format_uptime "$up_raw")"
  tcp_count="${conns%%|*}"
  udp_count="${conns##*|}"
  dns_compact="$(luopo_sysinfo_compact_dns "${dns:-N/A}")"
  mem_pretty="$(luopo_sysinfo_space_slash "$mem_info")"
  swap_pretty="$(luopo_sysinfo_space_slash "$swap_info")"
  disk_pretty="$(luopo_sysinfo_space_slash "$disk_info")"

  luopo_sysinfo_sep
  if [[ "${LANG_CHOICE:-zh}" == "en" ]]; then
    cpu_line="${cpu_model} (${cpu_cores} cores @ ${cpu_freq})"
    flow_line="RX: ${rx_total} | TX: ${tx_total}"
    luopo_sysinfo_head "System Info"
    luopo_sysinfo_row "Hostname" "$hostname"
    luopo_sysinfo_row "OS" "$os_name"
    luopo_sysinfo_row "Kernel" "$kernel"
    luopo_sysinfo_row "Uptime" "$up_disp"
    luopo_sysinfo_row "Time" "$now_str"
    luopo_sysinfo_row "Arch" "$cpu_arch"
    luopo_sysinfo_sep
    luopo_sysinfo_head "Hardware & Resources"
    luopo_sysinfo_row "CPU" "$cpu_line"
    luopo_sysinfo_row "Load" "$loadavg"
    luopo_sysinfo_row "CPU Usage" "$cpu_usage"
    luopo_sysinfo_row "Memory" "$mem_pretty"
    luopo_sysinfo_row "Swap" "$swap_pretty"
    luopo_sysinfo_row "Disk" "$disk_pretty"
    luopo_sysinfo_sep
    luopo_sysinfo_head "Network & Location"
    luopo_sysinfo_row "IPv4" "$ipv4"
    luopo_sysinfo_row "IPv6" "$ipv6"
    luopo_sysinfo_row "ISP" "$isp"
    luopo_sysinfo_row "Location" "$location"
    luopo_sysinfo_row "Connections" "TCP: ${tcp_count} | UDP: ${udp_count}"
    luopo_sysinfo_row "Traffic" "$flow_line"
    luopo_sysinfo_row "TCP Algo" "$algo"
    luopo_sysinfo_row "DNS" "${dns_compact:-N/A}"
  else
    cpu_line="${cpu_model} (${cpu_cores}核心 @ ${cpu_freq})"
    flow_line="接收: ${rx_total} | 发送: ${tx_total}"
    luopo_sysinfo_head "系统信息"
    luopo_sysinfo_row "主机名称" "$hostname"
    luopo_sysinfo_row "系统版本" "$os_name"
    luopo_sysinfo_row "内核版本" "$kernel"
    luopo_sysinfo_row "运行时长" "$up_disp"
    luopo_sysinfo_row "系统时间" "$now_str"
    luopo_sysinfo_row "系统架构" "$cpu_arch"
    luopo_sysinfo_sep
    luopo_sysinfo_head "硬件与资源"
    luopo_sysinfo_row "处理器型" "$cpu_line"
    luopo_sysinfo_row "系统负载" "$loadavg"
    luopo_sysinfo_row "CPU 占用" "$cpu_usage"
    luopo_sysinfo_row "物理内存" "$mem_pretty"
    luopo_sysinfo_row "虚拟内存" "$swap_pretty"
    luopo_sysinfo_row "硬盘占用" "$disk_pretty"
    luopo_sysinfo_sep
    luopo_sysinfo_head "网络与位置"
    luopo_sysinfo_row "IPv4地址" "$ipv4"
    luopo_sysinfo_row "IPv6地址" "$ipv6"
    luopo_sysinfo_row "网络运营" "$isp"
    luopo_sysinfo_row "地理位置" "$location"
    luopo_sysinfo_row "网络连接" "TCP: ${tcp_count} | UDP: ${udp_count}"
    luopo_sysinfo_row "网络流量" "$flow_line"
    luopo_sysinfo_row "网络算法" "$algo"
    luopo_sysinfo_row "DNS地址" "${dns_compact:-N/A}"
  fi
  luopo_sysinfo_sep
}
