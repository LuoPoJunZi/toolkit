#!/usr/bin/env bash
# Test functions intentionally run in subshells (...) to isolate globals and mocks.
# shellcheck disable=SC2030,SC2031
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT_DIR/modules/luopo/app_marketplace/actions.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/modules/luopo/app_marketplace/native/ports.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/modules/luopo/app_marketplace/native/common.sh"

fail() {
  printf '[FAIL] %s\n' "$*" >&2
  exit 1
}

# Test doubles intercept socket probes; no host ports are used.
# shellcheck disable=SC2329
test_ports() (
  local temporary output port
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT
  gl_hong='' gl_bai=''
  ss() {
    if [[ ! -f "$temporary/probed" ]]; then
      touch "$temporary/probed"
      printf 'tcp LISTEN 0 128 *:8080 *:*\n'
    fi
  }
  output="$(luopo_app_marketplace_native_prompt_port 8080 <<<$'8080\n8081' 2>"$temporary/errors")" || fail "valid port selection failed"
  [[ "$output" == 8081 ]] || fail "port-conflict diagnostics contaminated the selected port"
  [[ -s "$temporary/errors" ]] || fail "port conflict was not explained"

  ss() { :; }
  output="$(luopo_app_marketplace_native_prompt_port 8080 <<<$'abc\n-1\n65536\n1.5\n999999999999\n00080' 2>"$temporary/errors")" || fail "port validation failed"
  [[ "$output" == 80 ]] || fail "invalid ports were accepted or leading zeros were not normalized"
  for port in 1 65535; do
    output="$(luopo_app_marketplace_native_prompt_port "$port" <<<'')" || fail "default port failed"
    [[ "$output" == "$port" ]] || fail "port boundary was rejected"
  done
  if output="$(luopo_app_marketplace_native_prompt_port 8080 <<<0)"; then
    fail "zero must cancel port selection"
  fi
  [[ -z "$output" ]] || fail "cancel returned a port"
  if output="$(luopo_app_marketplace_native_prompt_port 8080 </dev/null)"; then
    fail "EOF must cancel port selection"
  fi
  [[ -z "$output" ]] || fail "EOF returned a port"

  ss() { return 1; }
  if output="$(luopo_app_marketplace_native_prompt_port 8080 <<<8080 2>"$temporary/errors")"; then
    fail "failed socket inspection was treated as an available port"
  fi
  [[ -z "$output" && -s "$temporary/errors" ]] || fail "socket inspection failure was not reported"

  command() {
    if [[ "$*" == '-v ss' ]]; then
      return 1
    fi
    builtin command "$@"
  }
  netstat() { printf 'tcp 0 0 0.0.0.0:8080 0.0.0.0:* LISTEN\n'; }
  output="$(luopo_app_marketplace_native_prompt_port 8080 <<<$'8080\n18080' 2>"$temporary/errors")" || fail "netstat fallback failed"
  [[ "$output" == 18080 ]] || fail "fallback probe did not match exact ports"
  command() {
    if [[ "$*" == '-v ss' || "$*" == '-v netstat' ]]; then
      return 1
    fi
    builtin command "$@"
  }
  if output="$(luopo_app_marketplace_native_prompt_port 8080 <<<8080 2>"$temporary/errors")"; then
    fail "missing socket tools were silently ignored"
  fi
)

# Replace Docker and data-directory helpers only in this subprocess.
# shellcheck disable=SC2329
test_port_persistence() (
  local temporary port_file output
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT
  LUOPO_APP_MARKETPLACE_STATE_FILE="$temporary/appno.txt"
  port_file="$(luopo_app_marketplace_native_app_port_file demo)"
  luopo_app_marketplace_native_app_store_port demo 08080 || fail "port saving failed"
  [[ "$(<"$port_file")" == 8080 ]] || fail "saved port was not normalized"
  if luopo_app_marketplace_native_app_store_port demo invalid; then
    fail "invalid port was saved"
  fi
  [[ "$(<"$port_file")" == 8080 ]] || fail "invalid save overwrote the previous port"
  printf 'corrupt\n' >"$port_file"
  docker() {
    [[ "$*" == 'port demo' ]] || fail "unexpected Docker operation in port test: $*"
    printf '80/tcp -> [::]:9090\n80/tcp -> 0.0.0.0:9090\n'
  }
  output="$(luopo_app_marketplace_native_app_effective_port demo)" || fail "corrupt saved-port fallback failed"
  [[ "$output" == 9090 ]] || fail "detected port was not used"
  mv() { return 1; }
  if luopo_app_marketplace_native_app_store_port demo 8081; then
    fail "failed port-file replacement reported success"
  fi
  [[ "$(<"$port_file")" == corrupt ]] || fail "failed port save damaged the old file"
  [[ -z "$(find "$temporary" -name '*.tmp.*' -print)" ]] || fail "failed port save left temporary files"
)

# Dependency preparation is invoked conditionally by the menu, disabling set -e.
# shellcheck disable=SC2329
test_runtime_failure() (
  local temporary dependency_stage output
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT
  LUOPO_APP_MARKETPLACE_STATE_FILE="$temporary/appno.txt"
  install_docker() {
    printf 'docker-runtime\n' >>"$temporary/calls"
    [[ "$dependency_stage" != docker ]]
  }
  docker() {
    printf 'daemon\n' >>"$temporary/calls"
    [[ "$dependency_stage" != daemon ]]
  }
  for dependency_stage in docker daemon; do
    : >"$temporary/calls"
    if output="$(luopo_app_marketplace_native_install_docker_runtime 2>&1)"; then
      fail "runtime preparation hid failure: $dependency_stage"
    fi
    [[ -n "$output" ]] || fail "runtime failure lacked diagnostics: $dependency_stage"
    if [[ "$dependency_stage" == docker ]] && grep -qxF daemon "$temporary/calls"; then
      fail "daemon probe continued after Docker installation failure"
    fi
  done
)

# Exact container inspection must not enumerate or regex-match other names.
# shellcheck disable=SC2329
test_container_state() (
  local container_state output
  docker() {
    [[ "$*" == 'inspect --type container demo.app' ]] || fail "container status enumerated unrelated containers"
    [[ "$container_state" == installed ]]
  }
  container_state=installed
  output="$(luopo_app_marketplace_native_app_state demo.app)"
  [[ "$output" == 已安装 ]] || fail "existing container was not recognized"
  container_state=missing
  output="$(luopo_app_marketplace_native_app_state demo.app)"
  [[ "$output" == 未安装 ]] || fail "missing container was marked installed"
)

# Indirect application callbacks record their order instead of mutating Docker.
# shellcheck disable=SC2329
test_application_actions() (
  local temporary stage action mode output expected
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT
  record() {
    printf '%s\n' "$1" >>"$temporary/calls"
    [[ "$stage" != "$1" ]]
  }
  clear() {
    ((frame_count += 1))
    ((frame_count <= 3)) || fail "application menu kept redrawing after input ended"
  }
  break_end() { :; }
  send_stats() { :; }
  ui_confirm_yn() {
    record confirm
    return 0
  }
  luopo_app_marketplace_bootstrap() { :; }
  luopo_app_marketplace_native_app_state() { printf '未安装\n'; }
  luopo_app_marketplace_native_prompt_port() {
    record prompt || return 1
    printf '8080\n'
  }
  luopo_app_marketplace_native_app_effective_port() { printf '8080\n'; }
  luopo_app_marketplace_native_install_docker_runtime() { record runtime; }
  luopo_app_marketplace_native_app_store_port() { record store; }
  luopo_app_marketplace_native_add_app_id() { record marker; }
  luopo_app_marketplace_native_remove_app_id() { record remove-marker; }
  luopo_app_marketplace_native_app_port_file() { printf '%s/port\n' "$temporary"; }
  luopo_app_marketplace_native_show_access() { record access; }
  docker() {
    [[ "$*" == 'pull demo/image' ]] || fail "unexpected Docker operation: $*"
    record pull
  }
  mock_install() { record install; }
  mock_update() { record update; }
  mock_uninstall() { record uninstall; }
  mock_post() { record post; }
  run_menu() {
    local frame_count=0 image=demo/image
    [[ "$mode" == compose ]] && image=''
    if [[ "$mode" != container ]]; then
      luopo_app_marketplace_native_docker_app_menu 6 Demo demo "$image" 8080 description url mock_install mock_update mock_uninstall mock_post
    else
      luopo_app_marketplace_native_container_action_menu 6 Demo demo description url mock_install mock_update mock_uninstall mock_post
    fi
  }

  for mode in port compose container; do
    for action in 1 2 3; do
      for stage in runtime pull install update store marker uninstall success; do
        : >"$temporary/calls"
        printf '8080\n' >"$temporary/port"
        output="$(run_menu <<<"$action"$'\n0')" || fail "menu did not recover: $mode/$action/$stage"
        if [[ "$mode" == compose ]] && grep -qxF pull "$temporary/calls"; then
          fail "Compose workflow pulled an unrelated single image"
        fi
        if [[ "$action" == 1 || "$action" == 2 ]]; then
          expected=install
          [[ "$action" == 2 ]] && expected=update
          if [[ "$stage" == runtime ]]; then
            if grep -qxF "$expected" "$temporary/calls"; then
              fail "action ran after runtime failure: $mode/$action"
            fi
          fi
          if [[ "$mode" == port && "$action" == 1 && "$stage" == pull ]]; then
            if grep -qxF install "$temporary/calls"; then fail "install ran after image download failure"; fi
          fi
          if [[ "$stage" == "$expected" || "$stage" == runtime || ("$mode" == port && "$action" == 1 && "$stage" == pull) ]]; then
            if grep -qxF marker "$temporary/calls"; then fail "failed action was marked installed"; fi
            [[ "$output" != *'已安装完成'* && "$output" != *'已更新完成'* ]] || fail "failed action reported completion"
          fi
          if [[ "$stage" == marker || ("$mode" != container && "$stage" == store) ]]; then
            if grep -qxF post "$temporary/calls"; then fail "post-install hook ran after persistence failure"; fi
            [[ "$output" != *'已安装完成'* && "$output" != *'已更新完成'* ]] || fail "persistence failure reported completion"
          fi
          if [[ "$mode" != container && "$stage" == store ]] && grep -qxF marker "$temporary/calls"; then
            fail "marker was saved after port configuration failed"
          fi
          if [[ "$stage" == success ]]; then
            grep -qxF "$expected" "$temporary/calls" || fail "successful action was not run"
            grep -qxF marker "$temporary/calls" || fail "successful action did not save state"
            grep -qxF post "$temporary/calls" || fail "successful action did not run its hook"
          fi
        elif [[ "$stage" == uninstall ]]; then
          if grep -qxF remove-marker "$temporary/calls"; then fail "failed uninstall removed installed state"; fi
          [[ -f "$temporary/port" ]] || fail "failed uninstall removed the saved port"
        elif [[ "$stage" == success ]]; then
          grep -qxF remove-marker "$temporary/calls" || fail "successful uninstall kept installed state"
        fi
      done
    done
    stage=success
    output="$(run_menu </dev/null)" || fail "application submenu did not return on EOF"
  done
  mode=port stage=prompt
  : >"$temporary/calls"
  output="$(run_menu <<<$'1\n0')" || fail "port cancellation did not return to the menu"
  [[ "$(<"$temporary/calls")" == prompt ]] || fail "port cancellation changed runtime or state"
)

# Destructive application actions must stop before invoking the uninstall callback when cancelled.
# shellcheck disable=SC2329
test_uninstall_confirmation() (
  local temporary called=0 output
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT
  clear() { :; }
  break_end() { :; }
  luopo_app_marketplace_bootstrap() { :; }
  luopo_app_marketplace_native_app_state() { printf '已安装\n'; }
  luopo_app_marketplace_native_app_port_file() { printf '%s/port\n' "$temporary"; }
  luopo_app_marketplace_native_remove_app_id() { return 0; }
  ui_confirm_yn() { return 1; }
  cancelled_uninstall() {
    called=1
    : >"$temporary/called"
    return 0
  }

  output="$temporary/output"
  luopo_app_marketplace_native_container_action_menu \
    6 Demo demo description url : : cancelled_uninstall \
    >"$output" <<<$'3\n0' || fail "cancelled uninstall menu failed"
  [[ "$called" == 0 && ! -e "$temporary/called" ]] || fail "cancelled uninstall invoked its callback"
  output="$(<"$output")"
  [[ "$output" == *'已取消'* ]] || fail "cancelled uninstall was not explained"
)

# Container and Compose uninstall drivers must preserve data when Docker cleanup fails.
# shellcheck disable=SC2329
test_uninstall_driver_failure_safety() (
  local temporary data_dir compose_dir root_dir output
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/native_apps.sh"
  LUOPO_APP_MARKETPLACE_UNINSTALL_CONFIRMED=1

  data_dir="$temporary/container-data"
  mkdir -p "$data_dir"
  docker() {
    case "$*" in
      info) return 0 ;;
      'inspect --type container demo') return 0 ;;
      'rm -f demo') return 1 ;;
      *) return 0 ;;
    esac
  }
  if output="$(luopo_app_driver_container_uninstall demo "$data_dir" 2>&1)"; then
    fail "container uninstall reported success after docker rm failed"
  fi
  [[ -d "$data_dir" ]] || fail "container uninstall deleted data after docker rm failed"
  [[ "$output" == *'容器 demo 删除失败'* ]] || fail "container uninstall failure lacked diagnostics"

  data_dir="$temporary/image-data"
  mkdir -p "$data_dir"
  docker() {
    case "$*" in
      info) return 0 ;;
      'inspect --type container demo') return 1 ;;
      'image inspect demo/image') return 0 ;;
      'rmi -f demo/image') return 1 ;;
      *) return 0 ;;
    esac
  }
  if luopo_app_driver_container_uninstall demo "$data_dir" demo/image >/dev/null 2>&1; then
    fail "container uninstall reported success after docker rmi failed"
  fi
  [[ -d "$data_dir" ]] || fail "container uninstall deleted data after docker rmi failed"

  compose_dir="$temporary/compose"
  root_dir="$temporary/compose-root"
  mkdir -p "$compose_dir" "$root_dir"
  docker() {
    case "$*" in
      info) return 0 ;;
      'compose -p demo down --rmi all') return 1 ;;
      *) return 0 ;;
    esac
  }
  if luopo_app_driver_compose_down "$compose_dir" demo "$root_dir" >/dev/null 2>&1; then
    fail "Compose uninstall reported success after docker compose failed"
  fi
  [[ -d "$root_dir" ]] || fail "Compose uninstall deleted data after docker compose failed"
)

# Exercise real wrappers so placeholder app names cannot become Docker images.
# shellcheck disable=SC2329
test_compose_wrappers() (
  local app calls=0
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/native_apps.sh"
  luopo_app_marketplace_native_docker_app_menu() {
    [[ -z "$4" ]] || fail "Compose wrapper passed a standalone image: $app/$4"
    ((calls += 1))
  }
  for app in gitea paperless umami karakeep linkwarden immich dify newapi; do
    "luopo_app_marketplace_${app}_menu" || fail "Compose wrapper failed: $app"
  done
  [[ "$calls" == 8 ]] || fail "Compose wrapper coverage is incomplete"
)

# Backups use an isolated state directory and a failing tar double.
# shellcheck disable=SC2329
test_backup_restore() (
  local temporary output archive archive_mode
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT
  mkdir -p "$temporary/docker"
  LUOPO_APP_MARKETPLACE_STATE_FILE="$temporary/docker/appno.txt"
  tar() {
    printf '%s\n' "$*" >>"$temporary/calls"
    if [[ "$1" == -czf ]]; then
      printf 'archive\n' >"$2"
    fi
    [[ "$archive_mode" == success || ("$archive_mode" == extract-failed && "$1" == -tzf) ]]
  }
  luopo_ldnmp_list_files_by_mtime() { :; }
  archive_mode=failed
  if output="$(luopo_app_marketplace_backup_all 2>&1)"; then fail "failed backup reported success"; fi
  [[ "$output" != *'备份完成'* ]] || fail "failed backup printed completion"
  [[ -z "$(find "$temporary" \( -name '*tar.gz*' -o -name '.luopo-app-market-*' \) -print)" ]] || fail "failed backup left an archive or temporary file"
  archive_mode=success
  output="$(luopo_app_marketplace_backup_all)" || fail "backup success path failed"
  [[ "$output" == *'备份完成'* ]] || fail "backup completion missing"
  archive="$(find "$temporary" -name '*.tar.gz' -print -quit)"
  [[ -n "$archive" ]] || fail "complete backup was not published"
  archive_mode=failed
  if output="$(luopo_app_marketplace_restore_all <<<"$archive"$'\nY' 2>&1)"; then fail "failed restore reported success"; fi
  [[ "$output" != *'还原完成'* ]] || fail "failed restore printed completion"
  archive_mode=extract-failed
  if output="$(luopo_app_marketplace_restore_all <<<"$archive"$'\nY' 2>&1)"; then fail "failed extraction reported success"; fi
  [[ "$output" != *'还原完成'* && "$output" == *'可能已有部分文件写入'* ]] || fail "partial restore was not explained"
  : >"$temporary/calls"
  output="$(luopo_app_marketplace_restore_all <<<"$archive"$'\nn')" || fail "restore cancellation failed"
  [[ ! -s "$temporary/calls" ]] || fail "cancelled restore extracted an archive"
  output="$(luopo_app_marketplace_restore_all </dev/null)" || fail "restore did not cancel on EOF"
  [[ ! -s "$temporary/calls" ]] || fail "EOF started extraction"
  archive_mode=success
  output="$(luopo_app_marketplace_restore_all <<<"$archive"$'\ny')" || fail "restore success path failed"
  [[ "$output" == *'还原完成'* ]] || fail "restore completion missing"
)

# Real tar round-trips only files created in this temporary directory.
# shellcheck disable=SC2329
test_archive_round_trip() (
  local temporary archive output
  temporary="$(mktemp -d)"
  trap 'rm -rf -- "$temporary"' EXIT
  mkdir -p "$temporary/docker/demo"
  LUOPO_APP_MARKETPLACE_STATE_FILE="$temporary/docker/appno.txt"
  LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY=1
  printf 'original\n' >"$temporary/docker/demo/file with spaces"
  printf '10\n' >"$LUOPO_APP_MARKETPLACE_STATE_FILE"
  luopo_ldnmp_list_files_by_mtime() { :; }
  luopo_app_marketplace_backup_all >/dev/null || fail "real archive creation failed"
  archive="$(find "$temporary" -name '*.tar.gz' -print -quit)"
  printf 'changed\n' >"$temporary/docker/demo/file with spaces"
  luopo_app_marketplace_restore_all <<<"$archive"$'\nY' >/dev/null || fail "real archive restoration failed"
  [[ "$(<"$temporary/docker/demo/file with spaces")" == original ]] || fail "restored archive contents differ"
  [[ "$LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY" == 0 ]] || fail "restore did not invalidate installed-state cache"
  luopo_app_marketplace_backup_all >/dev/null || fail "second backup failed"
  [[ "$(find "$temporary" -name '*.tar.gz' -print | wc -l)" -eq 2 ]] || fail "backup names overwrite each other"
  printf 'corrupt\n' >"$temporary/corrupt.tar.gz"
  printf 'unchanged\n' >"$temporary/docker/demo/file with spaces"
  if output="$(luopo_app_marketplace_restore_all <<<"$temporary/corrupt.tar.gz"$'\nY' 2>&1)"; then
    fail "corrupt archive was accepted"
  fi
  [[ "$(<"$temporary/docker/demo/file with spaces")" == unchanged ]] || fail "corrupt archive changed application data"
  [[ "$output" == *'未执行还原'* ]] || fail "corrupt archive was not explained"
)

test_legacy_id_collision_isolation() (
  local tmp_dir state_file
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT
  state_file="$tmp_dir/appno.txt"

  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/registry.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/helpers.sh"

  LUOPO_APP_MARKETPLACE_STATE_FILE="$state_file"
  printf '%s\n' 4 60 85 84 ignored >"$state_file"
  luopo_app_marketplace_refresh_render_cache || fail "cache refresh failed"

  luopo_app_marketplace_is_installed 4 || fail "active app 4 should be installed"
  if luopo_app_marketplace_is_installed 3; then
    fail "installing app 4 falsely marked app 3 installed"
  fi
  if luopo_app_marketplace_is_installed 12; then
    fail "legacy collision falsely marked app 12 installed"
  fi
  luopo_app_marketplace_is_installed 10 || fail "non-colliding legacy ID 60 should map to 10"
  luopo_app_marketplace_is_installed 31 || fail "non-colliding legacy ID 85 should map to 31"
  luopo_app_marketplace_is_installed 65 || fail "non-colliding legacy ID 84 should map to 65"

  luopo_app_marketplace_native_add_app_id 3 || fail "adding app 3 failed"
  grep -qxF 4 "$state_file" || fail "adding app 3 deleted active app 4"
  luopo_app_marketplace_native_remove_app_id 3 || fail "removing app 3 failed"
  grep -qxF 4 "$state_file" || fail "removing app 3 deleted active app 4"
  grep -qxF ignored "$state_file" || fail "state rewrite dropped unrelated entry"

  luopo_app_marketplace_native_add_app_id 10 || fail "migrating legacy app 10 failed"
  grep -qxF 10 "$state_file" || fail "migrated app 10 missing"
  if grep -qxF 60 "$state_file"; then
    fail "legacy ID 60 was not removed during migration"
  fi

  mv() { return 1; }
  if luopo_app_marketplace_native_add_app_id 99; then
    fail "failed mv during add_app_id reported success"
  fi
  if grep -qxF 99 "$state_file"; then
    fail "failed add_app_id mutated state file"
  fi
  if luopo_app_marketplace_native_remove_app_id 10; then
    fail "failed mv during remove_app_id reported success"
  fi
  grep -qxF 10 "$state_file" || fail "failed remove_app_id damaged state file"
  [[ -z "$(find "$tmp_dir" -name '*.tmp.*' -print)" ]] || fail "atomic state rewrite left temp files"
)

# Compose driver tests isolate all paths and binaries inside a temporary directory.
# shellcheck disable=SC2329
test_compose_isolation_env_preservation_and_pwd_safety() (
  local tmp_dir orig_pwd
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT
  orig_pwd="$tmp_dir/caller"
  mkdir -p "$orig_pwd"

  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/native_apps.sh"
  LUOPO_DOCKER_APP_ROOT="$tmp_dir/apps"
  LUOPO_APP_MARKETPLACE_UNINSTALL_CONFIRMED=1

  luopo_install_package() { return 0; }
  openssl() { printf 'secret-%s\n' "${3:-x}"; }
  luopo_app_marketplace_native_repo_sync() {
    local target_dir="$2"
    if [[ "$target_dir" == *"/dify" ]]; then
      mkdir -p "$target_dir/docker"
      printf 'EXPOSE_NGINX_PORT=80\nEXPOSE_NGINX_SSL_PORT=443\n' >"$target_dir/docker/.env.example"
      printf 'services: {}\n' >"$target_dir/docker/docker-compose.yml"
    elif [[ "$target_dir" == *"/karakeep" ]]; then
      mkdir -p "$target_dir/docker"
      printf 'NEXTAUTH_SECRET=\nMEILI_MASTER_KEY=\n' >"$target_dir/docker/.env.sample"
      printf 'services:\n  web:\n    ports:\n      - "3000:3000"\n' >"$target_dir/docker/docker-compose.yml"
    fi
  }
  curl() {
    local out="" url=""
    while (($# > 0)); do
      case "$1" in
        -o)
          out="$2"
          shift 2
          ;;
        -*)
          shift
          ;;
        *)
          url="$1"
          shift
          ;;
      esac
    done
    if [[ "$url" == *".env.sample" || "$url" == *"example.env" ]]; then
      printf 'DB_PASSWORD=old\nNEXTAUTH_URL=\n' >"$out"
    else
      printf 'services:\n  app:\n    ports:\n      - "3000:3000"\n      - "2283:2283"\n' >"$out"
    fi
  }
  docker() {
    case "$1" in
      info) return 0 ;;
      inspect) return 1 ;;
      compose)
        printf '%s|%s\n' "$PWD" "$*" >>"$tmp_dir/compose.log"
        return 0
        ;;
      *) return 0 ;;
    esac
  }

  cd "$orig_pwd" || fail "cd orig_pwd failed"

  luopo_app_marketplace_dify_install 8058 >/dev/null || fail "dify install failed"
  [[ "$PWD" == "$orig_pwd" ]] || fail "dify install changed caller PWD"
  grep -q 'compose -p dify pull' "$tmp_dir/compose.log" || fail "dify did not use isolated project name"
  grep -qxF 'EXPOSE_NGINX_PORT=8058' "$LUOPO_DOCKER_APP_ROOT/dify/docker/.env" || fail "dify port not written"
  sed -i 's/^EXPOSE_NGINX_SSL_PORT=.*/EXPOSE_NGINX_SSL_PORT=9443/' "$LUOPO_DOCKER_APP_ROOT/dify/docker/.env"
  luopo_app_marketplace_dify_install 8058 >/dev/null || fail "dify update failed"
  grep -qxF 'EXPOSE_NGINX_SSL_PORT=9443' "$LUOPO_DOCKER_APP_ROOT/dify/docker/.env" || fail "dify update overwrote SSL port"

  luopo_app_marketplace_karakeep_install 8110 >/dev/null || fail "karakeep install failed"
  [[ "$PWD" == "$orig_pwd" ]] || fail "karakeep install changed caller PWD"
  grep -q 'compose -p karakeep pull' "$tmp_dir/compose.log" || fail "karakeep did not use isolated project name"
  grep -qxF 'KARAKEEP_PORT=8110' "$LUOPO_DOCKER_APP_ROOT/karakeep/docker/.env" || fail "karakeep port not written"
  grep -qxF 'NEXTAUTH_SECRET=secret-32' "$LUOPO_DOCKER_APP_ROOT/karakeep/docker/.env" || fail "karakeep secret not generated"
  grep -qxF 'MEILI_MASTER_KEY=secret-16' "$LUOPO_DOCKER_APP_ROOT/karakeep/docker/.env" || fail "karakeep meili key not generated"

  luopo_app_marketplace_linkwarden_install 8080 >/dev/null || fail "linkwarden install failed"
  grep -qxF 'NEXTAUTH_URL=http://localhost:8080' "$LUOPO_DOCKER_APP_ROOT/linkwarden/.env" || fail "linkwarden initial URL missing"
  sed -i 's|^NEXTAUTH_URL=.*|NEXTAUTH_URL=https://bm.example.com|' "$LUOPO_DOCKER_APP_ROOT/linkwarden/.env"
  luopo_app_marketplace_linkwarden_install 8081 >/dev/null || fail "linkwarden update failed"
  grep -qxF 'NEXTAUTH_URL=https://bm.example.com' "$LUOPO_DOCKER_APP_ROOT/linkwarden/.env" || fail "linkwarden update overwrote custom HTTPS URL"

  luopo_app_marketplace_immich_install 8085 >/dev/null || fail "immich install failed"
  grep -qxF 'IMMICH_PORT=8085' "$LUOPO_DOCKER_APP_ROOT/immich_server/.env" || fail "immich IMMICH_PORT not set"
  grep -qxF 'DB_PASSWORD=secret-16' "$LUOPO_DOCKER_APP_ROOT/immich_server/.env" || fail "immich DB_PASSWORD not generated"

  luopo_app_marketplace_dify_uninstall >/dev/null || fail "dify uninstall failed"
  [[ "$PWD" == "$orig_pwd" ]] || fail "dify uninstall changed caller PWD"
  grep -q 'compose -p dify down --rmi all' "$tmp_dir/compose.log" || fail "dify uninstall did not pass -p dify"

  luopo_app_marketplace_karakeep_uninstall >/dev/null || fail "karakeep uninstall failed"
  [[ "$PWD" == "$orig_pwd" ]] || fail "karakeep uninstall changed caller PWD"
  grep -q 'compose -p karakeep down --rmi all' "$tmp_dir/compose.log" || fail "karakeep uninstall did not pass -p karakeep"
)

# Custom app menus and FRP client CRUD run against isolated temp config directories.
# shellcheck disable=SC2329
test_frpc_tunnel_crud_and_custom_menus_eof() (
  local tmp_dir app output
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/native_apps.sh"
  LUOPO_FRP_DIR="$tmp_dir/frp"
  mkdir -p "$LUOPO_FRP_DIR"
  clear() { :; }
  break_end() { :; }
  luopo_app_marketplace_bootstrap() { :; }
  luopo_app_marketplace_native_app_state() { printf '未安装\n'; }
  docker() {
    case "$1" in
      inspect) return 1 ;;
      *) return 0 ;;
    esac
  }

  for app in onepanel nezha safeline rustdesk_hbbs rustdesk_hbbr frps frpc; do
    "luopo_app_marketplace_${app}_menu" </dev/null >/dev/null || fail "$app menu failed on EOF"
    "luopo_app_marketplace_${app}_menu" <<<0 >/dev/null || fail "$app menu failed on 0"
  done

  cat >"$LUOPO_FRP_DIR/frpc.toml" <<'EOF'
serverAddr = "1.2.3.4"
serverPort = 8055
auth.method = "token"
auth.token = "tok"
EOF

  luopo_app_marketplace_frpc_add_service <<<$'web_app\ntcp\n127.0.0.1\n8080\n18080' >/dev/null || fail "add web_app failed"
  luopo_app_marketplace_frpc_add_service <<<$'ssh_home\n\n\n22\n12222' >/dev/null || fail "add ssh_home failed"
  if luopo_app_marketplace_frpc_add_service <<<$'bad name\ntcp\n127.0.0.1\n80\n80' >/dev/null 2>&1; then
    fail "invalid proxy name was accepted"
  fi
  if luopo_app_marketplace_frpc_add_service <<<$'web_app\ntcp\n127.0.0.1\n80\n80' >/dev/null 2>&1; then
    fail "duplicate proxy name was accepted"
  fi

  output="$(luopo_app_marketplace_frpc_list_services)" || fail "list_services failed"
  [[ "$output" == *"web_app"* && "$output" == *"127.0.0.1:8080"* && "$output" == *"ssh_home"* && "$output" == *"12222"* ]] || fail "list_services output mismatch: $output"

  luopo_app_marketplace_frpc_remove_service <<<'0' >/dev/null || fail "remove_service 0 cancel failed"
  luopo_app_marketplace_frpc_remove_service <<<$'1\nn' >/dev/null || fail "remove_service n cancel failed"
  grep -q 'name = "web_app"' "$LUOPO_FRP_DIR/frpc.toml" || fail "cancelled remove deleted web_app"

  luopo_app_marketplace_frpc_remove_service <<<$'1\ny' >/dev/null || fail "remove_service y failed"
  if grep -q 'name = "web_app"' "$LUOPO_FRP_DIR/frpc.toml"; then
    fail "removed proxy web_app still present"
  fi
  grep -q 'name = "ssh_home"' "$LUOPO_FRP_DIR/frpc.toml" || fail "removing web_app deleted ssh_home"

  cat >>"$LUOPO_FRP_DIR/frpc.toml" <<'EOF'

[legacy_web]
type = tcp
local_ip = 127.0.0.1
local_port = 9000
remote_port = 19000
EOF
  output="$(luopo_app_marketplace_frpc_list_services)" || fail "legacy list_services failed"
  [[ "$output" == *"legacy_web"* && "$output" == *"19000"* ]] || fail "legacy section was not parsed: $output"
)

# Proxy helpers must guard unset ipv4_address under set -u and stop on proxy failure.
# shellcheck disable=SC2329
test_proxy_helpers_safety() (
  local blocked=0
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/helpers.sh"
  # shellcheck disable=SC1091
  source "$ROOT_DIR/modules/luopo/app_marketplace/native/common.sh"

  luopo_app_marketplace_add_yuming() {
    yuming="app.example.com"
    return 0
  }
  luopo_ldnmp_proxy_site() { return 1; }
  luopo_app_marketplace_ip_address() { unset ipv4_address; }
  luopo_app_marketplace_block_container_port() { blocked=1; }
  luopo_app_marketplace_clear_container_rules() { :; }

  if luopo_app_marketplace_native_proxy_add demo 8080 >/dev/null 2>&1; then
    fail "proxy_add hid luopo_ldnmp_proxy_site failure"
  fi
  [[ "$blocked" == "0" ]] || fail "proxy_add blocked container port after proxy failure"

  luopo_app_marketplace_native_proxy_remove demo 8080 >/dev/null || fail "proxy_remove failed with unset ipv4_address"
  luopo_app_marketplace_native_ip_allow demo >/dev/null || fail "ip_allow failed with unset ipv4_address"
  luopo_app_marketplace_native_ip_block demo >/dev/null || fail "ip_block failed with unset ipv4_address"
)

test_ports
test_port_persistence
test_runtime_failure
test_container_state
test_application_actions
test_uninstall_confirmation
test_uninstall_driver_failure_safety
test_compose_wrappers
test_backup_restore
test_archive_round_trip
test_legacy_id_collision_isolation
test_compose_isolation_env_preservation_and_pwd_safety
test_frpc_tunnel_crud_and_custom_menus_eof
test_proxy_helpers_safety
printf '[PASS] app-market runtime checks passed\n'
