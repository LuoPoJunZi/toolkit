#!/usr/bin/env bash
set -euo pipefail

# Menu rendering and display helpers.

_luopo_random_chars() {
  local charset="$1"
  local length="$2"
  dd if=/dev/urandom bs=1024 count=1 2>/dev/null \
    | LC_ALL=C tr -dc "$charset" \
    | cut -c"1-${length}"
}

k_info() {
  local cli_file
  send_stats "z命令参考用例"
  if ! declare -F luopo_cli_print_help >/dev/null; then
    cli_file="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)}/core/cli.sh"
    # shellcheck disable=SC1090
    source "$cli_file"
  fi
  luopo_cli_print_help
}

luopo_system_tools_invalid_choice() {
  echo "无效的输入!"
  press_enter
}

luopo_system_tools_current_swap_info() {
  LC_ALL=C free -m | awk '/^Swap:/ {used=$3; total=$2; if (total == 0) {percentage=0} else {percentage=used*100/total}; printf "%dM/%dM (%d%%)", used, total, percentage}'
}

luopo_system_tools_print_generated_credentials() {
  local i first_name_index last_name_index user_name password uuid username
  local first_names=("John" "Jane" "Michael" "Emily" "David" "Sophia" "William" "Olivia" "James" "Emma" "Ava" "Liam" "Mia" "Noah" "Isabella")
  local last_names=("Smith" "Johnson" "Brown" "Davis" "Wilson" "Miller" "Jones" "Garcia" "Martinez" "Williams" "Lee" "Gonzalez" "Rodriguez" "Hernandez")

  echo "随机用户名"
  echo "----------------------------------------"
  for i in {1..5}; do
    username="user$(_luopo_random_chars '_a-z0-9' 6)"
    echo "随机用户名 $i: $username"
  done

  echo
  echo "随机姓名"
  echo "----------------------------------------"
  for i in {1..5}; do
    first_name_index=$((RANDOM % ${#first_names[@]}))
    last_name_index=$((RANDOM % ${#last_names[@]}))
    user_name="${first_names[$first_name_index]} ${last_names[$last_name_index]}"
    echo "随机用户姓名 $i: $user_name"
  done

  echo
  echo "随机UUID"
  echo "----------------------------------------"
  for i in {1..5}; do
    uuid="$(cat /proc/sys/kernel/random/uuid)"
    echo "随机UUID $i: $uuid"
  done

  echo
  echo "16位随机密码"
  echo "----------------------------------------"
  for i in {1..5}; do
    password="$(_luopo_random_chars '_A-Za-z0-9' 16)"
    echo "随机密码 $i: $password"
  done
}
