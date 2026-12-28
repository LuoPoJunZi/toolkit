#!/usr/bin/env bash
set -euo pipefail

check_crontab_installed() {
  local mgr
  if command -v crontab >/dev/null 2>&1; then
    return 0
  fi

  mgr="$(_luopo_active_pkg_mgr)"
  case "$mgr" in
    apt)
      luopo_pkg_install cron || return 1
      if command -v systemctl >/dev/null 2>&1; then
        systemctl enable --now cron 2>/dev/null || true
      fi
      ;;
    dnf | yum)
      luopo_pkg_install cronie || return 1
      if command -v systemctl >/dev/null 2>&1; then
        systemctl enable --now crond 2>/dev/null || true
      fi
      ;;
    apk)
      luopo_pkg_install dcron || return 1
      if command -v rc-service >/dev/null 2>&1; then
        rc-service dcron start 2>/dev/null || true
      fi
      if command -v rc-update >/dev/null 2>&1; then
        rc-update add dcron default 2>/dev/null || true
      fi
      ;;
    pacman)
      luopo_pkg_install cronie || return 1
      if command -v systemctl >/dev/null 2>&1; then
        systemctl enable --now cronie 2>/dev/null || true
      fi
      ;;
    zypper)
      luopo_pkg_install cron || return 1
      if command -v systemctl >/dev/null 2>&1; then
        systemctl enable --now cron 2>/dev/null || true
      fi
      ;;
    *)
      echo "未检测到可用包管理器，无法安装 crontab。" >&2
      return 1
      ;;
  esac
}

luopo_crontab_remove_pattern() {
  local pattern="$1"
  local mode="${2:-fixed}"
  local grep_flag="-F"
  local tmp_file

  if [[ "$mode" == "regex" ]]; then
    grep_flag="-E"
  fi

  tmp_file="$(mktemp)" || return 1
  if crontab -l 2>/dev/null | grep -v "$grep_flag" -- "$pattern" >"$tmp_file"; then
    :
  fi

  if ! crontab "$tmp_file"; then
    rm -f -- "$tmp_file"
    return 1
  fi
  rm -f -- "$tmp_file"
}

luopo_crontab_upsert() {
  local match_fixed="$1"
  local cron_line="$2"
  local tmp_file

  tmp_file="$(mktemp)" || return 1
  if crontab -l 2>/dev/null | grep -v -F -- "$match_fixed" >"$tmp_file"; then
    :
  fi
  printf '%s\n' "$cron_line" >>"$tmp_file"

  if ! crontab "$tmp_file"; then
    rm -f -- "$tmp_file"
    return 1
  fi
  rm -f -- "$tmp_file"
}

check_disk_space() {
  local required_gb="$1"
  local path="${2:-/}"
  local required_space_mb available_space_mb

  mkdir -p "$path"
  required_space_mb=$((required_gb * 1024))
  available_space_mb="$(df -m "$path" | awk 'NR==2 {print $4}')"

  if [[ -n "$available_space_mb" && "$available_space_mb" -lt "$required_space_mb" ]]; then
    printf '%b提示: %b磁盘空间不足！\n' "${gl_huang:-}" "${gl_bai:-}"
    echo "当前可用空间: $((available_space_mb / 1024))G"
    echo "最小需求空间: ${required_gb}G"
    echo "无法继续安装，请清理磁盘空间后重试。"
    send_stats "磁盘空间不足"
    return 1
  fi
}

add_swap() {
  local new_swap_mb="$1"

  if [[ ! "$new_swap_mb" =~ ^[0-9]+$ ]] || ((10#$new_swap_mb <= 0)); then
    echo "无效的 Swap 大小 (MB): $new_swap_mb" >&2
    return 1
  fi
  new_swap_mb=$((10#$new_swap_mb))

  swapoff /swapfile >/dev/null 2>&1 || true
  rm -f /swapfile

  if ! fallocate -l "${new_swap_mb}M" /swapfile 2>/dev/null; then
    dd if=/dev/zero of=/swapfile bs=1M count="$new_swap_mb" status=none || return 1
  fi
  chmod 600 /swapfile
  mkswap /swapfile >/dev/null || return 1
  swapon /swapfile >/dev/null || return 1

  if [[ -f /etc/fstab ]]; then
    sed -i '\|^/swapfile[[:space:]]|d' /etc/fstab
  fi
  printf '/swapfile none swap sw 0 0\n' >>/etc/fstab

  if [[ -f /etc/alpine-release ]]; then
    mkdir -p /etc/local.d
    printf 'nohup swapon /swapfile >/dev/null 2>&1 &\n' >/etc/local.d/swap.start
    chmod +x /etc/local.d/swap.start
    if command -v rc-update >/dev/null 2>&1; then
      rc-update add local >/dev/null 2>&1 || true
    fi
  fi

  printf '虚拟内存大小已调整为%b%s%bM\n' "${gl_huang:-}" "$new_swap_mb" "${gl_bai:-}"
}

check_swap() {
  local default_mb="${1:-1024}"
  local swap_total
  swap_total="$(LC_ALL=C free -m 2>/dev/null | awk '/^Swap:/ {print $2}' || true)"
  if [[ -z "$swap_total" || ! "$swap_total" =~ ^[0-9]+$ ]] || ((swap_total <= 0)); then
    add_swap "$default_mb"
  fi
}

prefer_ipv4() {
  local quiet="${1:-}"

  if [[ ! -e /etc/gai.conf ]]; then
    touch /etc/gai.conf
  fi
  if ! grep -q '^precedence ::ffff:0:0/96  100' /etc/gai.conf 2>/dev/null; then
    printf 'precedence ::ffff:0:0/96  100\n' >>/etc/gai.conf
  fi
  if [[ "$quiet" != "--quiet" ]]; then
    echo "已切换为 IPv4 优先"
  fi
  send_stats "已切换为 IPv4 优先"
}

luopo_write_dns() {
  local dns1_ipv4="$1"
  local dns2_ipv4="$2"
  local dns1_ipv6="${3:-}"
  local dns2_ipv6="${4:-}"
  local resolv_conf="${LUOPO_RESOLV_CONF_FILE:-/etc/resolv.conf}"
  local backup_dir tmp_file

  backup_dir="${LUOPO_BACKUP_DIR:-/tmp}"
  mkdir -p "$backup_dir" 2>/dev/null || true
  if [[ -f "$resolv_conf" ]]; then
    cp -f "$resolv_conf" "$backup_dir/resolv.conf.bak.$(date +%s)" 2>/dev/null || true
  fi

  tmp_file="$(mktemp)" || return 1
  {
    printf 'nameserver %s\n' "$dns1_ipv4"
    printf 'nameserver %s\n' "$dns2_ipv4"
    if [[ -n "$dns1_ipv6" ]]; then
      printf 'nameserver %s\n' "$dns1_ipv6"
    fi
    if [[ -n "$dns2_ipv6" ]]; then
      printf 'nameserver %s\n' "$dns2_ipv6"
    fi
  } >"$tmp_file"

  if ! cat "$tmp_file" >"$resolv_conf"; then
    rm -f -- "$tmp_file"
    return 1
  fi
  rm -f -- "$tmp_file"
}

auto_optimize_dns() {
  local country dns1_ipv4 dns2_ipv4 dns1_ipv6 dns2_ipv6
  country="$(curl -fsS --max-time 5 https://ipinfo.io/country 2>/dev/null | tr -d '[:space:]' || true)"

  if [[ "$country" == "CN" ]]; then
    dns1_ipv4="223.5.5.5"
    dns2_ipv4="183.60.83.19"
    dns1_ipv6="2400:3200::1"
    dns2_ipv6="2400:da00::6666"
  else
    dns1_ipv4="1.1.1.1"
    dns2_ipv4="8.8.8.8"
    dns1_ipv6="2606:4700:4700::1111"
    dns2_ipv6="2001:4860:4860::8888"
  fi

  luopo_write_dns "$dns1_ipv4" "$dns2_ipv4" "$dns1_ipv6" "$dns2_ipv6" || return 1
  echo "DNS 已优化为: $dns1_ipv4 $dns2_ipv4 $dns1_ipv6 $dns2_ipv6"
  send_stats "DNS 已自动优化"
}

bbr_on() {
  local conf="/etc/sysctl.d/99-luopo-bbr.conf"
  mkdir -p /etc/sysctl.d
  {
    echo "net.core.default_qdisc=fq"
    echo "net.ipv4.tcp_congestion_control=bbr"
  } >"$conf"

  if [[ -f /etc/sysctl.conf ]]; then
    sed -i '/net.ipv4.tcp_congestion_control/d' /etc/sysctl.conf 2>/dev/null || true
    sed -i '/net.core.default_qdisc/d' /etc/sysctl.conf 2>/dev/null || true
  fi
  sysctl -p "$conf" >/dev/null 2>&1 || sysctl --system >/dev/null 2>&1
}

bbr_off() {
  rm -f /etc/sysctl.d/99-luopo-bbr.conf
  if [[ -f /etc/sysctl.conf ]]; then
    sed -i '/net.ipv4.tcp_congestion_control/d' /etc/sysctl.conf 2>/dev/null || true
    sed -i '/net.core.default_qdisc/d' /etc/sysctl.conf 2>/dev/null || true
  fi
  sysctl --system >/dev/null 2>&1 || true
}

luopo_sshd_set_directive() {
  local config_file="$1"
  local key="$2"
  local value="$3"
  local config_dir tmp_file

  config_dir="$(dirname "$config_file")"
  mkdir -p "$config_dir"
  if [[ ! -f "$config_file" ]]; then
    touch "$config_file"
  fi

  tmp_file="$(mktemp "${config_dir}/.sshd_config.XXXXXX")" || return 1
  awk -v k="$key" -v v="$value" '
    BEGIN {
      lk = tolower(k)
      updated = 0
    }
    {
      line = $0
      sub(/^[[:space:]]*#[[:space:]]*/, "", line)
      if (split(line, parts, /[[:space:]]+/) >= 1 && tolower(parts[1]) == lk) {
        if (!updated) {
          print k " " v
          updated = 1
        }
        next
      }
      print $0
    }
    END {
      if (!updated) {
        print k " " v
      }
    }
  ' "$config_file" >"$tmp_file" || {
    rm -f -- "$tmp_file"
    return 1
  }

  chmod --reference="$config_file" "$tmp_file" 2>/dev/null || chmod 644 "$tmp_file"
  mv -f -- "$tmp_file" "$config_file"
}

luopo_sshd_clean_dropin_conflicts() {
  local dropin_dir backup_dir file tmp_file key_list
  local -a keys=("$@")

  ((${#keys[@]} > 0)) || return 0
  dropin_dir="${LUOPO_SSHD_DROPIN_DIR:-/etc/ssh/sshd_config.d}"
  [[ -d "$dropin_dir" ]] || return 0

  backup_dir="${LUOPO_BACKUP_DIR:-/tmp}/sshd-dropin-backups"
  key_list=" ${keys[*]} "
  key_list="${key_list,,}"

  for file in "$dropin_dir"/*.conf; do
    [[ -f "$file" ]] || continue
    if ! awk -v klist="$key_list" '
      /^[[:space:]]*(#|$)/ { next }
      {
        if (index(klist, " " tolower($1) " ") > 0) {
          found = 1
          exit 0
        }
      }
      END { exit (found ? 0 : 1) }
    ' "$file"; then
      continue
    fi

    mkdir -p "$backup_dir" 2>/dev/null || true
    cp -f "$file" "$backup_dir/$(basename "$file").bak.$(date +%s)" 2>/dev/null || true

    tmp_file="$(mktemp "${dropin_dir}/.dropin.XXXXXX")" || return 1
    awk -v klist="$key_list" '
      /^[[:space:]]*(#|$)/ { print; next }
      {
        if (index(klist, " " tolower($1) " ") > 0) {
          print "# [luopo-disabled] " $0
          next
        }
        print
      }
    ' "$file" >"$tmp_file" || {
      rm -f -- "$tmp_file"
      return 1
    }

    chmod --reference="$file" "$tmp_file" 2>/dev/null || chmod 644 "$tmp_file"
    mv -f -- "$tmp_file" "$file"
  done
}

luopo_sshd_validate() {
  local config_file="${1:-${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}}"
  local sshd_bin=""

  if [[ -n "${LUOPO_SSHD_VALIDATE_CMD:-}" ]]; then
    "$LUOPO_SSHD_VALIDATE_CMD" -t -f "$config_file"
    return $?
  fi

  if [[ "$config_file" != "/etc/ssh/sshd_config" ]]; then
    return 0
  fi

  if command -v sshd >/dev/null 2>&1; then
    sshd_bin="sshd"
  elif [[ -x /usr/sbin/sshd ]]; then
    sshd_bin="/usr/sbin/sshd"
  fi

  if [[ -n "$sshd_bin" ]]; then
    "$sshd_bin" -t -f "$config_file"
    return $?
  fi
  return 0
}

restart_ssh() {
  luopo_sshd_validate || return 1

  if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload 2>/dev/null || true
    if systemctl is-active --quiet ssh.socket 2>/dev/null; then
      systemctl restart ssh.socket 2>/dev/null || true
    fi
    systemctl restart sshd 2>/dev/null || systemctl restart ssh 2>/dev/null || true
  elif command -v rc-service >/dev/null 2>&1; then
    rc-service sshd restart 2>/dev/null || true
  elif command -v service >/dev/null 2>&1; then
    service sshd restart 2>/dev/null || service ssh restart 2>/dev/null || true
  fi
}

correct_ssh_config() {
  local sshd_config="${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}"

  if grep -Eq '^[[:space:]]*PasswordAuthentication[[:space:]]+no' "$sshd_config" 2>/dev/null; then
    luopo_sshd_set_directive "$sshd_config" PermitRootLogin prohibit-password || return 1
    luopo_sshd_set_directive "$sshd_config" PasswordAuthentication no || return 1
    luopo_sshd_set_directive "$sshd_config" PubkeyAuthentication yes || return 1
    luopo_sshd_set_directive "$sshd_config" ChallengeResponseAuthentication no || return 1
  else
    luopo_sshd_set_directive "$sshd_config" PermitRootLogin yes || return 1
    luopo_sshd_set_directive "$sshd_config" PasswordAuthentication yes || return 1
    luopo_sshd_set_directive "$sshd_config" PubkeyAuthentication yes || return 1
  fi

  luopo_sshd_clean_dropin_conflicts PermitRootLogin PasswordAuthentication PubkeyAuthentication ChallengeResponseAuthentication
}

sshkey_on() {
  local sshd_config="${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}"

  luopo_sshd_set_directive "$sshd_config" PermitRootLogin prohibit-password || return 1
  luopo_sshd_set_directive "$sshd_config" PasswordAuthentication no || return 1
  luopo_sshd_set_directive "$sshd_config" PubkeyAuthentication yes || return 1
  luopo_sshd_set_directive "$sshd_config" ChallengeResponseAuthentication no || return 1
  luopo_sshd_clean_dropin_conflicts PermitRootLogin PasswordAuthentication PubkeyAuthentication ChallengeResponseAuthentication || return 1
  restart_ssh || return 1
  printf '%b用户密钥登录模式已开启，已关闭密码登录模式，重连将会生效%b\n' "${gl_lv:-}" "${gl_bai:-}"
}

new_ssh_port() {
  local new_port="$1"
  local sshd_config backup_file

  if [[ ! "$new_port" =~ ^[0-9]+$ ]] || ((10#$new_port < 1 || 10#$new_port > 65535)); then
    echo "无效的 SSH 端口: $new_port" >&2
    return 1
  fi
  new_port=$((10#$new_port))

  sshd_config="${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}"
  backup_file="${sshd_config}.bak"
  cp -f "$sshd_config" "$backup_file" || return 1

  if ! luopo_sshd_set_directive "$sshd_config" Port "$new_port" \
    || ! luopo_sshd_clean_dropin_conflicts Port \
    || ! luopo_sshd_validate "$sshd_config"; then
    echo "SSH 配置校验失败，已回滚原配置。" >&2
    cp -f "$backup_file" "$sshd_config"
    return 1
  fi

  open_port "$new_port" || return 1
  restart_ssh || {
    cp -f "$backup_file" "$sshd_config"
    return 1
  }

  echo "SSH 端口已修改为: $new_port"
}

add_sshpasswd() {
  local target_user="${1:-}"
  local sshd_config="${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}"

  send_stats "设置密码登录模式"
  echo "设置密码登录模式"

  if [[ -z "$target_user" ]]; then
    read -r -p "请输入要修改密码的用户名（默认 root）: " target_user || return 0
  fi
  target_user="${target_user:-root}"

  if ! id "$target_user" >/dev/null 2>&1; then
    echo "错误：用户 $target_user 不存在" >&2
    return 1
  fi

  passwd "$target_user" || return 1

  if [[ "$target_user" == "root" ]]; then
    luopo_sshd_set_directive "$sshd_config" PermitRootLogin yes || return 1
  fi
  luopo_sshd_set_directive "$sshd_config" PasswordAuthentication yes || return 1
  luopo_sshd_clean_dropin_conflicts PermitRootLogin PasswordAuthentication || return 1
  restart_ssh || return 1

  echo "已开启密码登录模式"
}
