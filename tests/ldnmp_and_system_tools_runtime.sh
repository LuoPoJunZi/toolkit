#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  printf '[FAIL] %s\n' "$*" >&2
  exit 1
}

# Basic-tool installers must propagate remote script failures to their caller.
# shellcheck disable=SC2329
test_opencode_install_failure() (
  local temporary script_path=""
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/basic_tools/actions.sh"
  clear() { :; }
  send_stats() { :; }
  luopo_basic_tools_finish() { :; }
  luopo_install_package() { [[ "$1" == curl ]]; }
  curl() {
    while (($# > 0)); do
      if [[ "$1" == -o ]]; then
        script_path="$2"
        printf '#!/usr/bin/env bash\nexit 1\n' >"$script_path"
        return 0
      fi
      shift
    done
    return 1
  }

  if luopo_basic_tools_install_opencode >/dev/null 2>&1; then
    fail "opencode installer hid the remote script failure"
  fi
  [[ -n "$script_path" && ! -e "$script_path" ]] || fail "opencode installer left its temporary script"
)

# LDNMP guards, domain validation, and repeat confirmation tests run in isolation.
# shellcheck disable=SC2329
test_ldnmp_install_guard_and_domain_validation() (
  local tmp_dir conf_called=0 d
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/env.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/ui.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/runtime.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/ldnmp/menu.sh"

  LUOPO_WEB_ROOT="$tmp_dir/web"
  mkdir -p "$LUOPO_WEB_ROOT/conf.d" "$LUOPO_WEB_ROOT/html/exist.example.com"
  printf 'server {}\n' >"$LUOPO_WEB_ROOT/conf.d/exist.example.com.conf"

  root_use() { return 0; }
  send_stats() { :; }
  break_end() { :; }
  clear() { :; }
  check_disk_space() { return 0; }
  docker() {
    case "$1" in
      inspect) return 0 ;;
      *) return 0 ;;
    esac
  }
  install_ldnmp_conf() { conf_called=1; }

  luopo_ldnmp_install_all >/dev/null || fail "install_all failed when php already installed"
  [[ "$conf_called" == "0" ]] || fail "install_all called install_ldnmp_conf despite php already existing"

  for d in "../etc" "a/b" "a;id" "0" "" "bad domain"; do
    if luopo_ldnmp_validate_domain "$d"; then
      fail "validate_domain accepted unsafe input: $d"
    fi
  done
  for d in "example.com" "sub.example.com" "1.2.3.4" "::1"; do
    luopo_ldnmp_validate_domain "$d" || fail "validate_domain rejected valid input: $d"
  done

  yuming="exist.example.com"
  if repeat_add_yuming <<<'n' >/dev/null; then
    fail "repeat_add_yuming should cancel on n"
  fi
  [[ -f "$LUOPO_WEB_ROOT/conf.d/exist.example.com.conf" ]] || fail "cancelled repeat_add_yuming deleted site conf"
  [[ -d "$LUOPO_WEB_ROOT/html/exist.example.com" ]] || fail "cancelled repeat_add_yuming deleted site dir"
)

# Proxy unbound-variable fix, Stream validation/rollback, and restore rollback tests.
# shellcheck disable=SC2329
test_ldnmp_proxy_stream_and_restore() (
  local tmp_dir output nginx_test_ok=1
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/env.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/ui.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/runtime.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/ldnmp/menu.sh"

  LUOPO_WEB_ROOT="$tmp_dir/web"
  mkdir -p "$LUOPO_WEB_ROOT/conf.d" "$LUOPO_WEB_ROOT/stream.d"
  printf 'events {}\nhttp {}\n' >"$LUOPO_WEB_ROOT/nginx.conf"

  root_use() { return 0; }
  send_stats() { :; }
  break_end() { :; }
  clear() { :; }
  install_dependency() { return 0; }
  install_docker() { return 0; }
  install_certbot() { return 0; }
  install_ldnmp() { return 0; }
  ip_address() { ipv4_address="203.0.113.10"; }
  luopo_detect_ssh_port() { echo 22; }
  find_container_by_host_port() { docker_name=""; }
  close_port() { printf 'close:%s\n' "$1" >>"$tmp_dir/ports.log"; }
  luopo_ldnmp_proxy_site() {
    LUOPO_LAST_PROXY_HOST="127.0.0.1"
    LUOPO_LAST_PROXY_PORT="9099"
    return 0
  }
  docker() {
    case "$*" in
      "exec nginx nginx -t")
        ((nginx_test_ok == 1))
        ;;
      *) return 0 ;;
    esac
  }

  luopo_ldnmp_reverse_proxy_ip_port >/dev/null || fail "reverse_proxy_ip_port crashed under set -u"
  grep -qxF 'close:9099' "$tmp_dir/ports.log" || fail "reverse_proxy_ip_port did not close proxied local port"

  luopo_ldnmp_ensure_stream_block || fail "ensure_stream_block failed"
  grep -q 'include /etc/nginx/stream.d/\*.conf;' "$LUOPO_WEB_ROOT/nginx.conf" || fail "stream block missing"

  nginx_test_ok=0
  if luopo_ldnmp_stream_add tcp <<<$'bad_rule\n5000\n127.0.0.1:6000' >/dev/null 2>&1; then
    fail "stream_add succeeded despite failed nginx -t"
  fi
  [[ ! -f "$LUOPO_WEB_ROOT/stream.d/bad_rule.conf" ]] || fail "stream_add did not roll back invalid conf"

  nginx_test_ok=1
  luopo_ldnmp_stream_add tcp <<<$'db_proxy\n3307\n10.0.0.2:3306 10.0.0.3:3306' >/dev/null || fail "stream_add failed"
  grep -q 'server 10.0.0.2:3306;' "$LUOPO_WEB_ROOT/stream.d/db_proxy.conf" || fail "multi-backend 1 missing"
  grep -q 'server 10.0.0.3:3306;' "$LUOPO_WEB_ROOT/stream.d/db_proxy.conf" || fail "multi-backend 2 missing"
  output="$(luopo_ldnmp_stream_list)" || fail "stream_list failed"
  [[ "$output" == *"db_proxy"* && "$output" == *"3307"* ]] || fail "stream_list mismatch: $output"
  luopo_ldnmp_stream_delete <<<$'1\nn' >/dev/null || fail "stream_delete n cancel failed"
  [[ -f "$LUOPO_WEB_ROOT/stream.d/db_proxy.conf" ]] || fail "cancelled stream_delete removed rule"
  luopo_ldnmp_stream_delete <<<$'1\ny' >/dev/null || fail "stream_delete y failed"
  [[ ! -f "$LUOPO_WEB_ROOT/stream.d/db_proxy.conf" ]] || fail "stream_delete did not remove rule"

  # Corrupt archive must not remove existing web directory.
  printf 'keep\n' >"$LUOPO_WEB_ROOT/sentinel.txt"
  printf 'corrupt\n' >"$tmp_dir/bad.tar.gz"
  if luopo_ldnmp_restore_all <<<$'bad.tar.gz\ny' >/dev/null 2>&1; then
    fail "restore_all accepted corrupt archive"
  fi
  [[ "$(<"$LUOPO_WEB_ROOT/sentinel.txt")" == "keep" ]] || fail "corrupt restore damaged existing web root"

  # Valid gzip with failing extraction rolls back original directory.
  mkdir -p "$tmp_dir/stage/web"
  printf 'restored\n' >"$tmp_dir/stage/web/sentinel.txt"
  tar -czf "$tmp_dir/good.tar.gz" -C "$tmp_dir/stage" web
  tar() {
    if [[ "$1" == "-tzf" ]]; then
      return 0
    fi
    return 1
  }
  if luopo_ldnmp_restore_all <<<$'good.tar.gz\ny' >/dev/null 2>&1; then
    fail "restore_all hid extraction failure"
  fi
  [[ "$(<"$LUOPO_WEB_ROOT/sentinel.txt")" == "keep" ]] || fail "failed restore did not roll back original web root"
)

# BBR psABI detector and XanMod removal safety tests.
# shellcheck disable=SC2329
test_bbr_psabi_and_xanmod_guard() (
  local tmp_dir lvl
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/env.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/ui.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/runtime.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/bbr_management/menu.sh"

  printf 'flags : fpu sse2\n' >"$tmp_dir/v1"
  lvl="$(luopo_bbr_detect_x86_64_level "$tmp_dir/v1")"
  [[ "$lvl" == "1" ]] || fail "expected psABI v1, got $lvl"

  printf 'flags : cx16 lahf_lm popcnt sse4_1 sse4_2 ssse3\n' >"$tmp_dir/v2"
  lvl="$(luopo_bbr_detect_x86_64_level "$tmp_dir/v2")"
  [[ "$lvl" == "2" ]] || fail "expected psABI v2, got $lvl"

  printf 'flags : cx16 lahf_lm popcnt sse4_1 sse4_2 ssse3 avx avx2 bmi1 bmi2 f16c fma movbe xsave lzcnt\n' >"$tmp_dir/v3"
  lvl="$(luopo_bbr_detect_x86_64_level "$tmp_dir/v3")"
  [[ "$lvl" == "3" ]] || fail "expected psABI v3, got $lvl"

  root_use() { return 0; }
  luopo_bbr_finish() { :; }
  LUOPO_BOOT_DIR="$tmp_dir/boot"
  mkdir -p "$LUOPO_BOOT_DIR"
  touch "$LUOPO_BOOT_DIR/vmlinuz-6.12.0-xanmod1"
  if luopo_bbr_remove_xanmod </dev/null >/dev/null 2>&1; then
    fail "remove_xanmod should refuse to remove the last remaining kernel"
  fi
)

# System Tools safety fixes and EOF/0 handling across Level-3 submenus.
# shellcheck disable=SC2329
test_system_tools_safety_behaviors() (
  local tmp_dir output fn
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/env.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/ui.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/runtime.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/ldnmp/menu.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/system_tools/menu.sh"

  root_use() { return 0; }
  send_stats() { :; }
  break_end() { :; }
  press_enter() { :; }
  clear() { :; }
  luopo_install_package() { return 0; }
  check_crontab_installed() { return 0; }
  save_iptables_rules() { return 0; }
  install_docker() { return 0; }
  chmod() {
    printf '%s\n' "$*" >>"$tmp_dir/chmod.log"
    command chmod "$@"
  }

  # 1. modify_ssh_port_menu must not mutate sshd_config on render/exit.
  LUOPO_SSHD_CONFIG_FILE="$tmp_dir/sshd_config"
  printf '#Port 22\nPermitRootLogin yes\n' >"$LUOPO_SSHD_CONFIG_FILE"
  luopo_system_tools_modify_ssh_port_menu <<<0 >/dev/null || fail "modify_ssh_port_menu 0 failed"
  grep -qxF '#Port 22' "$LUOPO_SSHD_CONFIG_FILE" || fail "modify_ssh_port_menu mutated commented #Port 22 on render"

  # 2. iptables Option 4 must preserve SSH port 22 when #Port 22 is commented.
  iptables() { printf '%s\n' "$*" >>"$tmp_dir/ipt.log"; }
  luopo_system_tools_iptables_menu <<<$'4\ny\n0' >/dev/null || fail "iptables option 4 failed"
  grep -qxF -- '-A INPUT -p tcp --dport 22 -j ACCEPT' "$tmp_dir/ipt.log" || fail "iptables close-all dropped SSH port 22"

  # 3. Literal hosts delete preserves 127.0.0.1 localhost and treats dots literally.
  LUOPO_HOSTS_FILE="$tmp_dir/hosts"
  cat >"$LUOPO_HOSTS_FILE" <<'EOF'
127.0.0.1 localhost
1.2.3.4 a.b.com
1.2.3.4 axb.com
EOF
  if luopo_system_tools_hosts_delete_literal "localhost" >/dev/null 2>&1; then
    fail "hosts delete allowed deleting localhost"
  fi
  luopo_system_tools_hosts_delete_literal "a.b.com" || fail "literal hosts delete failed"
  grep -qxF '127.0.0.1 localhost' "$LUOPO_HOSTS_FILE" || fail "hosts delete removed localhost"
  grep -qxF '1.2.3.4 axb.com' "$LUOPO_HOSTS_FILE" || fail "hosts delete treated dot as regex wildcard"
  if grep -qF 'a.b.com' "$LUOPO_HOSTS_FILE"; then
    fail "hosts delete did not remove target entry"
  fi

  # 4. fstab cleanup removes matching UUID or mountpoint.
  LUOPO_FSTAB_FILE="$tmp_dir/fstab"
  cat >"$LUOPO_FSTAB_FILE" <<'EOF'
UUID=keep-uuid / ext4 defaults 0 1
UUID=drop-uuid /mnt/sdb1 ext4 defaults,nofail 0 2
EOF
  luopo_system_tools_fstab_remove_entry "drop-uuid" "/mnt/sdb1" || fail "fstab_remove_entry failed"
  grep -q 'keep-uuid' "$LUOPO_FSTAB_FILE" || fail "fstab cleanup removed unrelated root entry"
  if grep -q 'drop-uuid' "$LUOPO_FSTAB_FILE"; then
    fail "fstab cleanup left stale UUID"
  fi

  # 5. rsync_tasks & ssh_manager enforce chmod 600, reject '|', cancel on 0, delete atomically.
  LUOPO_RSYNC_CONFIG_FILE="$tmp_dir/rsync.conf"
  LUOPO_RSYNC_KEY_DIR="$tmp_dir/rsync_keys"
  mkdir -p "$LUOPO_RSYNC_KEY_DIR"
  touch "$LUOPO_RSYNC_CONFIG_FILE"
  if luopo_system_tools_rsync_add_task "$LUOPO_RSYNC_CONFIG_FILE" "$LUOPO_RSYNC_KEY_DIR" <<<$'bad|name\n/src\nroot\n1.2.3.4\n/dst\n22\n1\npw\n1' >/dev/null 2>&1; then
    fail "rsync_add_task accepted delimiter |"
  fi
  luopo_system_tools_rsync_add_task "$LUOPO_RSYNC_CONFIG_FILE" "$LUOPO_RSYNC_KEY_DIR" <<<$'job1\n/src\nroot\n1.2.3.4\n/dst\n22\n1\npw\n1' >/dev/null || fail "rsync_add_task failed"
  grep -q "600 $LUOPO_RSYNC_CONFIG_FILE" "$tmp_dir/chmod.log" || fail "rsync config not chmod 600"
  luopo_system_tools_rsync_delete_task "$LUOPO_RSYNC_CONFIG_FILE" "$LUOPO_RSYNC_KEY_DIR" <<<'0' >/dev/null || fail "rsync delete 0 cancel failed"
  [[ -s "$LUOPO_RSYNC_CONFIG_FILE" ]] || fail "rsync delete 0 removed entry"
  luopo_system_tools_rsync_delete_task "$LUOPO_RSYNC_CONFIG_FILE" "$LUOPO_RSYNC_KEY_DIR" <<<$'1\ny' >/dev/null || fail "rsync delete 1 y failed"
  [[ ! -s "$LUOPO_RSYNC_CONFIG_FILE" ]] || fail "rsync delete did not remove task"

  LUOPO_SSH_CONN_FILE="$tmp_dir/ssh.conf"
  LUOPO_SSH_CONN_KEY_DIR="$tmp_dir/ssh_keys"
  mkdir -p "$LUOPO_SSH_CONN_KEY_DIR"
  touch "$LUOPO_SSH_CONN_FILE"
  if luopo_system_tools_ssh_add_connection "$LUOPO_SSH_CONN_FILE" "$LUOPO_SSH_CONN_KEY_DIR" <<<$'bad|srv\n1.2.3.4\nroot\n22\n1\npw' >/dev/null 2>&1; then
    fail "ssh_add_connection accepted delimiter |"
  fi
  luopo_system_tools_ssh_add_connection "$LUOPO_SSH_CONN_FILE" "$LUOPO_SSH_CONN_KEY_DIR" <<<$'srv1\n1.2.3.4\nroot\n22\n1\npw' >/dev/null || fail "ssh_add_connection failed"
  grep -q "600 $LUOPO_SSH_CONN_FILE" "$tmp_dir/chmod.log" || fail "ssh config not chmod 600"
  luopo_system_tools_ssh_delete_connection "$LUOPO_SSH_CONN_FILE" "$LUOPO_SSH_CONN_KEY_DIR" <<<'0' >/dev/null || fail "ssh delete 0 cancel failed"
  [[ -s "$LUOPO_SSH_CONN_FILE" ]] || fail "ssh delete 0 removed entry"

  # 6. clamav_scan distinguishes exit 1 (malware found) from exit 2 (error).
  mkdir -p "$tmp_dir/scandir"
  docker() { return 1; }
  output="$(luopo_system_tools_clamav_scan "$tmp_dir/scandir")" || fail "clamav_scan aborted on exit 1"
  [[ "$output" == *"发现可疑/病毒文件"* ]] || fail "clamav_scan did not warn on exit 1: $output"
  docker() { return 2; }
  if luopo_system_tools_clamav_scan "$tmp_dir/scandir" >/dev/null 2>&1; then
    fail "clamav_scan hid exit code 2 failure"
  fi

  # 7. Level-3 submenu EOF and 0-return sweep.
  LUOPO_WEB_ROOT="$tmp_dir/web"
  LUOPO_SYS_BACKUP_DIR="$tmp_dir/sysbak"
  mkdir -p "$LUOPO_WEB_ROOT/conf.d" "$LUOPO_WEB_ROOT/certs" "$LUOPO_WEB_ROOT/stream.d" "$LUOPO_SYS_BACKUP_DIR"
  docker() { return 1; }
  nginx_install_status() { return 0; }
  ldnmp_install_status() { return 0; }
  check_docker_image_update() { update_status=""; }
  curl() { return 1; }
  iptables() { return 0; }
  crontab() { return 0; }
  lsblk() { return 0; }
  luopo_system_tools_current_swap_info() { printf '0M/0M (0%%)\n'; }
  luopo_system_tools_print_user_table() { :; }
  current_timezone() { printf 'UTC\n'; }
  for fn in \
    luopo_ldnmp_stream_proxy \
    luopo_ldnmp_site_status \
    luopo_ldnmp_security \
    luopo_ldnmp_optimization \
    luopo_ldnmp_update_menu \
    luopo_system_tools_swap_menu \
    luopo_system_tools_network_priority_menu \
    luopo_system_tools_user_management_menu \
    luopo_system_tools_iptables_menu \
    luopo_system_tools_sshkey_menu \
    luopo_system_tools_change_hostname_menu \
    luopo_system_tools_crontab_menu \
    luopo_system_tools_hosts_menu \
    luopo_system_tools_traffic_shutdown_menu \
    luopo_system_tools_fail2ban_menu \
    luopo_system_tools_switch_mirror_menu \
    luopo_system_tools_dns_menu \
    luopo_system_tools_network_card_menu \
    luopo_system_tools_log_menu \
    luopo_system_tools_env_menu \
    luopo_system_tools_shell_theme_menu \
    luopo_system_tools_language_menu \
    luopo_system_tools_timezone_menu \
    luopo_system_tools_privacy_menu \
    luopo_system_tools_backup_menu \
    luopo_system_tools_trash_menu \
    luopo_system_tools_file_menu \
    luopo_system_tools_rsync_menu \
    luopo_system_tools_ssh_manager_menu \
    luopo_system_tools_clamav_menu \
    luopo_system_tools_disk_manager_menu \
    luopo_system_tools_reinstall_menu \
    luopo_system_tools_kernel_optimize_menu; do
    "$fn" </dev/null >/dev/null || fail "$fn failed on EOF"
    "$fn" <<<0 >/dev/null || fail "$fn failed on 0"
  done
)

test_opencode_install_failure
test_ldnmp_install_guard_and_domain_validation
test_ldnmp_proxy_stream_and_restore
test_bbr_psabi_and_xanmod_guard
test_system_tools_safety_behaviors
printf '[PASS] ldnmp and system tools runtime checks passed\n'
