#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
MENU_FILE="$ROOT_DIR/core/menu.sh"
UI_FILE="$ROOT_DIR/core/ui.sh"
ZH_LANG_FILE="$ROOT_DIR/lang/zh_CN.sh"
EN_LANG_FILE="$ROOT_DIR/lang/en_US.sh"
SCRIPTS_HUB_FILE="$ROOT_DIR/modules/scripts_hub.sh"
LUOPO_NETWORK_TEST_MENU_FILE="$ROOT_DIR/modules/luopo/network_test/menu.sh"
LUOPO_NETWORK_TEST_REGISTRY_FILE="$ROOT_DIR/modules/luopo/network_test/registry.sh"
LUOPO_NETWORK_TEST_ACTIONS_FILE="$ROOT_DIR/modules/luopo/network_test/actions.sh"
LUOPO_NETWORK_TEST_HELPERS_FILE="$ROOT_DIR/modules/luopo/network_test/helpers.sh"
LUOPO_BASIC_TOOLS_MENU_FILE="$ROOT_DIR/modules/luopo/basic_tools/menu.sh"
LUOPO_BASIC_TOOLS_REGISTRY_FILE="$ROOT_DIR/modules/luopo/basic_tools/registry.sh"
LUOPO_BASIC_TOOLS_ACTIONS_FILE="$ROOT_DIR/modules/luopo/basic_tools/actions.sh"
LUOPO_BASIC_TOOLS_HELPERS_FILE="$ROOT_DIR/modules/luopo/basic_tools/helpers.sh"
LUOPO_BBR_MENU_FILE="$ROOT_DIR/modules/luopo/bbr_management/menu.sh"
LUOPO_BBR_ACTIONS_FILE="$ROOT_DIR/modules/luopo/bbr_management/actions.sh"
LUOPO_BBR_HELPERS_FILE="$ROOT_DIR/modules/luopo/bbr_management/helpers.sh"
LUOPO_WORKSPACE_MENU_FILE="$ROOT_DIR/modules/luopo/workspace/menu.sh"
LUOPO_WORKSPACE_REGISTRY_FILE="$ROOT_DIR/modules/luopo/workspace/registry.sh"
LUOPO_WORKSPACE_ACTIONS_FILE="$ROOT_DIR/modules/luopo/workspace/actions.sh"
LUOPO_WORKSPACE_HELPERS_FILE="$ROOT_DIR/modules/luopo/workspace/helpers.sh"
LUOPO_DOCKER_MANAGER_FILE="$ROOT_DIR/modules/luopo/docker/manager.sh"
LUOPO_DOCKER_COMMON_FILE="$ROOT_DIR/modules/luopo/docker/parts/common.sh"
LUOPO_DOCKER_INSTALL_STATUS_FILE="$ROOT_DIR/modules/luopo/docker/parts/install_status.sh"
LUOPO_DOCKER_RESOURCE_SELECTORS_FILE="$ROOT_DIR/modules/luopo/docker/parts/resource_selectors.sh"
LUOPO_DOCKER_RESOURCES_FILE="$ROOT_DIR/modules/luopo/docker/parts/resources.sh"
LUOPO_DOCKER_DAEMON_BACKUP_FILE="$ROOT_DIR/modules/luopo/docker/parts/daemon_backup.sh"
LUOPO_APP_MARKET_MENU_FILE="$ROOT_DIR/modules/luopo/app_marketplace/menu.sh"
LUOPO_APP_MARKET_REGISTRY_FILE="$ROOT_DIR/modules/luopo/app_marketplace/registry.sh"
LUOPO_APP_MARKET_ACTIONS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/actions.sh"
LUOPO_APP_MARKET_HELPERS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/helpers.sh"
LUOPO_APP_MARKET_NATIVE_APPS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native_apps.sh"
LUOPO_APP_MARKET_NATIVE_COMMON_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/common.sh"
LUOPO_APP_MARKET_NATIVE_PORTS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/ports.sh"
LUOPO_APP_MARKET_NATIVE_DRIVERS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/drivers.sh"
LUOPO_APP_MARKET_NATIVE_PANELS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/panels.sh"
LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/files_media.sh"
LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_NOTES_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/files_media/notes_bookmarks.sh"
LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_STORAGE_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/files_media/file_storage_sync.sh"
LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_GALLERY_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/files_media/media_gallery.sh"
LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_DOCS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/files_media/docs_dev_data.sh"
LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/network_security.sh"
LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_DNS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/network_security/dns_search_speed.sh"
LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_CERT_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/network_security/cert_remote_access.sh"
LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_TUNNELS_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/network_security/tunnels.sh"
LUOPO_APP_MARKET_NATIVE_AI_PRODUCTIVITY_FILE="$ROOT_DIR/modules/luopo/app_marketplace/native/ai_productivity.sh"
LUOPO_APP_MARKET_NATIVE_FILES=(
  "$LUOPO_APP_MARKET_NATIVE_APPS_FILE"
  "$LUOPO_APP_MARKET_NATIVE_COMMON_FILE"
  "$LUOPO_APP_MARKET_NATIVE_PORTS_FILE"
  "$LUOPO_APP_MARKET_NATIVE_DRIVERS_FILE"
  "$LUOPO_APP_MARKET_NATIVE_PANELS_FILE"
  "$LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_FILE"
  "$LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_NOTES_FILE"
  "$LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_STORAGE_FILE"
  "$LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_GALLERY_FILE"
  "$LUOPO_APP_MARKET_NATIVE_FILES_MEDIA_DOCS_FILE"
  "$LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_FILE"
  "$LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_DNS_FILE"
  "$LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_CERT_FILE"
  "$LUOPO_APP_MARKET_NATIVE_NETWORK_SECURITY_TUNNELS_FILE"
  "$LUOPO_APP_MARKET_NATIVE_AI_PRODUCTIVITY_FILE"
)
LUOPO_WARP_MENU_FILE="$ROOT_DIR/modules/luopo/warp_management/menu.sh"
LUOPO_WARP_REGISTRY_FILE="$ROOT_DIR/modules/luopo/warp_management/registry.sh"
LUOPO_WARP_ACTIONS_FILE="$ROOT_DIR/modules/luopo/warp_management/actions.sh"
LUOPO_WARP_HELPERS_FILE="$ROOT_DIR/modules/luopo/warp_management/helpers.sh"
LUOPO_SYSTEM_TOOLS_MENU_FILE="$ROOT_DIR/modules/luopo/system_tools/menu.sh"
LUOPO_SYSTEM_TOOLS_REGISTRY_FILE="$ROOT_DIR/modules/luopo/system_tools/registry.sh"
LUOPO_SYSTEM_TOOLS_ACTIONS_FILE="$ROOT_DIR/modules/luopo/system_tools/actions.sh"
LUOPO_SYSTEM_TOOLS_ACTIONS_ACCESS_FILE="$ROOT_DIR/modules/luopo/system_tools/actions_access.sh"
LUOPO_SYSTEM_TOOLS_ACTIONS_OPERATIONS_FILE="$ROOT_DIR/modules/luopo/system_tools/actions_operations.sh"
LUOPO_SYSTEM_TOOLS_OPERATIONS_HOST_SCHEDULE_FILE="$ROOT_DIR/modules/luopo/system_tools/operations/host_schedule.sh"
LUOPO_SYSTEM_TOOLS_OPERATIONS_SECURITY_MONITORING_FILE="$ROOT_DIR/modules/luopo/system_tools/operations/security_monitoring.sh"
LUOPO_SYSTEM_TOOLS_OPERATIONS_NETWORK_ENV_FILE="$ROOT_DIR/modules/luopo/system_tools/operations/network_env.sh"
LUOPO_SYSTEM_TOOLS_OPERATIONS_SHELL_LOCALE_FILE="$ROOT_DIR/modules/luopo/system_tools/operations/shell_locale.sh"
LUOPO_SYSTEM_TOOLS_OPERATIONS_FILES=(
  "$LUOPO_SYSTEM_TOOLS_ACTIONS_OPERATIONS_FILE"
  "$LUOPO_SYSTEM_TOOLS_OPERATIONS_HOST_SCHEDULE_FILE"
  "$LUOPO_SYSTEM_TOOLS_OPERATIONS_SECURITY_MONITORING_FILE"
  "$LUOPO_SYSTEM_TOOLS_OPERATIONS_NETWORK_ENV_FILE"
  "$LUOPO_SYSTEM_TOOLS_OPERATIONS_SHELL_LOCALE_FILE"
)
LUOPO_SYSTEM_TOOLS_ACTIONS_MISC_FILE="$ROOT_DIR/modules/luopo/system_tools/actions_misc.sh"
LUOPO_SYSTEM_TOOLS_MISC_MAINTENANCE_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/maintenance.sh"
LUOPO_SYSTEM_TOOLS_MISC_BACKUP_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/backup_file.sh"
LUOPO_SYSTEM_TOOLS_MISC_SYNC_REMOTE_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/sync_remote.sh"
LUOPO_SYSTEM_TOOLS_MISC_RSYNC_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/sync_remote/rsync_tasks.sh"
LUOPO_SYSTEM_TOOLS_MISC_SSH_MANAGER_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/sync_remote/ssh_manager.sh"
LUOPO_SYSTEM_TOOLS_MISC_SECURITY_DISK_KERNEL_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/security_disk_kernel.sh"
LUOPO_SYSTEM_TOOLS_MISC_CLAMAV_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/security_disk_kernel/clamav.sh"
LUOPO_SYSTEM_TOOLS_MISC_DISK_MANAGER_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/security_disk_kernel/disk_manager.sh"
LUOPO_SYSTEM_TOOLS_MISC_REINSTALL_KERNEL_FILE="$ROOT_DIR/modules/luopo/system_tools/misc/security_disk_kernel/reinstall_kernel.sh"
LUOPO_SYSTEM_TOOLS_MISC_FILES=(
  "$LUOPO_SYSTEM_TOOLS_ACTIONS_MISC_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_MAINTENANCE_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_BACKUP_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_SYNC_REMOTE_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_RSYNC_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_SSH_MANAGER_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_SECURITY_DISK_KERNEL_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_CLAMAV_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_DISK_MANAGER_FILE"
  "$LUOPO_SYSTEM_TOOLS_MISC_REINSTALL_KERNEL_FILE"
)
LUOPO_SYSTEM_TOOLS_HELPERS_FILE="$ROOT_DIR/modules/luopo/system_tools/helpers.sh"
LUOPO_SYSTEM_TOOLS_HELPERS_COMMON_FILE="$ROOT_DIR/modules/luopo/system_tools/helpers/common.sh"
LUOPO_SYSTEM_TOOLS_HELPERS_ACCESS_NETWORK_FILE="$ROOT_DIR/modules/luopo/system_tools/helpers/access_network.sh"
LUOPO_SYSTEM_TOOLS_HELPERS_SSH_USERS_FILE="$ROOT_DIR/modules/luopo/system_tools/helpers/ssh_users.sh"
LUOPO_SYSTEM_TOOLS_HELPERS_SYSTEM_MAINTENANCE_FILE="$ROOT_DIR/modules/luopo/system_tools/helpers/system_maintenance.sh"
LUOPO_SYSTEM_TOOLS_HELPERS_RENDERING_FILE="$ROOT_DIR/modules/luopo/system_tools/helpers/rendering.sh"
LUOPO_SYSTEM_TOOLS_HELPER_FILES=(
  "$LUOPO_SYSTEM_TOOLS_HELPERS_FILE"
  "$LUOPO_SYSTEM_TOOLS_HELPERS_COMMON_FILE"
  "$LUOPO_SYSTEM_TOOLS_HELPERS_ACCESS_NETWORK_FILE"
  "$LUOPO_SYSTEM_TOOLS_HELPERS_SSH_USERS_FILE"
  "$LUOPO_SYSTEM_TOOLS_HELPERS_SYSTEM_MAINTENANCE_FILE"
  "$LUOPO_SYSTEM_TOOLS_HELPERS_RENDERING_FILE"
)
LUOPO_LDNMP_MENU_FILE="$ROOT_DIR/modules/luopo/ldnmp/menu.sh"
LUOPO_LDNMP_REGISTRY_FILE="$ROOT_DIR/modules/luopo/ldnmp/registry.sh"
LUOPO_LDNMP_ACTIONS_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions.sh"
LUOPO_LDNMP_ACTIONS_SITES_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_sites.sh"
LUOPO_LDNMP_SITES_ENVIRONMENT_FILE="$ROOT_DIR/modules/luopo/ldnmp/sites/environment.sh"
LUOPO_LDNMP_SITES_RECIPES_FILE="$ROOT_DIR/modules/luopo/ldnmp/sites/recipes.sh"
LUOPO_LDNMP_SITES_PHP_CMS_FILE="$ROOT_DIR/modules/luopo/ldnmp/sites/php_cms.sh"
LUOPO_LDNMP_SITES_APPS_STATIC_FILE="$ROOT_DIR/modules/luopo/ldnmp/sites/apps_static.sh"
LUOPO_LDNMP_SITE_FILES=(
  "$LUOPO_LDNMP_ACTIONS_SITES_FILE"
  "$LUOPO_LDNMP_SITES_ENVIRONMENT_FILE"
  "$LUOPO_LDNMP_SITES_RECIPES_FILE"
  "$LUOPO_LDNMP_SITES_PHP_CMS_FILE"
  "$LUOPO_LDNMP_SITES_APPS_STATIC_FILE"
)
LUOPO_LDNMP_ACTIONS_PROXY_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_proxy.sh"
LUOPO_LDNMP_ACTIONS_PROXY_CORE_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_proxy_core.sh"
LUOPO_LDNMP_ACTIONS_STREAM_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_stream.sh"
LUOPO_LDNMP_ACTIONS_SITE_STATUS_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_site_status.sh"
LUOPO_LDNMP_ACTIONS_SECURITY_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_security.sh"
LUOPO_LDNMP_ACTIONS_OPTIMIZATION_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_optimization.sh"
LUOPO_LDNMP_ACTIONS_MAINTENANCE_FILE="$ROOT_DIR/modules/luopo/ldnmp/actions_maintenance.sh"
LUOPO_LDNMP_HELPERS_FILE="$ROOT_DIR/modules/luopo/ldnmp/helpers.sh"
LUOPO_LDNMP_HELPERS_INSTALL_FILE="$ROOT_DIR/modules/luopo/ldnmp/helpers_install.sh"
LUOPO_LDNMP_HELPERS_RUNTIME_FILE="$ROOT_DIR/modules/luopo/ldnmp/helpers_runtime.sh"
LUOPO_LDNMP_HELPERS_SITE_FILE="$ROOT_DIR/modules/luopo/ldnmp/helpers_site.sh"
TOOLKIT_FILE="$ROOT_DIR/toolkit.sh"
INSTALL_FILE="$ROOT_DIR/install.sh"
UNINSTALL_FILE="$ROOT_DIR/core/uninstall.sh"
CORE_PATHS_FILE="$ROOT_DIR/core/paths.sh"
CORE_ENV_FILE="$ROOT_DIR/core/env.sh"
CORE_CLI_FILE="$ROOT_DIR/core/cli.sh"
CORE_DIAGNOSE_FILE="$ROOT_DIR/core/diagnose.sh"
CORE_PKG_FILE="$ROOT_DIR/core/pkg.sh"
CORE_FIREWALL_FILE="$ROOT_DIR/core/firewall.sh"
CORE_SSH_SYSTEM_FILE="$ROOT_DIR/core/ssh_system.sh"
CORE_DOCKER_RUNTIME_FILE="$ROOT_DIR/core/docker_runtime.sh"
CORE_RUNTIME_TEST_FILE="$ROOT_DIR/tests/core_runtime.sh"
CLI_RUNTIME_TEST_FILE="$ROOT_DIR/tests/cli_runtime.sh"
LDNMP_SYSTEM_TOOLS_RUNTIME_TEST_FILE="$ROOT_DIR/tests/ldnmp_and_system_tools_runtime.sh"
REGISTRY_FILE="$ROOT_DIR/core/menu_registry.sh"
DISPATCHER_FILE="$ROOT_DIR/core/menu_dispatcher.sh"
ENTRIES_LOAD_FILE="$ROOT_DIR/modules/entries.sh"
EDITORCONFIG_FILE="$ROOT_DIR/.editorconfig"
GITATTRIBUTES_FILE="$ROOT_DIR/.gitattributes"
SHELLCHECK_CONFIG_FILE="$ROOT_DIR/.shellcheckrc"
LINT_FILE="$ROOT_DIR/scripts/lint.sh"
PREFLIGHT_SH_FILE="$ROOT_DIR/scripts/preflight.sh"
AUTO_RELEASE_FILE="$ROOT_DIR/scripts/auto-release.sh"
VERSION_CHECK_FILE="$ROOT_DIR/scripts/check-version-sync.sh"

fail() {
  echo "::error title=smoke_menu::$*"
  echo "[FAIL] $*"
  exit 1
}

assert_file() {
  file="$1"
  [[ -f "$file" ]] || fail "missing file: $file"
}

assert_not_path() {
  path="$1"
  desc="$2"
  [[ ! -e "$path" ]] || fail "$desc (unexpected path: $path)"
}

assert_contains_fixed() {
  file="$1"
  text="$2"
  desc="$3"
  grep -Fq -- "$text" "$file" || fail "$desc (missing: $text)"
}

assert_contains_regex() {
  file="$1"
  pattern="$2"
  desc="$3"
  grep -Eq "$pattern" "$file" || fail "$desc (pattern: $pattern)"
}

assert_native_contains_fixed() {
  text="$1"
  desc="$2"
  grep -Fq -- "$text" "${LUOPO_APP_MARKET_NATIVE_FILES[@]}" || fail "$desc (missing: $text)"
}

assert_native_contains_regex() {
  pattern="$1"
  desc="$2"
  grep -Eq "$pattern" "${LUOPO_APP_MARKET_NATIVE_FILES[@]}" || fail "$desc (pattern: $pattern)"
}

assert_native_not_contains_regex() {
  pattern="$1"
  desc="$2"
  if grep -Eq "$pattern" "${LUOPO_APP_MARKET_NATIVE_FILES[@]}"; then
    fail "$desc (unexpected pattern: $pattern)"
  fi
}

assert_system_misc_contains_regex() {
  pattern="$1"
  desc="$2"
  grep -Eq "$pattern" "${LUOPO_SYSTEM_TOOLS_MISC_FILES[@]}" || fail "$desc (pattern: $pattern)"
}

assert_system_operations_contains_regex() {
  pattern="$1"
  desc="$2"
  grep -Eq "$pattern" "${LUOPO_SYSTEM_TOOLS_OPERATIONS_FILES[@]}" || fail "$desc (pattern: $pattern)"
}

assert_system_helpers_contains_fixed() {
  text="$1"
  desc="$2"
  grep -Fq -- "$text" "${LUOPO_SYSTEM_TOOLS_HELPER_FILES[@]}" || fail "$desc (missing: $text)"
}

assert_system_helpers_contains_regex() {
  pattern="$1"
  desc="$2"
  grep -Eq "$pattern" "${LUOPO_SYSTEM_TOOLS_HELPER_FILES[@]}" || fail "$desc (pattern: $pattern)"
}

assert_ldnmp_sites_contains_regex() {
  pattern="$1"
  desc="$2"
  grep -Eq "$pattern" "${LUOPO_LDNMP_SITE_FILES[@]}" || fail "$desc (pattern: $pattern)"
}

assert_not_contains_fixed() {
  file="$1"
  text="$2"
  desc="$3"
  if grep -Fq -- "$text" "$file"; then
    fail "$desc (unexpected: $text)"
  fi
}

assert_scripts_hub_menu() {
  local output

  output="$({
    # shellcheck disable=SC1090
    source "$ROOT_DIR/lang/zh_CN.sh"
    # shellcheck disable=SC1090
    source "$ROOT_DIR/core/ui.sh"
    # shellcheck disable=SC1090
    source "$SCRIPTS_HUB_FILE"
    # scripts_hub discovers this test double dynamically with command -v.
    # shellcheck disable=SC2329
    jq() {
      printf '%s\n' \
        $'luopojunzi-hysteria2-luopo\tHysteria2 一键脚本' \
        $'luopojunzi-sing-box-ev\tSing-box 一键脚本'
    }
    scripts_hub <<<"0"
  })" || fail "script hub should render indexed self-project scripts"

  [[ "$output" == *"【落魄】 Hysteria2 一键脚本"* ]] || fail "script hub should render Hysteria2"
  [[ "$output" == *"【落魄】 Sing-box 一键脚本"* ]] || fail "script hub should render Sing-box"
}

assert_scripts_hub_fallback_menu() {
  local output

  output="$({
    # shellcheck disable=SC1090
    source "$ROOT_DIR/lang/zh_CN.sh"
    # shellcheck disable=SC1090
    source "$ROOT_DIR/core/ui.sh"
    # shellcheck disable=SC1090
    source "$SCRIPTS_HUB_FILE"
    # Simulate an unavailable or broken jq before the user selects a script.
    # shellcheck disable=SC2329
    jq() {
      return 1
    }
    scripts_hub <<<"0"
  })" || fail "script hub should render fallback entries when jq cannot parse the index"

  [[ "$output" == *"【落魄】 Hysteria2 一键脚本"* ]] || fail "script hub fallback should render Hysteria2"
  [[ "$output" == *"【落魄】 Sing-box 一键脚本"* ]] || fail "script hub fallback should render Sing-box"
  [[ "$output" != *"暂无可用脚本"* ]] || fail "script hub should not be empty when jq is unavailable"
}

assert_docker_container_delete_selector() {
  local output
  output="$({
    # These mocks are invoked indirectly by the sourced Docker modules.
    # shellcheck disable=SC2329
    menu_item() {
      printf ' %s. %s\n' "$1" "$2"
    }
    # shellcheck disable=SC2329
    docker_check_ready() {
      return 0
    }
    # shellcheck disable=SC2329
    docker() {
      case "$1" in
        ps)
          printf 'aaa111\tweb [aaa111] | Up 2 hours | nginx:latest\n'
          printf 'bbb222\tdatabase [bbb222] | Exited (0) | mariadb:latest\n'
          ;;
        rm)
          printf 'REMOVED=%s\n' "$3"
          ;;
        *) return 1 ;;
      esac
    }
    # shellcheck disable=SC1090
    source "$LUOPO_DOCKER_RESOURCE_SELECTORS_FILE"
    # shellcheck disable=SC1090
    source "$LUOPO_DOCKER_RESOURCES_FILE"
    docker_remove_selected_container <<<$'2\ny'
  })" || fail "Docker container delete selector should complete with mocked resources"

  [[ "$output" == *"web [aaa111] | Up 2 hours | nginx:latest"* ]] || fail "container delete selector should show running containers"
  [[ "$output" == *"database [bbb222] | Exited (0) | mariadb:latest"* ]] || fail "container delete selector should show stopped containers"
  [[ "$output" == *"REMOVED=bbb222"* ]] || fail "container delete selector should remove the chosen container"
}

assert_docker_confirmation_case_handling() {
  local answer
  # shellcheck disable=SC1090
  source "$LUOPO_DOCKER_RESOURCE_SELECTORS_FILE"

  for answer in y Y; do
    docker_confirm_action "确认测试" <<<"$answer" >/dev/null || fail "confirmation should accept $answer"
  done
  for answer in n N; do
    if docker_confirm_action "确认测试" <<<"$answer" >/dev/null; then
      fail "confirmation should cancel on $answer"
    fi
  done
}

# The assertions below intentionally use single-quoted source text literally.
