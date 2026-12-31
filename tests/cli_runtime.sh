#!/usr/bin/env bash
# Test functions intentionally run in subshells (...) to isolate globals and mocks.
# shellcheck disable=SC2030,SC2031
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  printf '[FAIL] %s\n' "$*" >&2
  exit 1
}

test_cli_modes() (
  local version output help_out k_out status=0 tmp_dir
  version="$(tr -d '[:space:]' <"$ROOT_DIR/VERSION")"

  output="$(bash "$ROOT_DIR/toolkit.sh" version)" || fail "toolkit.sh version failed"
  [[ "$output" == "LuoPo VPS Toolkit v${version}" ]] || fail "unexpected version output: $output"

  output="$(bash "$ROOT_DIR/toolkit.sh" --version)" || fail "toolkit.sh --version failed"
  [[ "$output" == "LuoPo VPS Toolkit v${version}" ]] || fail "unexpected --version output: $output"

  help_out="$(bash "$ROOT_DIR/toolkit.sh" help)" || fail "toolkit.sh help failed"
  [[ "$help_out" == *"---- 基础与系统 ----"* && "$help_out" == *"z install"* && "$help_out" == *"z app"* ]] || fail "help output missing expected sections"

  output="$(bash "$ROOT_DIR/toolkit.sh" --lang en version)" || fail "--lang en version failed"
  [[ "$output" == "LuoPo VPS Toolkit v${version}" ]] || fail "unexpected --lang en version output: $output"

  output="$(bash "$ROOT_DIR/toolkit.sh" en help)" || fail "en help failed"
  [[ "$output" == *"---- 基础与系统 ----"* ]] || fail "en help output missing expected header"

  k_out="$(
    # shellcheck disable=SC1091
    source "$ROOT_DIR/lang/zh_CN.sh"
    # shellcheck disable=SC1091
    source "$ROOT_DIR/core/menu.sh"
    # shellcheck disable=SC1091
    source "$ROOT_DIR/modules/luopo/system_tools/helpers/rendering.sh"
    send_stats() { :; }
    k_info
  )" || fail "k_info failed"
  [[ "$k_out" == "$help_out" ]] || fail "k_info diverged from luopo_cli_print_help"

  if bash "$ROOT_DIR/toolkit.sh" unknown_cmd_xyz >/dev/null 2>&1; then
    fail "unknown CLI command should return non-zero"
  else
    status=$?
  fi
  [[ "$status" -eq 2 ]] || fail "expected exit status 2 for unknown command, got $status"

  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT
  output="$(HOME="$tmp_dir" bash "$ROOT_DIR/toolkit.sh" rsync_run task42 2>&1 || true)"
  [[ "$output" == *"请输入有效编号"* ]] || fail "rsync_run did not dispatch to native rsync runner: $output"
)

# CLI routing assertions replace root checks and target handlers in an isolated subshell.
# shellcheck disable=SC2329
test_cli_dispatch_routing() (
  local out status=0

  # shellcheck disable=SC1091
  source "$ROOT_DIR/lang/zh_CN.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/menu.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/cli.sh"

  require_root() { :; }
  entry_load_module() { printf 'LOAD=%s\n' "$2"; }
  entry_system_info() { printf 'INFO\n'; }
  entry_system_update() { printf 'UPDATE\n'; }
  entry_system_cleanup() { printf 'CLEAN\n'; }
  entry_docker_management() { printf 'DOCKER\n'; }
  entry_uninstall() { printf 'TOOLKIT_UNINSTALL\n'; }
  luopo_pkg_install() { printf 'PKG_INSTALL=%s\n' "$*"; }
  luopo_pkg_remove() { printf 'PKG_REMOVE=%s\n' "$*"; }
  install_docker() { printf 'DOCKER_INSTALL\n'; }
  container_manager_menu() { printf 'DOCKER_PS\n'; }
  image_manager_menu() { printf 'DOCKER_IMG\n'; }
  luopo_app_marketplace_menu() { printf 'APP_MENU\n'; }
  luopo_app_marketplace_dispatch_choice() { printf 'APP_ID=%s\n' "$1"; }
  luopo_app_marketplace_load_native_apps() { :; }
  luopo_app_marketplace_portainer_menu() { printf 'APP_SLUG=portainer\n'; }
  luopo_app_marketplace_frps_menu() { printf 'APP_SLUG=frps\n'; }
  luopo_app_marketplace_frpc_menu() { printf 'APP_SLUG=frpc\n'; }
  add_swap() { printf 'SWAP=%s\n' "$1"; }
  new_ssh_port() { printf 'SSH_PORT=%s\n' "$1"; }
  set_timedate() { printf 'TZ=%s\n' "$1"; }
  luopo_service_ctl() { printf 'SVC=%s\n' "$*"; }

  out="$(luopo_dispatch_cli info)" || fail "dispatch info failed"
  [[ "$out" == "INFO" ]] || fail "unexpected info route: $out"

  out="$(luopo_dispatch_cli update)" || fail "dispatch update failed"
  [[ "$out" == "UPDATE" ]] || fail "unexpected update route: $out"

  out="$(luopo_dispatch_cli clean)" || fail "dispatch clean failed"
  [[ "$out" == "CLEAN" ]] || fail "unexpected clean route: $out"

  out="$(luopo_dispatch_cli install pkg1 pkg2)" || fail "dispatch install failed"
  [[ "$out" == "PKG_INSTALL=pkg1 pkg2" ]] || fail "unexpected install route: $out"

  out="$(luopo_dispatch_cli remove pkg1)" || fail "dispatch remove failed"
  [[ "$out" == "PKG_REMOVE=pkg1" ]] || fail "unexpected remove route: $out"

  out="$(luopo_dispatch_cli uninstall pkg1)" || fail "dispatch uninstall pkg failed"
  [[ "$out" == "PKG_REMOVE=pkg1" ]] || fail "uninstall <pkg> should remove package: $out"

  out="$(luopo_dispatch_cli uninstall)" || fail "dispatch uninstall toolkit failed"
  [[ "$out" == "TOOLKIT_UNINSTALL" ]] || fail "bare uninstall should uninstall toolkit: $out"

  out="$(luopo_dispatch_cli 88)" || fail "dispatch 88 failed"
  [[ "$out" == "TOOLKIT_UNINSTALL" ]] || fail "unexpected 88 route: $out"

  out="$(luopo_dispatch_cli docker)" || fail "dispatch docker failed"
  [[ "$out" == "DOCKER" ]] || fail "unexpected docker route: $out"

  out="$(luopo_dispatch_cli docker install)" || fail "dispatch docker install failed"
  [[ "$out" == "DOCKER_INSTALL" ]] || fail "unexpected docker install route: $out"

  out="$(luopo_dispatch_cli docker ps)" || fail "dispatch docker ps failed"
  [[ "$out" == $'LOAD=docker_manager\nDOCKER_PS' ]] || fail "unexpected docker ps route: $out"

  out="$(luopo_dispatch_cli docker img)" || fail "dispatch docker img failed"
  [[ "$out" == $'LOAD=docker_manager\nDOCKER_IMG' ]] || fail "unexpected docker img route: $out"

  out="$(luopo_dispatch_cli app)" || fail "dispatch app failed"
  [[ "$out" == $'LOAD=luopo_app_marketplace_menu\nAPP_MENU' ]] || fail "unexpected app route: $out"

  out="$(luopo_dispatch_cli app 10)" || fail "dispatch app 10 failed"
  [[ "$out" == $'LOAD=luopo_app_marketplace_menu\nAPP_ID=10' ]] || fail "unexpected app 10 route: $out"

  out="$(luopo_dispatch_cli app portainer)" || fail "dispatch app portainer failed"
  [[ "$out" == $'LOAD=luopo_app_marketplace_menu\nAPP_SLUG=portainer' ]] || fail "unexpected app portainer route: $out"

  out="$(luopo_dispatch_cli frps)" || fail "dispatch frps failed"
  [[ "$out" == $'LOAD=luopo_app_marketplace_menu\nAPP_SLUG=frps' ]] || fail "unexpected frps route: $out"

  out="$(luopo_dispatch_cli frpc)" || fail "dispatch frpc failed"
  [[ "$out" == $'LOAD=luopo_app_marketplace_menu\nAPP_SLUG=frpc' ]] || fail "unexpected frpc route: $out"

  out="$(luopo_dispatch_cli swap 2048)" || fail "dispatch swap 2048 failed"
  [[ "$out" == "SWAP=2048" ]] || fail "unexpected swap route: $out"

  out="$(luopo_dispatch_cli ssh 2222)" || fail "dispatch ssh 2222 failed"
  [[ "$out" == "SSH_PORT=2222" ]] || fail "unexpected ssh route: $out"

  out="$(luopo_dispatch_cli time Asia/Shanghai)" || fail "dispatch time failed"
  [[ "$out" == $'LOAD=luopo_system_tools_menu\nTZ=Asia/Shanghai' ]] || fail "unexpected time route: $out"

  out="$(luopo_dispatch_cli start sshd)" || fail "dispatch start sshd failed"
  [[ "$out" == "SVC=start sshd" ]] || fail "unexpected start sshd route: $out"

  declare -gA LUOPO_APP_MARKETPLACE_ROUTES=([10]='panels|luopo_app_marketplace_portainer_menu')
  if luopo_dispatch_cli app 999 >/dev/null 2>&1; then
    fail "unknown app number should return non-zero"
  else
    status=$?
  fi
  [[ "$status" -eq 2 ]] || fail "unknown app number returned status $status"
)

test_install_sync_and_legacy_k() (
  local tmp_dir src_dir dst_dir bin_dir k_other k_owned k_link
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  src_dir="$tmp_dir/src"
  dst_dir="$tmp_dir/install"
  bin_dir="$tmp_dir/bin"
  mkdir -p "$src_dir/core" "$src_dir/vendor" "$dst_dir/core" "$dst_dir/data/state" "$bin_dir"

  printf '#!/usr/bin/env bash\n' >"$src_dir/toolkit.sh"
  printf '#!/usr/bin/env bash\n' >"$src_dir/core/new.sh"
  printf 'secret\n' >"$src_dir/AGENTS.md"
  printf 'secret\n' >"$src_dir/LOCAL_WORK_MEMORY.md"
  printf 'secret\n' >"$src_dir/LOCAL_SESSION_MEMORY.md"
  printf 'secret\n' >"$src_dir/kejilion_upstream.sh"
  printf 'secret\n' >"$src_dir/vendor/luopo.sh"

  printf 'stale\n' >"$dst_dir/core/obsolete.sh"
  printf 'keep\n' >"$dst_dir/data/state/keep.txt"

  k_other="$bin_dir/k_other"
  k_owned="$bin_dir/k_owned"
  k_link="$bin_dir/k_link"
  printf '#!/bin/sh\nexec kubectl "$@"\n' >"$k_other"
  printf '#!/bin/sh\nexec bash /opt/luopo-toolkit/toolkit.sh "$@"\n' >"$k_owned"
  ln -s /opt/luopo-toolkit/toolkit.sh "$k_link" 2>/dev/null || true

  # shellcheck disable=SC1091
  source "$ROOT_DIR/install.sh"
  SOURCE_DIR="$src_dir"
  INSTALL_DIR="$dst_dir"
  BIN_PATH="$bin_dir/z"
  LUOPO_LEGACY_K_PATHS="$k_other $k_owned $k_link"

  sync_project_files || fail "sync_project_files failed"
  [[ -f "$dst_dir/core/new.sh" ]] || fail "sync_project_files missed new file"
  [[ ! -e "$dst_dir/core/obsolete.sh" ]] || fail "sync_project_files left stale file"
  [[ -f "$dst_dir/data/state/keep.txt" ]] || fail "sync_project_files deleted runtime state"
  for excluded in AGENTS.md LOCAL_WORK_MEMORY.md LOCAL_SESSION_MEMORY.md kejilion_upstream.sh vendor/luopo.sh; do
    [[ ! -e "$dst_dir/$excluded" ]] || fail "sync_project_files leaked excluded file: $excluded"
  done

  cleanup_legacy_k_launchers || fail "cleanup_legacy_k_launchers failed"
  [[ -f "$k_other" ]] || fail "cleanup_legacy_k_launchers deleted unrelated kubectl wrapper"
  [[ ! -e "$k_owned" ]] || fail "cleanup_legacy_k_launchers kept owned wrapper"
  if [[ -L "$k_link" ]]; then
    fail "cleanup_legacy_k_launchers kept owned symlink"
  fi
)

# Lifecycle test doubles avoid network access and host deletion.
# shellcheck disable=SC2329
test_self_update_uninstall_diagnose() (
  local tmp_dir bin_dir inst_dir k_other k_owned shortcut archive archive_entries log_dir
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  bin_dir="$tmp_dir/bin"
  inst_dir="$tmp_dir/toolkit"
  log_dir="$tmp_dir/logs"
  mkdir -p "$bin_dir" "$inst_dir" "$log_dir"

  # Test run_bootstrap_update sets AUTO_LAUNCH=0.
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/self_update.sh"
  curl() {
    local out_file=""
    while (($# > 0)); do
      if [[ "$1" == "-o" ]]; then
        shift
        out_file="$1"
      fi
      shift
    done
    cat >"$out_file" <<EOF
#!/usr/bin/env bash
printf 'AUTO_LAUNCH=%s\n' "\${AUTO_LAUNCH:-unset}" >"$tmp_dir/bootstrap.env"
EOF
  }
  run_bootstrap_update >/dev/null || fail "run_bootstrap_update failed"
  [[ "$(<"$tmp_dir/bootstrap.env")" == "AUTO_LAUNCH=0" ]] || fail "run_bootstrap_update did not set AUTO_LAUNCH=0"

  # Test uninstall_toolkit cancel, EOF, and confirmed cleanup.
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/uninstall.sh"
  LUOPO_INSTALL_DIR="$inst_dir"
  LUOPO_BIN_PATH="$bin_dir/z"
  LUOPO_UNINSTALL_NO_EXIT=1
  k_other="$bin_dir/k_other"
  k_owned="$bin_dir/k_owned"
  shortcut="$bin_dir/z_alias"
  printf '#!/bin/sh\nexec bash %s/toolkit.sh "$@"\n' "$inst_dir" >"$bin_dir/z"
  printf '#!/bin/sh\nexec kubectl "$@"\n' >"$k_other"
  printf '#!/bin/sh\nexec bash /opt/luopo-toolkit/toolkit.sh "$@"\n' >"$k_owned"
  ln -s "$bin_dir/z" "$shortcut" 2>/dev/null || true
  LUOPO_LEGACY_K_PATHS="$k_other $k_owned"

  uninstall_toolkit <<<"n" >/dev/null || fail "uninstall cancel on n failed"
  [[ -d "$inst_dir" && -f "$bin_dir/z" ]] || fail "cancelled uninstall removed files"

  uninstall_toolkit </dev/null >/dev/null || fail "uninstall cancel on EOF failed"
  [[ -d "$inst_dir" && -f "$bin_dir/z" ]] || fail "EOF uninstall removed files"

  uninstall_toolkit <<<"Y" >/dev/null || fail "confirmed uninstall failed"
  [[ ! -e "$bin_dir/z" && ! -d "$inst_dir" ]] || fail "confirmed uninstall left launcher or install dir"
  [[ -f "$k_other" ]] || fail "uninstall deleted unrelated binary"
  [[ ! -e "$k_owned" ]] || fail "uninstall kept owned legacy k script"
  if [[ -L "$shortcut" ]]; then
    fail "uninstall kept custom shortcut symlink"
  fi

  # Test collect_diagnostics creates a valid archive containing action.log.
  printf 'hello-diag\n' >"$log_dir/action.log"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/core/diagnose.sh"
  LUOPO_BACKUP_DIR="$tmp_dir/out"
  ACTION_LOG="$log_dir/action.log"
  ERROR_LOG="$log_dir/error.log"
  collect_diagnostics >/dev/null || fail "collect_diagnostics failed"
  archive="$(find "$tmp_dir/out" -name 'toolkit-diagnostics-*.tar.gz' -print -quit)"
  [[ -n "$archive" && -f "$archive" ]] || fail "diagnostics archive not created"
  archive_entries="$(tar -tzf "$archive")" || fail "diagnostics archive is unreadable"
  [[ "$archive_entries" == *"action.log"* && "$archive_entries" == *"system-summary.txt"* ]] || fail "diagnostics archive missing expected entries: $archive_entries"
)

# Mock free validates LC_ALL=C locale isolation and ARM64 CPU parsing.
# shellcheck disable=SC2329
test_system_info_module() (
  local tmp_dir mem_out cpu_out out_zh out_en
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/system_info.sh"

  free() {
    if [[ "${LC_ALL:-}" == "C" ]]; then
      printf '              total        used        free\n'
      printf 'Mem:           2048        1024        1024\n'
      printf 'Swap:          1024         256         768\n'
    else
      printf '内存：         2048        1024        1024\n'
      printf '交换：         1024         256         768\n'
    fi
  }
  mem_out="$(luopo_sysinfo_mem_info)" || fail "luopo_sysinfo_mem_info failed"
  [[ "$mem_out" == "1024M/2048M (50.00%)|256M/1024M (25.00%)" ]] || fail "unexpected mem_out: $mem_out"

  printf 'processor\t: 0\nModel\t\t: Neoverse-N1\n' >"$tmp_dir/cpuinfo"
  LUOPO_CPUINFO_FILE="$tmp_dir/cpuinfo"
  cpu_out="$(luopo_sysinfo_cpu_model)" || fail "luopo_sysinfo_cpu_model failed"
  [[ "$cpu_out" == "Neoverse-N1" ]] || fail "unexpected ARM64 CPU model: $cpu_out"

  LUOPO_SYSINFO_SKIP_NETWORK=1
  LUOPO_SYSINFO_SAMPLE_DELAY=0
  out_zh="$(LANG_CHOICE=zh show_system_info)" || fail "show_system_info zh failed"
  [[ "$out_zh" == *"========================================"* && "$out_zh" == *"---- 系统信息 ----"* && "$out_zh" == *"Neoverse-N1"* ]] || fail "unexpected zh system_info output"

  out_en="$(LANG_CHOICE=en show_system_info)" || fail "show_system_info en failed"
  [[ "$out_en" == *"========================================"* && "$out_en" == *"---- System Info ----"* && "$out_en" == *"---- Hardware & Resources ----"* ]] || fail "unexpected en system_info output"
)

test_cli_modes
test_cli_dispatch_routing
test_install_sync_and_legacy_k
test_self_update_uninstall_diagnose
test_system_info_module
printf '[PASS] cli runtime checks passed\n'
