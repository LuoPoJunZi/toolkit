#!/usr/bin/env bash
set -euo pipefail

luopo_ip_address() {
  local public_ip isp_info local_ip

  public_ip="$(curl -fsS --max-time 3 https://ipinfo.io/ip 2>/dev/null || true)"
  if [[ -z "$public_ip" ]]; then
    public_ip="$(curl -fsS --max-time 3 https://api4.ipify.org 2>/dev/null || true)"
  fi
  isp_info="$(curl -fsS --max-time 3 https://ipinfo.io/org 2>/dev/null || true)"

  if printf '%s\n' "$isp_info" | grep -Eiq 'CHINANET|mobile|unicom|telecom'; then
    local_ip="$(ip route get 8.8.8.8 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "src") {print $(i + 1); exit}}' || true)"
    if [[ -z "$local_ip" ]]; then
      local_ip="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
    fi
    ipv4_address="${local_ip:-$public_ip}"
  else
    ipv4_address="$public_ip"
  fi
  ipv6_address="$(curl -6 -fsS --max-time 2 https://api64.ipify.org 2>/dev/null || true)"
}

ip_address() {
  luopo_ip_address "$@"
}

_luopo_extract_sshd_port() {
  local file="$1"
  [[ -r "$file" ]] || return 1
  awk 'tolower($1) == "port" && $2 ~ /^[0-9]+$/ { print $2; exit }' "$file"
}

luopo_detect_ssh_port() {
  local config_file dropin_dir file port=""

  config_file="${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}"
  dropin_dir="${LUOPO_SSHD_DROPIN_DIR:-/etc/ssh/sshd_config.d}"

  if [[ -d "$dropin_dir" ]]; then
    for file in "$dropin_dir"/*.conf; do
      [[ -f "$file" ]] || continue
      port="$(_luopo_extract_sshd_port "$file" || true)"
      if [[ -n "$port" ]]; then
        printf '%s\n' "$port"
        return 0
      fi
    done
  fi

  port="$(_luopo_extract_sshd_port "$config_file" || true)"
  if [[ -n "$port" ]]; then
    printf '%s\n' "$port"
    return 0
  fi

  printf '22\n'
}

_luopo_valid_port_spec() {
  local spec="$1"
  local start end

  if [[ "$spec" =~ ^[0-9]+$ ]]; then
    ((10#$spec >= 1 && 10#$spec <= 65535))
    return $?
  fi

  if [[ "$spec" =~ ^([0-9]+):([0-9]+)$ ]]; then
    start="${BASH_REMATCH[1]}"
    end="${BASH_REMATCH[2]}"
    ((10#$start >= 1 && 10#$end <= 65535 && 10#$start <= 10#$end))
    return $?
  fi

  return 1
}

save_iptables_rules() {
  mkdir -p /etc/iptables
  touch /etc/iptables/rules.v4
  iptables-save >/etc/iptables/rules.v4

  if command -v ip6tables-save >/dev/null 2>&1; then
    ip6tables-save >/etc/iptables/rules.v6 2>/dev/null || true
  fi

  check_crontab_installed || return 0
  if declare -F luopo_crontab_upsert >/dev/null; then
    luopo_crontab_upsert 'iptables-restore < /etc/iptables/rules.v4' '@reboot iptables-restore < /etc/iptables/rules.v4' || true
  fi
}

iptables_open() {
  luopo_pkg_install iptables
  save_iptables_rules || true

  iptables -P INPUT ACCEPT
  iptables -P FORWARD ACCEPT
  iptables -P OUTPUT ACCEPT
  iptables -F

  if command -v ip6tables >/dev/null 2>&1; then
    ip6tables -P INPUT ACCEPT
    ip6tables -P FORWARD ACCEPT
    ip6tables -P OUTPUT ACCEPT
    ip6tables -F
  fi
}

open_port() {
  local port
  local -a ports=("$@")

  if ((${#ports[@]} == 0)); then
    echo "请提供至少一个端口号" >&2
    return 1
  fi

  for port in "${ports[@]}"; do
    if ! _luopo_valid_port_spec "$port"; then
      echo "无效的端口号或范围: $port" >&2
      return 1
    fi
  done

  luopo_pkg_install iptables

  for port in "${ports[@]}"; do
    iptables -D INPUT -p tcp --dport "$port" -j DROP >/dev/null 2>&1 || true
    iptables -D INPUT -p udp --dport "$port" -j DROP >/dev/null 2>&1 || true

    if ! iptables -C INPUT -p tcp --dport "$port" -j ACCEPT >/dev/null 2>&1; then
      iptables -I INPUT 1 -p tcp --dport "$port" -j ACCEPT
    fi
    if ! iptables -C INPUT -p udp --dport "$port" -j ACCEPT >/dev/null 2>&1; then
      iptables -I INPUT 1 -p udp --dport "$port" -j ACCEPT
    fi
  done

  save_iptables_rules || true
  send_stats "已打开端口"
}

close_port() {
  local port ssh_port
  local -a ports=("$@")

  if ((${#ports[@]} == 0)); then
    echo "请提供至少一个端口号" >&2
    return 1
  fi

  ssh_port="$(luopo_detect_ssh_port)"
  for port in "${ports[@]}"; do
    if ! _luopo_valid_port_spec "$port"; then
      echo "无效的端口号或范围: $port" >&2
      return 1
    fi
    if [[ "$port" == "$ssh_port" && "${LUOPO_FORCE_CLOSE_SSH_PORT:-0}" != "1" ]]; then
      echo "警告: 拒绝关闭当前 SSH 端口 $ssh_port，以防失联。" >&2
      return 1
    fi
  done

  luopo_pkg_install iptables

  for port in "${ports[@]}"; do
    iptables -D INPUT -p tcp --dport "$port" -j ACCEPT >/dev/null 2>&1 || true
    iptables -D INPUT -p udp --dport "$port" -j ACCEPT >/dev/null 2>&1 || true

    if ! iptables -C INPUT -p tcp --dport "$port" -j DROP >/dev/null 2>&1; then
      iptables -I INPUT 1 -p tcp --dport "$port" -j DROP
    fi
    if ! iptables -C INPUT -p udp --dport "$port" -j DROP >/dev/null 2>&1; then
      iptables -I INPUT 1 -p udp --dport "$port" -j DROP
    fi
  done

  iptables -D INPUT -i lo -j ACCEPT >/dev/null 2>&1 || true
  iptables -D FORWARD -i lo -j ACCEPT >/dev/null 2>&1 || true
  iptables -I INPUT 1 -i lo -j ACCEPT
  iptables -I FORWARD 1 -i lo -j ACCEPT

  save_iptables_rules || true
  send_stats "已关闭端口"
}

luopo_docker_container_ips() {
  local container_name_or_id="$1"
  docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{"\n"}}{{end}}' "$container_name_or_id" 2>/dev/null \
    | awk 'NF && !seen[$0]++'
}

luopo_docker_block_container_port() {
  local container_name_or_id="$1"
  local allowed_ip="${2:-${ipv4_address:-}}"
  local cip proto
  local -a ips=()

  if [[ -z "$allowed_ip" ]]; then
    luopo_ip_address
    allowed_ip="${ipv4_address:-}"
  fi

  mapfile -t ips < <(luopo_docker_container_ips "$container_name_or_id")
  if ((${#ips[@]} == 0)); then
    echo "提示: 未检测到容器 ${container_name_or_id} 的桥接 IP（可能为 host 网络或未运行），跳过 DOCKER-USER 规则。" >&2
    return 0
  fi

  luopo_pkg_install iptables

  for cip in "${ips[@]}"; do
    for proto in tcp udp; do
      if ! iptables -C DOCKER-USER -p "$proto" -d "$cip" -j DROP >/dev/null 2>&1; then
        iptables -I DOCKER-USER -p "$proto" -d "$cip" -j DROP
      fi
      if ! iptables -C DOCKER-USER -p "$proto" -s 127.0.0.0/8 -d "$cip" -j ACCEPT >/dev/null 2>&1; then
        iptables -I DOCKER-USER -p "$proto" -s 127.0.0.0/8 -d "$cip" -j ACCEPT
      fi
      if [[ -n "$allowed_ip" ]]; then
        if ! iptables -C DOCKER-USER -p "$proto" -s "$allowed_ip" -d "$cip" -j ACCEPT >/dev/null 2>&1; then
          iptables -I DOCKER-USER -p "$proto" -s "$allowed_ip" -d "$cip" -j ACCEPT
        fi
      fi
    done

    if ! iptables -C DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -d "$cip" -j ACCEPT >/dev/null 2>&1; then
      if ! iptables -I DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -d "$cip" -j ACCEPT >/dev/null 2>&1; then
        if ! iptables -C DOCKER-USER -m state --state ESTABLISHED,RELATED -d "$cip" -j ACCEPT >/dev/null 2>&1; then
          iptables -I DOCKER-USER -m state --state ESTABLISHED,RELATED -d "$cip" -j ACCEPT
        fi
      fi
    fi
  done

  echo "已阻止IP+端口访问该服务"
  save_iptables_rules || true
}

block_container_port() {
  luopo_docker_block_container_port "$@"
}

luopo_docker_allow_container_port() {
  local container_name_or_id="$1"
  local allowed_ip="${2:-${ipv4_address:-}}"
  local cip proto
  local -a ips=()

  if [[ -z "$allowed_ip" ]]; then
    luopo_ip_address
    allowed_ip="${ipv4_address:-}"
  fi

  mapfile -t ips < <(luopo_docker_container_ips "$container_name_or_id")
  if ((${#ips[@]} == 0)); then
    echo "提示: 未检测到容器 ${container_name_or_id} 的桥接 IP（可能为 host 网络或未运行），跳过规则清理。" >&2
    return 0
  fi

  luopo_pkg_install iptables

  for cip in "${ips[@]}"; do
    iptables -D DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -d "$cip" -j ACCEPT >/dev/null 2>&1 || true
    iptables -D DOCKER-USER -m state --state ESTABLISHED,RELATED -d "$cip" -j ACCEPT >/dev/null 2>&1 || true
    for proto in tcp udp; do
      iptables -D DOCKER-USER -p "$proto" -d "$cip" -j DROP >/dev/null 2>&1 || true
      iptables -D DOCKER-USER -p "$proto" -s 127.0.0.0/8 -d "$cip" -j ACCEPT >/dev/null 2>&1 || true
      if [[ -n "$allowed_ip" ]]; then
        iptables -D DOCKER-USER -p "$proto" -s "$allowed_ip" -d "$cip" -j ACCEPT >/dev/null 2>&1 || true
      fi
    done
  done

  save_iptables_rules || true
}
