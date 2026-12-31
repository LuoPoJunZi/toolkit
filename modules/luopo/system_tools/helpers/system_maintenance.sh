#!/usr/bin/env bash
set -euo pipefail

# Timezone, DNS, and Fail2ban helpers.

current_timezone() {
  if grep -q 'Alpine' /etc/issue 2>/dev/null; then
    date +"%Z %z"
  elif command -v timedatectl >/dev/null 2>&1; then
    timedatectl | awk '/Time zone/ {print $3}'
  elif [[ -f /etc/timezone ]]; then
    cat /etc/timezone
  else
    echo "UTC"
  fi
}

set_timedate() {
  local shiqu="$1"
  if grep -q 'Alpine' /etc/issue 2>/dev/null; then
    luopo_install_package tzdata
    cp "/usr/share/zoneinfo/${shiqu}" /etc/localtime
    hwclock --systohc 2>/dev/null || true
  elif command -v timedatectl >/dev/null 2>&1; then
    timedatectl set-timezone "${shiqu}"
  else
    ln -sf "/usr/share/zoneinfo/${shiqu}" /etc/localtime
    echo "${shiqu}" >/etc/timezone
  fi
}

luopo_system_tools_write_dns() {
  luopo_write_dns "$@"
}

f2b_status() {
  fail2ban-client reload >/dev/null 2>&1 || true
  sleep 1
  fail2ban-client status
}

f2b_install_sshd() {
  docker rm -f fail2ban >/dev/null 2>&1 || true
  luopo_install_package fail2ban
  systemctl enable --now fail2ban 2>/dev/null || service fail2ban start 2>/dev/null || true

  if command -v dnf >/dev/null 2>&1; then
    mkdir -p /etc/fail2ban/jail.d/
    curl -sS -o /etc/fail2ban/jail.d/centos-ssh.conf "${gh_proxy}raw.githubusercontent.com/kejilion/config/main/fail2ban/centos-ssh.conf"
  fi

  if command -v apt >/dev/null 2>&1; then
    luopo_install_package rsyslog
    systemctl enable --now rsyslog 2>/dev/null || service rsyslog start 2>/dev/null || true
  fi
}

luopo_system_tools_fail2ban_status_label() {
  if command -v fail2ban-client >/dev/null 2>&1 && fail2ban-client ping >/dev/null 2>&1; then
    printf '%b已安装%b' "${gl_lv:-}" "${gl_bai:-}"
  else
    printf '%b未安装%b' "${gl_hui:-}" "${gl_bai:-}"
  fi
}
