#!/usr/bin/env bash
# Test functions intentionally run in subshells (...) to isolate globals and mocks.
# shellcheck disable=SC2030,SC2031
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  printf '[FAIL] %s\n' "$*" >&2
  exit 1
}

test_global_function_uniqueness() (
  local file fn duplicates fn_file
  local -a tracked_files=()
  declare -A seen=()

  mapfile -d '' -t tracked_files < <(git -C "$ROOT_DIR" ls-files -z -- 'core/*.sh' 'modules/system_info.sh' 'modules/system_update.sh' 'modules/system_cleanup.sh' 'modules/luopo')
  # Also include untracked new core/*.sh and modules/luopo/**/*.sh files during local pre-commit checks.
  for file in "$ROOT_DIR"/core/*.sh; do
    [[ -f "$file" ]] || continue
    tracked_files+=("core/$(basename "$file")")
  done
  while IFS= read -r -d '' file; do
    tracked_files+=("${file#"$ROOT_DIR"/}")
  done < <(find "$ROOT_DIR/modules/luopo" -type f -name '*.sh' -print0)

  declare -A unique_paths=()
  for file in "${tracked_files[@]}"; do
    [[ "$file" == *.sh ]] || continue
    [[ -f "$ROOT_DIR/$file" ]] || continue
    unique_paths["$file"]=1
  done

  duplicates=""
  for file in "${!unique_paths[@]}"; do
    while IFS= read -r fn; do
      [[ -n "$fn" ]] || continue
      if [[ -n "${seen[$fn]:-}" && "${seen[$fn]}" != "$file" ]]; then
        duplicates+="${fn}: ${seen[$fn]} vs ${file}"$'\n'
      else
        seen["$fn"]="$file"
      fi
    done < <(awk '/^[a-zA-Z_][a-zA-Z0-9_]*\(\)[[:space:]]*\{/ { sub(/\(.*/, ""); print }' "$ROOT_DIR/$file")
  done

  if [[ -n "$duplicates" ]]; then
    fail "duplicate global function definitions found:"$'\n'"$duplicates"
  fi

  # shellcheck disable=SC1091
  source "$ROOT_DIR/lang/zh_CN.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/menu.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/ldnmp/menu.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/system_tools/menu.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/menu.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/network_test/menu.sh"

  shopt -s extdebug
  for fn in auto_optimize_dns prefer_ipv4 check_swap open_port; do
    declare -F "$fn" >/dev/null || fail "missing core function after loading modules: $fn"
    fn_file="$(declare -F "$fn" | awk '{$1=""; $2=""; sub(/^[[:space:]]+/, ""); print}')"
    [[ "$fn_file" == *"/core/"* ]] || fail "$fn was overwritten outside core/: $fn_file"
  done
  shopt -u extdebug
)

test_os_detection() (
  local tmp_dir fixture out
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/env.sh"

  fixture="$tmp_dir/ubuntu"
  cat >"$fixture" <<'EOF'
ID=ubuntu
PRETTY_NAME="Ubuntu 24.04 LTS"
EOF
  unset ID ID_LIKE NAME VERSION_ID PRETTY_NAME
  LUOPO_OS_RELEASE_FILE="$fixture"
  LUOPO_PKG_MGR_OVERRIDE=apt
  out="$(detect_os)" || fail "ubuntu detection failed"
  detect_os >/dev/null || fail "ubuntu detection failed in current shell"
  [[ "$out" == "ubuntu" && "$LUOPO_OS_FAMILY" == "debian" ]] || fail "unexpected ubuntu result: $out/$LUOPO_OS_FAMILY"
  [[ -z "${ID+x}" && -z "${PRETTY_NAME+x}" ]] || fail "detect_os leaked os-release globals on ubuntu"

  fixture="$tmp_dir/debian"
  cat >"$fixture" <<'EOF'
ID=debian
PRETTY_NAME="Debian GNU/Linux 12 (bookworm)"
EOF
  LUOPO_OS_RELEASE_FILE="$fixture"
  LUOPO_PKG_MGR_OVERRIDE=apt
  detect_os >/dev/null || fail "debian detection failed"
  [[ "$LUOPO_OS_ID" == "debian" && "$LUOPO_OS_FAMILY" == "debian" ]] || fail "unexpected debian result"

  fixture="$tmp_dir/rocky"
  cat >"$fixture" <<'EOF'
ID="rocky"
ID_LIKE="rhel centos fedora"
PRETTY_NAME="Rocky Linux 9.4"
EOF
  LUOPO_OS_RELEASE_FILE="$fixture"
  LUOPO_PKG_MGR_OVERRIDE=dnf
  detect_os >/dev/null || fail "rocky detection failed"
  [[ "$LUOPO_OS_ID" == "rocky" && "$LUOPO_OS_FAMILY" == "rhel" ]] || fail "unexpected rocky result: $LUOPO_OS_ID/$LUOPO_OS_FAMILY"
  [[ -z "${ID+x}" && -z "${PRETTY_NAME+x}" ]] || fail "detect_os leaked os-release globals on rocky"

  fixture="$tmp_dir/alpine"
  cat >"$fixture" <<'EOF'
ID=alpine
PRETTY_NAME="Alpine Linux v3.20"
EOF
  LUOPO_OS_RELEASE_FILE="$fixture"
  LUOPO_PKG_MGR_OVERRIDE=apk
  detect_os >/dev/null || fail "alpine detection failed"
  [[ "$LUOPO_OS_ID" == "alpine" && "$LUOPO_OS_FAMILY" == "alpine" ]] || fail "unexpected alpine result"

  fixture="$tmp_dir/arch"
  cat >"$fixture" <<'EOF'
ID=arch
PRETTY_NAME="Arch Linux"
EOF
  LUOPO_OS_RELEASE_FILE="$fixture"
  LUOPO_PKG_MGR_OVERRIDE=pacman
  detect_os >/dev/null || fail "arch detection failed"
  [[ "$LUOPO_OS_ID" == "arch" && "$LUOPO_OS_FAMILY" == "arch" ]] || fail "unexpected arch result"
)

test_ui_standalone_colors() (
  local output
  NO_COLOR=1
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/ui.sh"
  [[ -z "$gl_lv" && -z "$gl_hong" && -z "$gl_huang" && -z "$gl_hui" && -z "$gl_bai" && -z "$gl_kjlan" ]] || fail "colors must be empty under NO_COLOR=1"
  output="$(render_grouped_menu_rows "$gl_kjlan" '##|测试分类' '1|示例项|noop' '---')" || fail "render_grouped_menu_rows failed standalone"
  [[ "$output" == *"---- 测试分类 ----"* && "$output" == *"1.   示例项"* ]] || fail "unexpected grouped menu output: $output"
)

# Package manager test doubles are invoked dynamically by core/pkg.sh.
# shellcheck disable=SC2329
test_pkg_install() (
  local tmp_dir src dst update_count
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/pkg.sh"

  src="$tmp_dir/src.txt"
  dst="$tmp_dir/dst.txt"
  printf 'hello\n' >"$src"
  command install -m 0644 "$src" "$dst" || fail "POSIX install passthrough failed"
  [[ -f "$dst" && "$(<"$dst")" == "hello" ]] || fail "POSIX install did not copy file"

  LUOPO_PKG_MGR_OVERRIDE=apt
  apt-get() {
    printf '%s\n' "$*" >>"$tmp_dir/apt.log"
    return 0
  }
  luopo_install_package luopo_test_missing_pkg_1 luopo_test_missing_pkg_2 >/dev/null || fail "apt batch install failed"
  update_count="$(grep -c '^update -y$' "$tmp_dir/apt.log" || true)"
  [[ "$update_count" -eq 1 ]] || fail "expected exactly 1 apt-get update, got $update_count"
  grep -qxF 'install -y luopo_test_missing_pkg_1 luopo_test_missing_pkg_2' "$tmp_dir/apt.log" || fail "apt-get install was not batched"

  LUOPO_PKG_MGR_OVERRIDE=dnf
  LUOPO_OS_ID=fedora
  dnf() {
    printf '%s\n' "$*" >>"$tmp_dir/dnf.log"
    return 0
  }
  luopo_install_package luopo_test_missing_pkg_3 >/dev/null || fail "dnf install failed"
  if grep -q 'update' "$tmp_dir/dnf.log"; then
    fail "dnf package install must not run full system update"
  fi
  if grep -q 'epel-release' "$tmp_dir/dnf.log"; then
    fail "dnf on fedora must not install epel-release"
  fi
  grep -qxF 'install -y luopo_test_missing_pkg_3' "$tmp_dir/dnf.log" || fail "dnf install invocation mismatch"
)

# SSH helpers invoke these mocked commands inside the isolated subshell.
# shellcheck disable=SC2329
test_ssh_safe_config() (
  local tmp_dir detected open_line restart_line
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  mkdir -p "$tmp_dir/sshd_config.d" "$tmp_dir/ssh_config.d" "$tmp_dir/backups"
  cat >"$tmp_dir/sshd_config" <<'EOF'
#Port 22
PermitRootLogin no
EOF
  cat >"$tmp_dir/sshd_config.d/01-cloud.conf" <<'EOF'
PasswordAuthentication no
ClientAliveInterval 60
EOF
  cat >"$tmp_dir/ssh_config.d/client.conf" <<'EOF'
Host example
EOF

  LUOPO_SSHD_CONFIG_FILE="$tmp_dir/sshd_config"
  LUOPO_SSHD_DROPIN_DIR="$tmp_dir/sshd_config.d"
  LUOPO_BACKUP_DIR="$tmp_dir/backups"

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/firewall.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/ssh_system.sh"

  send_stats() { :; }
  id() { return 0; }
  passwd() { return 0; }
  open_port() { printf 'open_port:%s\n' "$*" >>"$tmp_dir/order.log"; }
  restart_ssh() {
    luopo_sshd_validate || return 1
    printf 'restart_ssh\n' >>"$tmp_dir/order.log"
  }

  detected="$(luopo_detect_ssh_port)" || fail "luopo_detect_ssh_port failed"
  [[ "$detected" == "22" ]] || fail "expected default SSH port 22, got $detected"

  add_sshpasswd root >/dev/null || fail "add_sshpasswd failed"
  [[ -f "$tmp_dir/ssh_config.d/client.conf" ]] || fail "add_sshpasswd deleted ssh_config.d/client.conf"
  grep -qxF 'PermitRootLogin yes' "$tmp_dir/sshd_config" || fail "PermitRootLogin not updated"
  grep -qxF 'PasswordAuthentication yes' "$tmp_dir/sshd_config" || fail "PasswordAuthentication not appended"
  grep -qxF '# [luopo-disabled] PasswordAuthentication no' "$tmp_dir/sshd_config.d/01-cloud.conf" || fail "conflicting drop-in directive was not commented"
  grep -qxF 'ClientAliveInterval 60' "$tmp_dir/sshd_config.d/01-cloud.conf" || fail "unrelated drop-in directive was lost"

  sshkey_on >/dev/null || fail "sshkey_on failed"
  [[ -f "$tmp_dir/ssh_config.d/client.conf" ]] || fail "sshkey_on deleted ssh_config.d/client.conf"
  grep -qxF 'PermitRootLogin prohibit-password' "$tmp_dir/sshd_config" || fail "sshkey_on did not update PermitRootLogin"
  grep -qxF 'PasswordAuthentication no' "$tmp_dir/sshd_config" || fail "sshkey_on did not disable password auth"

  : >"$tmp_dir/order.log"
  mock_sshd_ok() { return 0; }
  mock_sshd_fail() { return 1; }
  LUOPO_SSHD_VALIDATE_CMD=mock_sshd_ok
  new_ssh_port 2222 >/dev/null || fail "new_ssh_port 2222 failed"
  grep -qxF 'Port 2222' "$tmp_dir/sshd_config" || fail "Port 2222 not written"
  open_line="$(grep -n '^open_port:2222$' "$tmp_dir/order.log" | cut -d: -f1)"
  restart_line="$(grep -n '^restart_ssh$' "$tmp_dir/order.log" | cut -d: -f1)"
  [[ -n "$open_line" && -n "$restart_line" && "$open_line" -lt "$restart_line" ]] || fail "open_port must run before restart_ssh"

  LUOPO_SSHD_VALIDATE_CMD=mock_sshd_fail
  if new_ssh_port 3333 >/dev/null 2>&1; then
    fail "new_ssh_port should fail when sshd validation fails"
  fi
  grep -qxF 'Port 2222' "$tmp_dir/sshd_config" || fail "failed validation did not roll back sshd_config"
)

# Docker and iptables doubles verify rule insertion order without touching host state.
# shellcheck disable=SC2329
test_docker_user_ordering() (
  local tmp_dir ip proto drop_line lo_line allow_line est_line
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/firewall.sh"

  luopo_pkg_install() { :; }
  save_iptables_rules() { :; }
  iptables() {
    if [[ "$1" == "-C" ]]; then
      return 1
    fi
    printf '%s\n' "$*" >>"$tmp_dir/iptables.log"
    return 0
  }
  docker() {
    printf '172.18.0.2\n172.19.0.3\n'
  }

  luopo_docker_block_container_port web 203.0.113.10 >/dev/null || fail "multi-network block failed"
  for ip in 172.18.0.2 172.19.0.3; do
    for proto in tcp udp; do
      drop_line="$(grep -nFx -- "-I DOCKER-USER -p $proto -d $ip -j DROP" "$tmp_dir/iptables.log" | cut -d: -f1)"
      lo_line="$(grep -nFx -- "-I DOCKER-USER -p $proto -s 127.0.0.0/8 -d $ip -j ACCEPT" "$tmp_dir/iptables.log" | cut -d: -f1)"
      allow_line="$(grep -nFx -- "-I DOCKER-USER -p $proto -s 203.0.113.10 -d $ip -j ACCEPT" "$tmp_dir/iptables.log" | cut -d: -f1)"
      [[ -n "$drop_line" && -n "$lo_line" && -n "$allow_line" ]] || fail "missing DOCKER-USER rules for $ip/$proto"
      ((drop_line < lo_line && lo_line < allow_line)) || fail "rule insertion order inverted for $ip/$proto"
    done
    est_line="$(grep -nFx -- "-I DOCKER-USER -m conntrack --ctstate ESTABLISHED,RELATED -d $ip -j ACCEPT" "$tmp_dir/iptables.log" | cut -d: -f1)"
    [[ -n "$est_line" ]] || fail "missing ESTABLISHED,RELATED rule for $ip"
  done

  docker() {
    printf '\n'
  }
  luopo_docker_block_container_port hostapp 203.0.113.10 >/dev/null 2>&1 || fail "host-network container should return 0 cleanly"
)

# Mock crontab backs onto a temporary file inside the test subshell.
# shellcheck disable=SC2329
test_crontab_and_lazy_logger() (
  local tmp_dir cron_file
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT
  cron_file="$tmp_dir/crontab"

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/ssh_system.sh"

  crontab() {
    if [[ "${1:-}" == "-l" ]]; then
      [[ -f "$cron_file" ]] || return 1
      cat "$cron_file"
      return 0
    fi
    cp -f "$1" "$cron_file"
  }

  luopo_crontab_upsert 'job-a' '0 1 * * * job-a' || fail "initial crontab upsert failed"
  [[ "$(wc -l <"$cron_file" | tr -d '[:space:]')" -eq 1 ]] || fail "expected 1 cron line after insert"
  luopo_crontab_upsert 'job-a' '0 2 * * * job-a' || fail "second crontab upsert failed"
  [[ "$(wc -l <"$cron_file" | tr -d '[:space:]')" -eq 1 ]] || fail "crontab upsert duplicated entry"
  grep -qxF '0 2 * * * job-a' "$cron_file" || fail "crontab upsert did not update entry"
  luopo_crontab_remove_pattern 'job-a' || fail "crontab remove failed when deleting last line"
  [[ ! -s "$cron_file" ]] || fail "crontab file should be empty after removing last line"

  unset ACTION_LOG ERROR_LOG
  LUOPO_LOG_DIR="$tmp_dir/lazy_logs"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/logger.sh"
  [[ ! -d "$tmp_dir/lazy_logs" ]] || fail "sourcing logger.sh eagerly created log directory"
  log_action 'test-entry'
  [[ -f "$tmp_dir/lazy_logs/action.log" ]] || fail "log_action did not create action.log"
  grep -q 'test-entry' "$tmp_dir/lazy_logs/action.log" || fail "log_action did not record message"
)

test_global_function_uniqueness
test_os_detection
test_ui_standalone_colors
test_pkg_install
test_ssh_safe_config
test_docker_user_ordering
test_crontab_and_lazy_logger
printf '[PASS] core runtime checks passed\n'
