#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT_DIR/lang/zh_CN.sh"
# shellcheck disable=SC1091
source "$ROOT_DIR/core/menu.sh"

fail() {
  printf '[FAIL] %s\n' "$*" >&2
  exit 1
}

assert_menu_rows() {
  local output="$1"
  shift
  local line item number label expected
  local -a rows=()

  while IFS= read -r line; do
    if [[ "$line" =~ ^[[:space:]]+[0-9]+\. ]]; then
      rows+=("$line")
    fi
  done <<<"$output"
  ((${#rows[@]} == $#)) || fail "menu row count differs from its registry"

  local index=0
  for item in "$@"; do
    IFS='|' read -r number label _ <<<"$item"
    printf -v expected ' %-3s %s' "${number}." "$label"
    [[ "${rows[index]}" == "$expected" ]] || fail "unexpected menu row: ${rows[index]}"
    ((index += 1))
  done
}

test_main_menu() (
  local language item number label_key output version
  local -a expected_rows=()
  version="$(get_toolkit_version)"

  for language in zh_CN en_US; do
    # shellcheck disable=SC1090
    source "$ROOT_DIR/lang/$language.sh"
    output="$(render_main_menu)" || fail "main-menu rendering failed"
    [[ "$output" == *"$(msg title_main_fmt "$version")"* ]] || fail "localized title is missing"
    expected_rows=()
    for item in "${MENU_ITEMS[@]}"; do
      IFS='|' read -r number label_key _ <<<"$item"
      expected_rows+=("$number|${I18N[$label_key]}")
    done
    assert_menu_rows "$output" "${expected_rows[@]}"
  done

  output="$(msg title_main_fmt 'test-version')"
  [[ "$output" == 'LuoPo VPS Toolkit vtest-version (Quick start: z)' ]] || fail "translation formatting changed"
)

# These test doubles are called indirectly by the main-menu dispatcher.
# shellcheck disable=SC2329
test_main_dispatch() (
  local output
  log_action() { printf 'ACTION=%s\n' "$1"; }
  log_error() { printf 'ERROR=%s\n' "$1"; }
  press_enter() { printf 'PAUSE\n'; }
  entry_system_info() { printf 'OVERVIEW\n'; }
  entry_basic_tools() { printf 'TOOLS\n'; }
  entry_exit() { printf 'EXIT\n'; }

  output="$(dispatch_menu_action 1)" || fail "overview dispatch failed"
  [[ "$output" == $'ACTION=menu:system_info\nOVERVIEW\nPAUSE' ]] || fail "overview route or pause changed"
  output="$(dispatch_menu_action 4)" || fail "tools dispatch failed"
  [[ "$output" == $'ACTION=menu:luopo_basic_tools_menu\nTOOLS' ]] || fail "submenu route should not add a pause"
  output="$(dispatch_menu_action 0)" || fail "exit dispatch failed"
  [[ "$output" == 'EXIT' ]] || fail "exit route changed"
  output="$(dispatch_menu_action unknown)" || fail "invalid-choice handling failed"
  [[ "$output" == *"$(msg invalid)"*$'\nPAUSE' ]] || fail "invalid choice should display a message and pause"

  entry_system_info() { return 1; }
  output="$(dispatch_menu_action 1)" || fail "failed action should return to the menu"
  [[ "$output" == *'ERROR=action_failed:system_info'* ]] || fail "failed action was not logged"
)

# The app-menu loop calls this terminal double dynamically.
# shellcheck disable=SC2329
test_app_marketplace() (
  local state_file declaration output frame_count=0
  clear() {
    ((frame_count += 1))
    ((frame_count <= 1)) || fail "app market kept redrawing after input ended"
  }
  state_file="$(mktemp)"
  trap 'rm -f -- "$state_file"' EXIT
  printf '%s\n' 60 ignored >"$state_file"

  if declare -F luopo_app_marketplace_menu >/dev/null; then
    fail "app market was eagerly loaded"
  fi
  entry_load_module "$ROOT_DIR/modules/luopo/app_marketplace/menu.sh" luopo_app_marketplace_menu || fail "app-market lazy loading failed"
  for declaration in LUOPO_APP_MARKETPLACE_LEGACY_IDS LUOPO_APP_MARKETPLACE_LABELS LUOPO_APP_MARKETPLACE_INSTALLED_IDS; do
    output="$(declare -p "$declaration")" || fail "array vanished after loading: $declaration"
    [[ "$output" == 'declare -A '* ]] || fail "cache must remain associative: $declaration"
  done
  [[ "${LUOPO_APP_MARKETPLACE_LEGACY_IDS[10]}" == 60 ]] || fail "legacy ID mapping vanished"
  LUOPO_APP_MARKETPLACE_STATE_FILE="$state_file"
  luopo_app_marketplace_refresh_render_cache || fail "cache refresh failed"
  luopo_app_marketplace_is_installed 10 || fail "legacy installed ID was not recognized"
  if luopo_app_marketplace_is_installed 11; then
    fail "uninstalled app was marked installed"
  fi
  [[ "${LUOPO_APP_MARKETPLACE_LABELS[10]}" == 'Beszel服务器监控' ]] || fail "app label changed"
  LUOPO_APP_MARKETPLACE_LABELS[10]=sentinel
  entry_load_module "$ROOT_DIR/modules/luopo/app_marketplace/menu.sh" luopo_app_marketplace_menu || fail "repeat loading failed"
  [[ "${LUOPO_APP_MARKETPLACE_LABELS[10]}" == sentinel ]] || fail "repeat loading reset the cache"
  luopo_render_app_marketplace_menu >/dev/null || fail "app-market rendering failed"

  if declare -F luopo_app_marketplace_native_docker_app_menu >/dev/null; then
    fail "rendering eagerly loaded native apps"
  fi
  luopo_app_marketplace_menu </dev/null >/dev/null || fail "app market should return on EOF"
  if luopo_app_marketplace_dispatch_choice 0; then
    fail "return choice lost its control signal"
  fi
  luopo_app_marketplace_load_native_apps || fail "native app loading failed"
  luopo_app_marketplace_native_valid_port 65535 || fail "native port helpers were not loaded"
  luopo_app_marketplace_native_add_app_id 10 || fail "app marker write failed"
  [[ "$LUOPO_APP_MARKETPLACE_RENDER_CACHE_READY" == 0 ]] || fail "marker write did not invalidate the cache"
  grep -qxF 10 "$state_file" || fail "current ID was not saved"
  if grep -qxF 60 "$state_file"; then
    fail "legacy ID was not migrated"
  fi
  luopo_app_marketplace_is_installed 10 || fail "updated state was not refreshed"
  luopo_app_marketplace_native_remove_app_id 10 || fail "app marker removal failed"
  if luopo_app_marketplace_is_installed 10; then
    fail "removed app is still marked installed"
  fi
)

# Root/OS/terminal probes are replaced only inside this test subprocess.
# shellcheck disable=SC2329
test_input_end() (
  local answer=unchanged frame_count=0
  require_root() { :; }
  detect_os() { :; }
  clear() {
    ((frame_count += 1))
    ((frame_count <= 1)) || fail "main menu kept redrawing after input ended"
  }
  if read_menu_choice answer </dev/null; then
    fail "menu input should report EOF"
  fi
  [[ "$answer" == unchanged ]] || fail "EOF overwrote the destination variable"
  main_menu </dev/null >/dev/null || fail "main menu should exit cleanly on EOF"
)

# All six grouped menus share the same structural contract through their real loaders.
# shellcheck disable=SC2329
test_grouped_menus() (
  local kind module_path menu renderer dispatch row number label handler expected output
  local frame_count=0
  local -a items rows
  clear() {
    ((frame_count += 1))
    ((frame_count <= 1)) || fail "$kind redrew after the input ended or returned"
  }
  press_enter() { printf 'PAUSE\n'; }
  send_stats() { :; }

  for kind in basic_tools warp network_test workspace ldnmp system_tools; do
    case "$kind" in
      basic_tools)
        module_path="$ROOT_DIR/modules/luopo/basic_tools/menu.sh"
        menu="luopo_basic_tools_menu"
        renderer="luopo_render_basic_tools_menu"
        dispatch="luopo_dispatch_basic_tools_action"
        ;;
      warp)
        module_path="$ROOT_DIR/modules/luopo/warp_management/menu.sh"
        menu="luopo_warp_management_menu"
        renderer="luopo_render_warp_menu"
        dispatch="luopo_warp_dispatch_choice"
        ;;
      network_test)
        module_path="$ROOT_DIR/modules/luopo/network_test/menu.sh"
        menu="luopo_network_test_menu"
        renderer="luopo_render_network_test_menu"
        dispatch="luopo_dispatch_network_test_action"
        ;;
      workspace)
        module_path="$ROOT_DIR/modules/luopo/workspace/menu.sh"
        menu="luopo_workspace_menu"
        renderer="luopo_render_workspace_menu"
        dispatch="luopo_dispatch_workspace_action"
        ;;
      ldnmp)
        module_path="$ROOT_DIR/modules/luopo/ldnmp/menu.sh"
        menu="luopo_ldnmp_menu"
        renderer="luopo_render_ldnmp_menu"
        dispatch="luopo_ldnmp_dispatch_choice"
        ;;
      system_tools)
        module_path="$ROOT_DIR/modules/luopo/system_tools/menu.sh"
        menu="luopo_system_tools_menu"
        renderer="luopo_render_system_tools_menu"
        dispatch="luopo_system_tools_dispatch_choice"
        ;;
    esac

    entry_load_module "$module_path" "$menu" || fail "$kind lazy loading failed"
    gl_huang='' gl_kjlan='' gl_bai=''
    luopo_basic_tools_detect_package_manager() { printf 'test-packages\n'; }
    luopo_basic_tools_print_status_table() { :; }
    luopo_workspace_list_sessions() { :; }
    luopo_ldnmp_render_status_banner() { printf 'STATUS\n'; }

    case "$kind" in
      basic_tools)
        luopo_basic_tools_install_curl() {
          printf 'CURL\n'
          return 1
        }
        items=("${LUOPO_BASIC_TOOLS_ITEMS[@]}")
        expected=CURL
        output="$("$dispatch" 1)" || fail "$kind action failure ended the menu"
        ;;
      warp)
        luopo_warp_status() {
          printf 'WARP_STATUS\n'
          return 0
        }
        items=("${LUOPO_WARP_ITEMS[@]}")
        expected=$'WARP_STATUS\nPAUSE'
        output="$("$dispatch" 1)" || fail "$kind action failure ended the menu"
        ;;
      network_test)
        luopo_network_test_chatgpt_unlock() {
          printf 'CHATGPT\n'
          return 1
        }
        items=("${LUOPO_NETWORK_TEST_ITEMS[@]}")
        expected=CHATGPT
        output="$("$dispatch" 1)" || fail "$kind action failure ended the menu"
        ;;
      workspace)
        luopo_workspace_open_work1() {
          printf 'WORK1\n'
          return 1
        }
        items=("${LUOPO_WORKSPACE_ITEMS[@]}")
        expected=WORK1
        output="$("$dispatch" 1)" || fail "$kind action failure ended the menu"
        ;;
      ldnmp)
        luopo_ldnmp_install_wordpress() {
          printf 'WORDPRESS\n'
          return 1
        }
        items=("${LUOPO_LDNMP_ITEMS[@]}")
        expected=WORDPRESS
        output="$("$dispatch" 2)" || fail "$kind action failure ended the menu"
        ;;
      system_tools)
        luopo_system_tools_show_ports() {
          printf 'PORTS\n'
          return 1
        }
        items=("${LUOPO_SYSTEM_TOOLS_ITEMS[@]}")
        expected=PORTS
        output="$("$dispatch" 11)" || fail "$kind action failure ended the menu"
        ;;
    esac

    [[ "$output" == "$expected" ]] || fail "$kind selected the wrong action: $output"
    rows=()
    for row in "${items[@]}"; do
      case "$row" in
        ---) rows+=('----------------------------------------') ;;
        '##|'*) rows+=("---- ${row#*|} ----") ;;
        *)
          IFS='|' read -r number label handler _ <<<"$row"
          declare -F "$handler" >/dev/null || fail "$kind option $number has no handler: $handler"
          printf -v expected '%-4s %s' "${number}." "$label"
          rows+=("$expected")
          ;;
      esac
    done
    output="$("$renderer")" || fail "$kind rendering failed"
    expected="$(printf '%s\n' "${rows[@]}")"
    [[ "$output" == *"$expected"$'\n----------------------------------------\n0.   返回主菜单\n========================================' ]] || fail "$kind rows, groups, or alignment changed"
    [[ "$kind" != ldnmp || "$output" == *$'\nSTATUS\n'* ]] || fail "LDNMP lost its status banner"

    output="$("$dispatch" '##')" || fail "$kind invalid input ended the menu"
    [[ "$output" == $'无效的输入!\nPAUSE' ]] || fail "$kind misrouted a category as an action"
    frame_count=0
    "$menu" </dev/null >/dev/null || fail "$kind did not return on EOF"
    frame_count=0
    output="$("$menu" <<<0)" || fail "$kind did not return on 0"
    [[ "$output" != *PAUSE* ]] || fail "$kind paused when returning"
  done
)

# Phase 3 behavioral checks cover BBR/Docker EOF loops, cancel pauses, cleanup preview,
# volume backup safety, custom package splitting, and marker-managed .bashrc edits.
# shellcheck disable=SC2329
test_bbr_docker_and_phase3_behaviors() (
  local tmp_dir output frame_count=0 m rc
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf -- "$tmp_dir"' EXIT

  clear() {
    ((frame_count += 1))
    ((frame_count <= 4)) || fail "menu kept redrawing unexpectedly"
  }
  press_enter() { printf 'PAUSE\n'; }
  send_stats() { :; }

  # 1. BBR menu EOF and 0-return.
  entry_load_module "$ROOT_DIR/modules/luopo/bbr_management/menu.sh" luopo_bbr_management_menu || fail "bbr lazy loading failed"
  LUOPO_BBR_FORCE_MENU=1
  frame_count=0
  output="$(luopo_bbr_management_menu </dev/null)" || fail "bbr menu did not return on EOF"
  [[ "$output" == *"当前TCP阻塞算法:"* && "$output" == *"---- BBRv3 管理 ----"* ]] || fail "bbr menu render mismatch"
  frame_count=0
  output="$(luopo_bbr_management_menu <<<0)" || fail "bbr menu did not return on 0"
  [[ "$output" != *PAUSE* ]] || fail "bbr menu paused on 0"

  # 2. Docker manager and all 5 child menus EOF and 0-return.
  entry_load_module "$ROOT_DIR/modules/luopo/docker/manager.sh" docker_manager || fail "docker lazy loading failed"
  luopo_docker_print_overview() { printf 'OVERVIEW\n'; }
  for m in docker_manager container_manager_menu image_manager_menu network_manager_menu volume_manager_menu backup_migrate_restore_menu; do
    frame_count=0
    "$m" </dev/null >/dev/null || fail "$m did not return on EOF"
    frame_count=0
    output="$("$m" <<<0)" || fail "$m did not return on 0"
    [[ "$output" != *PAUSE* ]] || fail "$m paused on 0"
  done

  # 3. Cancelling container deletion via 0 or n produces zero PAUSE output.
  docker_check_ready() { return 0; }
  docker() {
    case "$1" in
      ps)
        if [[ "$*" == *"--format"* ]]; then
          printf 'aaa111\tweb [aaa111] | Up | nginx\n'
          printf 'bbb222\tdb [bbb222] | Exited | mariadb\n'
        fi
        ;;
      system)
        printf 'TYPE  TOTAL  ACTIVE\n'
        ;;
      image)
        printf '\n'
        ;;
      volume)
        if [[ "$*" == *"--format"* ]]; then
          printf 'myvol\tmyvol | local\n'
        fi
        ;;
      run)
        printf 'DOCKER_RUN=%s\n' "$*"
        ;;
      rm)
        fail "cancelled delete must not invoke docker rm"
        ;;
    esac
  }
  frame_count=0
  output="$(container_manager_menu <<<$'7\n0\n0')" || fail "container cancel via 0 failed"
  [[ "$output" != *PAUSE* ]] || fail "container selector 0 cancel forced an extra pause"
  frame_count=0
  output="$(container_manager_menu <<<$'7\n2\nn\n0')" || fail "container cancel via n failed"
  [[ "$output" != *PAUSE* ]] || fail "container confirmation n cancel forced an extra pause"

  # 4. docker cleanup previews resources before confirmation and cancels on n.
  output="$(luopo_docker_cleanup_all <<<$'n')" || fail "cleanup cancel failed"
  [[ "$output" == *"待清理的 Docker 资源预览"* && "$output" == *"TYPE  TOTAL  ACTIVE"* && "$output" == *"已取消"* ]] || fail "cleanup preview missing: $output"

  # 5. volume backup passes BACKUP_NAME via -e without interpolating into sh -c.
  output="$(luopo_docker_volume_backup <<<$'1\n'"$tmp_dir"'/safe;name.tar.gz')" || fail "volume backup failed"
  # shellcheck disable=SC2016
  # Literal $BACKUP_NAME is expected in the mocked docker command string.
  [[ "$output" == *'-e BACKUP_NAME=safe;name.tar.gz'* && "$output" == *'sh -c cd /volume && tar czf "/backup/$BACKUP_NAME" .'* ]] || fail "volume backup interpolated filename: $output"

  # 6. basic_tools custom install splits multiple names and rejects shell injection.
  entry_load_module "$ROOT_DIR/modules/luopo/basic_tools/menu.sh" luopo_basic_tools_menu || fail "basic_tools load failed"
  LUOPO_PKG_MGR_OVERRIDE=apt
  apt-get() {
    printf '%s\n' "$*" >>"$tmp_dir/apt.log"
    return 0
  }
  luopo_basic_tools_install_custom <<<'pkg_alpha pkg_beta' >/dev/null || fail "custom multi-package install failed"
  grep -qxF 'install -y pkg_alpha pkg_beta' "$tmp_dir/apt.log" || fail "custom install did not split multiple package names"
  output="$(luopo_basic_tools_install_custom <<<'bad;id' 2>&1)" || fail "custom invalid token should be handled cleanly"
  [[ "$output" == *"非法的软件包名称"* || "$output" == *"指定工具安装失败"* ]] || fail "custom install failed to reject shell metacharacters: $output"

  # 7. workspace SSH mode marker management preserves surrounding .bashrc lines.
  entry_load_module "$ROOT_DIR/modules/luopo/workspace/menu.sh" luopo_workspace_menu || fail "workspace load failed"
  LUOPO_WORKSPACE_BASHRC="$tmp_dir/bashrc"
  cat >"$LUOPO_WORKSPACE_BASHRC" <<'EOF'
export FOO=bar
EOF
  luopo_install_package() { return 0; }
  tmux_run() { :; }
  tmux() { return 0; }
  luopo_workspace_enable_ssh_mode >/dev/null || fail "enable ssh mode failed"
  grep -qxF '# >>> luopo-workspace-ssh >>>' "$LUOPO_WORKSPACE_BASHRC" || fail "missing ssh mode start marker"
  grep -q '$- == \*i\*' "$LUOPO_WORKSPACE_BASHRC" || fail "ssh mode missing interactive TTY guard"
  grep -qxF 'export FOO=bar' "$LUOPO_WORKSPACE_BASHRC" || fail "enable ssh mode clobbered existing bashrc"
  luopo_workspace_disable_ssh_mode >/dev/null || fail "disable ssh mode failed"
  if grep -q 'luopo-workspace-ssh' "$LUOPO_WORKSPACE_BASHRC"; then
    fail "disable ssh mode did not remove marker block"
  fi
  grep -qxF 'export FOO=bar' "$LUOPO_WORKSPACE_BASHRC" || fail "disable ssh mode removed unrelated bashrc line"
  rc=0
  luopo_workspace_is_ssh_mode_enabled || rc=$?
  ((rc != 0)) || fail "ssh mode still reported enabled after disable"
)

test_main_menu
test_main_dispatch
test_app_marketplace
test_input_end
test_grouped_menus
test_bbr_docker_and_phase3_behaviors
printf '[PASS] menu runtime checks passed\n'
