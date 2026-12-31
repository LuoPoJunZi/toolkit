# Structure Optimization Log

## Purpose
- Record completed structural work locally.
- Prevent repeated refactors and repeated audits.
- Keep the remaining work list explicit after each round.

## Working Rules
- Any structure-level change must be appended here.
- If a module is detached from `ensure_luopo_vendor_loaded`, record it here.
- If shared runtime helpers are extracted from `vendor/luopo.sh`, record them here.
- If a module still depends on vendor for business logic, note that separately from runtime coupling.
- `vendor/luopo.sh` is local-only backup/reference material. Structure work should migrate runtime usage into `core/` and `modules/luopo/`, and the snapshot must not be uploaded to GitHub.

## Progress Timeline

### 2026-12-31 - Structure Optimization Phase 1

Completed:
- Split `modules/luopo/system_tools/actions_access.sh` into focused access modules under `modules/luopo/system_tools/access/`, while retaining the original file as a compatibility loader.
- Split the large smoke test into focused files under `tests/smoke/` and kept `tests/smoke_menu.sh` as the stable runner used by CI and local preflight.
- Renamed the global package wrappers to `luopo_install_package()` and `luopo_remove_package()` so project helpers no longer collide with the POSIX `install` command or generic `remove` names.
- Updated runtime tests, smoke assertions, directory documentation, and contributor guidance for the new structure.

Validation:
- `bash -n` passes for every shell file, including the new access and smoke modules.
- `tests/smoke_menu.sh` passes all five runtime suites and the routing assertions.

Follow-up:
- Core runtime lazy loading and a broader distribution CI matrix should be introduced after startup measurements and runner compatibility checks, so the next phase can keep behavior stable while reducing cold-start work.

### 2026-12-31 - Runtime Reliability and Performance Review
Completed:
- Hardened shared app uninstall drivers so container/image/Compose cleanup must succeed before application data is removed; added a second confirmation in shared app menus and preserved FRP's shared configuration directory.
- Cached app access IP lookups per menu render, removed the repeated global `jq` installation from generic Docker app preparation, and added a lock around concurrent `appno.txt` state rewrites.
- Made unknown CLI application numbers return a non-zero status, kept known slug compatibility without loading all native modules for unknown slugs, and propagated `opencode` installer failures.
- Standardized the file-manager function's EOF and return paths and added regression coverage for cancellation, Docker cleanup failures, CLI errors, and remote installer failures.

Validation:
- Windows preflight passed `git diff --check`, Bash syntax checks, version synchronization, core/CLI/menu/app-market/LDNMP runtime tests, and menu smoke checks.
- Strict ShellCheck and shfmt checks passed for all tracked Bash files.

### 2026-08-21 - Retired Hidden Modules
Completed:
- Removed the retired `oracle_cloud` and `cluster_control` entry files and native module trees.
- Removed both modules from the entry loader and smoke-test inventory.
- Replaced patch-based semantic releases with `YY.M.D` calendar versions based on the triggering commit date converted to Asia/Shanghai.
- Kept historical migration notes below as an audit trail.

### 2026-04-17 - Round 1
Completed:
- Added vendor dependency audit document:
  - `docs/VENDOR_DEPENDENCY_AUDIT.md`
- Added shared runtime layer:
  - `core/runtime.sh`
- Loaded shared runtime from:
  - `core/menu.sh`
- Extracted first shared runtime helpers from vendor:
  - color variables
  - `send_stats`
  - `install`
  - `remove`
  - `break_end`
- Detached these modules from vendor bootstrap:
  - `basic_tools`
  - `network_test`

Remaining after round:
- `app_marketplace`
- `bbr_management`
- `cluster_control`
- `ldnmp`
- `oracle_cloud`
- `system_tools`
- `warp_management`
- `workspace`

### 2026-04-17 - Round 2
Completed:
- Expanded `core/runtime.sh` with:
  - `install_docker`
  - `tmux_run`
  - `tmux_run_d`
  - `bbr_on`
  - `server_reboot`
  - `add_sshpasswd`
- Detached these modules from vendor bootstrap:
  - `workspace`
  - `bbr_management`
  - `oracle_cloud`

Remaining after round:
- `app_marketplace`
- `cluster_control`
- `ldnmp`
- `system_tools`
- `warp_management`

### 2026-04-17 - Round 3
Completed:
- Detached `warp_management` from vendor bootstrap
- Detached `cluster_control` from vendor bootstrap
- Replaced cluster vendor dependency `run_commands_on_servers` with native helper:
  - `luopo_cluster_run_commands_on_servers`
- Converted `app_marketplace` bootstrap to native path by default
- Added app marketplace native helpers for:
  - IP detection
  - domain prompt
  - container firewall allow/block
  - proxy-domain config removal
- Kept LDNMP reverse-proxy creation as on-demand vendor fallback via wrapper:
  - `luopo_app_marketplace_ldnmp_proxy`

Remaining after round:
- `app_marketplace`
- `ldnmp`
- `system_tools`

### 2026-04-17 - Round 4
Completed:
- Converted `system_tools` bootstrap to native path by default
- Added native `system_tools` helpers for:
  - `root_use`
  - `check_crontab_installed`
  - `prefer_ipv4`
  - `restart_ssh`
  - `current_timezone`
  - `set_timedate`
- Replaced broad bootstrap coupling with narrow on-demand vendor wrapper:
  - `luopo_system_tools_run_vendor_function`
- Kept legacy-heavy operational actions as explicit fallback wrappers instead of deleting backup logic

Remaining after round:
- `ldnmp`
- `app_marketplace` narrow reverse-proxy fallback
- `system_tools` narrow legacy action fallback

### 2026-04-17 - Round 5
Completed:
- Converted `ldnmp` bootstrap to native path by default
- Replaced menu status banner direct vendor call with wrapper:
  - `luopo_ldnmp_render_status_banner`
- Switched `ldnmp` action dispatch to current-shell on-demand vendor loading:
  - `luopo_ldnmp_require_vendor_runtime`
- Kept legacy site-management business logic intact as backup-driven execution path for now

Remaining after round:
- `ldnmp` broad legacy business fallback
- `app_marketplace` narrow reverse-proxy fallback
- `system_tools` narrow legacy action fallback

### 2026-04-17 - Round 6
Completed:
- Split `ldnmp` monolithic action file into focused modules:
  - `actions_sites.sh`
  - `actions_proxy.sh`
  - `actions_maintenance.sh`
- Reduced `actions.sh` to dispatcher/aggregator role
- Synced smoke checks and directory documentation to the new `ldnmp` structure

Remaining after round:
- `ldnmp` broad legacy business fallback
- `app_marketplace` narrow reverse-proxy fallback
- `system_tools` narrow legacy action fallback

### 2026-04-17 - Round 7
Completed:
- Split `system_tools` monolithic action file into focused modules:
  - `actions_access.sh`
  - `actions_operations.sh`
  - `actions_misc.sh`
- Reduced `system_tools/actions.sh` to dispatcher/aggregator role
- Synced smoke checks and directory documentation to the new `system_tools` structure

Remaining after round:
- `ldnmp` broad legacy business fallback
- `app_marketplace` narrow reverse-proxy fallback
- `system_tools` narrow legacy action fallback

### 2026-04-17 - Round 8
Completed:
- Reduced `system_tools` legacy fallback surface by moving these helpers to native implementation:
  - `iptables_open`
  - `new_ssh_port`
  - `add_swap`
  - `create_user_with_sshkey`
  - `auto_optimize_dns`
  - `linux_update`
  - `linux_clean`
  - `f2b_status`
  - `f2b_install_sshd`
  - `k_info`
- Added supporting native helpers:
  - `save_iptables_rules`
  - `fix_dpkg`
  - `luopo_system_tools_write_dns`

Remaining after round:
- `ldnmp` broad legacy business fallback
- `app_marketplace` narrow reverse-proxy fallback
- `system_tools` remaining legacy action fallback:
  - SSH/user creation and SSH-key flows
  - swap / mirror / firewall subpanels
  - DNS UI / reinstall / kernel / language / file-manager class menus

### 2026-04-17 - Round 9
Completed:
- Isolated remaining legacy fallback paths into dedicated bridge files:
  - `modules/luopo/app_marketplace/legacy_bridge.sh`
  - `modules/luopo/ldnmp/legacy_bridge.sh`
  - `modules/luopo/system_tools/legacy_bridge.sh`
- Removed mixed legacy bridge logic from native helper files
- Finalized native-vs-legacy layering:
  - native helpers stay in `helpers.sh`
  - legacy fallback stays in `legacy_bridge.sh`
  - dispatch remains in `actions.sh`

Remaining after round:
- `ldnmp` legacy business logic still broad, but structurally isolated
- `app_marketplace` narrow reverse-proxy fallback structurally isolated
- `system_tools` remaining legacy action fallback structurally isolated

### 2026-04-17 - Round 10
Completed:
- Synchronized `tests/smoke_menu.sh` with the new bridge layering
- Added explicit smoke coverage for:
  - `modules/luopo/app_marketplace/legacy_bridge.sh`
  - `modules/luopo/ldnmp/legacy_bridge.sh`
  - `modules/luopo/system_tools/legacy_bridge.sh`
- Updated assertions so native `helpers.sh` files are checked for:
  - sourcing the dedicated bridge file
  - no longer embedding legacy bridge functions inline
- Corrected `docs/DIRECTORY_STRUCTURE.md` so helper vs bridge responsibilities match the current codebase
- Completed a static boundary check confirming vendor-only functions now live in `legacy_bridge.sh` for the remaining isolated fallback modules

Remaining after round:
- No new structure blockers found
- Remaining work is business-logic migration depth, not menu/bootstrap structure

### 2026-04-17 - Round 11
Completed:
- Migrated the `app_marketplace` reverse-proxy path off its dedicated vendor bridge
- Removed `modules/luopo/app_marketplace/legacy_bridge.sh`
- Rewired app-market proxy creation through native `ldnmp` helper flow
- Started deep extraction of `ldnmp` native site/runtime helpers into `modules/luopo/ldnmp/helpers.sh`
- Replaced several `system_tools` legacy wrapper entry points with native menus:
  - DNS management
  - SSH key management
  - iptables/firewall management
  - fail2ban management

Remaining after round:
- `ldnmp` still has broad legacy business functions, but its common site/proxy skeleton is being pulled local
- `system_tools` still keeps some legacy heavy tools (`dd_xitong`, kernel/file/env/log class menus), though the high-frequency ops path is now more native

## Current Remaining Core Targets
Heavy target left:
- `ldnmp` legacy business actions

Narrow fallback targets still using backup logic on demand:
- `app_marketplace`
- `system_tools`
- `ldnmp`

## Definition of “Done” for Structure Work
- Module no longer requires `ensure_luopo_vendor_loaded` during normal menu bootstrap
- Module runtime dependencies come from `core/` or module-local helpers
- Compat layer is only used for true legacy fallback paths

### 2026-04-18 - Round 12
Completed:
- Reduced `ldnmp` legacy coupling from global action bootstrap to explicit per-action fallback
- Moved common `ldnmp` runtime helpers into native module code:
  - `ldnmp_v`
  - `luopo_ldnmp_render_status_banner`
  - `nginx_http_on`
  - `check_crontab_installed`
  - `save_iptables_rules`
  - `close_port`
  - `block_container_port`
- Removed the status-banner wrapper from `modules/luopo/ldnmp/legacy_bridge.sh`
- Replaced several remaining `system_tools` legacy menus with native module menus:
  - network card / interface helpers
  - log viewing helpers
  - environment variable helpers
  - shell prompt theme helpers
  - system language switching helpers
  - command favorites launcher
  - system backup / restore / delete menu
  - file manager
  - trash / safe-delete helper
  - rsync remote sync manager and cron runner
  - mirror switching fallback removed from legacy bridge
  - ClamAV Docker-based scan menu
  - SSH remote connection manager
  - disk partition manager
  - reinstall system menu
  - ELRepo kernel manager
  - kernel parameter optimization menu

Result:
- `modules/luopo/system_tools` no longer depends on a module-local legacy bridge.
- `modules/luopo/system_tools/legacy_bridge.sh` was removed after all wrappers were migrated.
- Updated smoke assertions so legacy-backed routes are explicit and native routes stay native-first

Remaining after round:
- `ldnmp` still has selected heavy actions that intentionally load the vendor backup on demand
- `system_tools` no longer has active legacy fallback wrappers
- `vendor/luopo.sh` remains local-only backup/reference material, not the active primary implementation

### 2026-04-18 - Round 13
Completed:
- Migrated the remaining active `ldnmp` vendor-backed menu actions into native module code:
  - full LDNMP install
  - WordPress install
  - nginx-only install
  - load-balance reverse proxy
  - Stream four-layer proxy
  - site data/status management
  - Fail2ban-based protection menu
  - LDNMP optimization menu
  - restore/update flows now use native install/update helpers
- Added native LDNMP install/runtime helpers:
  - `root_use`
  - `ldnmp_install_status_one`
  - `check_port`
  - `check_disk_space`
  - `check_swap`
  - `install_dependency`
  - `default_server_ssl`
  - `install_ldnmp_conf`
  - `install_ldnmp`
  - `install_certbot`
  - `nginx_upgrade`
  - `patch_wp_url`
- Removed `modules/luopo/ldnmp/legacy_bridge.sh`.
- Removed `modules/compat/` from active bootstrap and deleted its bridge files.
- Removed the unused compat source from `warp_management`.
- Expanded smoke checks to assert that active modules no longer load compat/legacy bridge paths.
- Split LDNMP proxy/ops actions into focused files:
  - `actions_proxy_core.sh`
  - `actions_stream.sh`
  - `actions_site_status.sh`
  - `actions_security.sh`
  - `actions_optimization.sh`
- Split LDNMP helper layers into focused files:
  - `helpers_install.sh`
  - `helpers_runtime.sh`
  - `helpers_site.sh`

Result:
- `modules/luopo/*` no longer calls the vendor loader in active menu code.
- `vendor/luopo.sh` remains local-only backup/reference only.

Remaining after round:
- Optional future cleanup:
  - split `modules/luopo/ldnmp/actions_sites.sh` by site family if it keeps growing
  - split `modules/luopo/system_tools/actions_misc.sh` by maintenance family if it keeps growing
- Linux runtime validation should still be performed on a VPS because this Windows workspace does not provide Bash.

### 2026-04-19 - Round 14
Completed:
- Removed `vendor/luopo.sh` from Git tracking policy; it is now local-only and ignored.
- Removed unused placeholder core files:
  - `core/mirrors.sh`
  - `core/rollback.sh`
- Updated smoke checks so CI verifies `vendor/luopo.sh` is not tracked.
- Kept `scripts/lint.sh` behavior unchanged for this round; strict linting should be enabled separately after a full formatting pass.

Result:
- GitHub repository no longer carries the large vendor snapshot.
- Active runtime remains native-module based.

Remaining after round:
- Split large native files when convenient:
  - `modules/luopo/app_marketplace/native_apps.sh`
  - `modules/luopo/system_tools/actions_misc.sh`
  - `modules/luopo/docker/manager.sh`

### 2026-04-19 - Round 15
Completed:
- Split the large app-market native implementation file:
  - `modules/luopo/app_marketplace/native_apps.sh` is now a small loader.
  - Shared native helpers moved to `modules/luopo/app_marketplace/native/common.sh`.
  - Panel/operations apps moved to `native/panels.sh`.
  - File, sync, media, and personal-data apps moved to `native/files_media.sh`.
  - Network/security/certificate/tunnel apps moved to `native/network_security.sh`.
  - Monitoring, AI, automation, and productivity apps moved to `native/ai_productivity.sh`.
- Updated smoke checks to validate native app functions across the split module set.

Result:
- The app-market native implementation is no longer a single 2000+ line file.
- `actions.sh` still sources `native_apps.sh`, so external behavior and menu dispatch remain unchanged.

Remaining after round:
- Split large native files when convenient:
  - `modules/luopo/system_tools/actions_misc.sh`
  - `modules/luopo/docker/manager.sh`

### 2026-04-19 - Round 16
Completed:
- Split the large system-tools misc action file:
  - `modules/luopo/system_tools/actions_misc.sh` is now a small loader.
  - General maintenance helpers moved to `misc/maintenance.sh`.
  - Backup, trash, and file-manager menus moved to `misc/backup_file.sh`.
  - Rsync and SSH connection manager menus moved to `misc/sync_remote.sh`.
  - ClamAV, disk, reinstall, ELRepo, and kernel optimization menus moved to `misc/security_disk_kernel.sh`.
- Updated smoke checks to validate system-tools misc functions across the split module set.

Result:
- System tools misc actions are no longer concentrated in a single 1400+ line file.
- `actions.sh` still sources `actions_misc.sh`, so menu dispatch remains unchanged.

Remaining after round:
- Split large native files when convenient:
  - `modules/luopo/docker/manager.sh`

### 2026-04-19 - Round 17
Completed:
- Split the Docker manager:
  - `modules/luopo/docker/manager.sh` keeps the main `docker_manager` menu and loads focused parts.
  - Shared Docker helpers moved to `docker/parts/common.sh`.
  - Install/status/cleanup/uninstall actions moved to `docker/parts/install_status.sh`.
  - Container/image/network/volume menus moved to `docker/parts/resources.sh`.
  - Daemon config, mirror, IPv6, backup, migration, and restore flows moved to `docker/parts/daemon_backup.sh`.
- Updated smoke checks to validate the split Docker part files are loaded.

Result:
- Docker management is no longer a single 700+ line file.
- Main menu behavior remains unchanged because `entry_docker_management` still calls `docker_manager`.

Remaining after round:
- Optional future cleanup:
  - Split `modules/luopo/system_tools/helpers.sh` by helper family if new helpers keep accumulating.

### 2026-04-19 - Round 19
Completed:
- Split the system-tools helper file:
  - `modules/luopo/system_tools/helpers.sh` is now a small loader.
  - Bootstrap and package-recovery helpers moved to `helpers/common.sh`.
  - Root, SSH, firewall, swap, and IP helpers moved to `helpers/access_network.sh`.
  - SSH-key and user-table helpers moved to `helpers/ssh_users.sh`.
  - Timezone, DNS, update, cleanup, and Fail2ban helpers moved to `helpers/system_maintenance.sh`.
  - Menu rendering and display helpers moved to `helpers/rendering.sh`.
- Updated smoke checks to validate helper functions across the split helper set.

Result:
- System tools helpers are now organized by purpose instead of living in one shared file.
- `menu.sh` still sources `helpers.sh`, so menu rendering behavior remains unchanged.

Remaining after round:
- Optional future cleanup:
  - Split `modules/luopo/ldnmp/actions_sites.sh` if site installers keep growing.

### 2026-04-19 - Round 18
Completed:
- Split the system-tools operations action file:
  - `modules/luopo/system_tools/actions_operations.sh` is now a small loader.
  - Hostname, crontab, and hosts-file operations moved to `operations/host_schedule.sh`.
  - Traffic guard, Telegram monitoring, and Fail2ban operations moved to `operations/security_monitoring.sh`.
  - Mirror, DNS, network card, log, and environment-variable operations moved to `operations/network_env.sh`.
  - Shell prompt theme and locale operations moved to `operations/shell_locale.sh`.
- Updated smoke checks to validate operations functions across the split module set.

Result:
- System tools operations are no longer concentrated in a single 700+ line file.
- `actions.sh` still sources `actions_operations.sh`, so menu dispatch remains unchanged.

Remaining after round:
- Optional future cleanup:
  - Split `modules/luopo/system_tools/helpers.sh` by helper family if new helpers keep accumulating.

### 2026-04-19 - Round 20
Completed:
- Split the LDNMP site installer actions into focused site-family files:
  - `modules/luopo/ldnmp/sites/environment.sh`
  - `modules/luopo/ldnmp/sites/php_cms.sh`
  - `modules/luopo/ldnmp/sites/apps_static.sh`
- Reduced `modules/luopo/ldnmp/actions_sites.sh` to a loader that only sources the focused site action files.
- Updated smoke checks so LDNMP site action assertions scan the loader plus all split site-family files.
- Updated directory documentation to show the new `ldnmp/sites/` layer.

Result:
- LDNMP site installers are no longer concentrated in a single large file.
- Menu dispatch remains unchanged because `actions.sh` still sources `actions_sites.sh`.

Remaining after round:
- Optional future cleanup:
  - Split `tests/smoke_menu.sh` into smaller smoke suites if it keeps growing.
  - Continue small-file cleanup only when a native module crosses an uncomfortable size threshold.

### 2026-04-19 - Round 21
Completed:
- Split the large app-market files/media implementation loader into focused native groups:
  - `modules/luopo/app_marketplace/native/files_media/notes_bookmarks.sh`
  - `modules/luopo/app_marketplace/native/files_media/file_storage_sync.sh`
  - `modules/luopo/app_marketplace/native/files_media/media_gallery.sh`
  - `modules/luopo/app_marketplace/native/files_media/docs_dev_data.sh`
- Split the large app-market network/security implementation loader into focused native groups:
  - `modules/luopo/app_marketplace/native/network_security/dns_search_speed.sh`
  - `modules/luopo/app_marketplace/native/network_security/cert_remote_access.sh`
  - `modules/luopo/app_marketplace/native/network_security/tunnels.sh`
- Kept `files_media.sh` and `network_security.sh` as stable loaders so the outer native app loader remains unchanged.
- Updated smoke checks and directory documentation for the deeper app-market native layers.

Result:
- The two largest app-market native files are now small loader files plus focused implementation groups.
- App-market dispatch and menu behavior remain unchanged.

Remaining after round:
- Optional future cleanup:
  - Split `tests/smoke_menu.sh` if it becomes difficult to maintain.
  - Split individual app groups only if a specific group grows beyond comfortable review size.

### 2026-04-19 - Round 22
Completed:
- Split system-tools sync/remote actions into focused files:
  - `modules/luopo/system_tools/misc/sync_remote/rsync_tasks.sh`
  - `modules/luopo/system_tools/misc/sync_remote/ssh_manager.sh`
- Split system-tools security/disk/kernel actions into focused files:
  - `modules/luopo/system_tools/misc/security_disk_kernel/clamav.sh`
  - `modules/luopo/system_tools/misc/security_disk_kernel/disk_manager.sh`
  - `modules/luopo/system_tools/misc/security_disk_kernel/reinstall_kernel.sh`
- Kept `sync_remote.sh` and `security_disk_kernel.sh` as stable loaders for existing dispatch and cron runner paths.
- Updated smoke checks and directory documentation for the deeper system-tools misc layers.

Result:
- System-tools misc actions are grouped by operational domain instead of broad mixed-purpose files.
- Existing menu dispatch and `toolkit.sh rsync_run` behavior remain unchanged.

Remaining after round:
- Optional future cleanup:
  - Split `modules/luopo/system_tools/actions_access.sh` if access/user/network helpers keep growing.
  - Split test files by domain if smoke coverage becomes cumbersome to review.

### 2026-04-19 - Round 23
Completed:
- Unified submenu visual style around the `========================================` title frame.
- Reworked section headings to use the terminal-friendly `---- 分类标题 ----` style instead of line-wrapped headings.
- Expanded WARP management from a single launcher into status, management, and common-operation sections.
- Kept WARP direct operations conservative: use `warp-cli`/`warp-svc` when available and fall back to guidance/official script when not available.
- Added smoke assertions for WARP registry/dispatcher and category heading support in LDNMP/system-tools menus.

Result:
- Submenus now share a clearer visual language.
- WARP is no longer a one-item submenu.

Remaining after round:
- Optional future cleanup:
  - Extract shared menu-rendering helpers if more menus are added.
  - Add live Linux runtime validation for WARP service commands on a VPS with WARP installed.

### 2026-07-31 - Round 24
Completed:
- Added repository-wide formatting and static-analysis policy through `.editorconfig`, `.gitattributes`, and `.shellcheckrc`.
- Standardized all tracked Bash files with shfmt using two-space indentation, case indentation, and binary-operator line breaks.
- Changed `scripts/lint.sh` from best-effort checks to enforced Bash syntax, ShellCheck (`info` and above), and read-only shfmt validation.
- Extended CI with strict lint and semantic-version/changelog consistency checks.
- Fixed audit findings involving argument quoting, array-safe command execution, filename-safe cleanup, cron path handling, WARP launcher placeholders, and backup/archive discovery.
- Added `scripts/preflight.sh` as the shared Bash verification entrypoint and updated the Windows wrapper to detect Git Bash from custom installation drives.
- Updated smoke assertions, README files, directory documentation, and the runtime checklist for the new standards.

Result:
- The full tracked Bash codebase passes ShellCheck and shfmt validation under one reproducible rule set.
- CI now fails on syntax, static-analysis, formatting, or version-metadata drift instead of silently continuing.

Remaining after round:
- Run live Linux/VPS checks for operations that require Docker, iptables, cron, disks, or WARP services.

### 2026-09-01 - Round 25
Completed:
- Added `docker/parts/resource_selectors.sh` as the shared numbered selector for containers, images, networks, and volumes.
- Changed Docker resource actions to display current objects in place instead of requiring users to leave the action and memorize names or IDs.
- Kept a second confirmation for destructive actions and added previews plus confirmation before image or volume cleanup.
- Added mocked behavior coverage proving container deletion lists both running and stopped containers and removes the selected item.

Result:
- Container, image, network, and volume workflows now use a consistent `list -> numbered choice -> confirmation when destructive` interaction.
- The audit found that comparable workspace, user, site, and backup deletion flows already display their current objects in the same screen.

Remaining after round:
- Run live Docker validation on a Linux VPS, especially network disconnect formatting and attached-resource failure messages.

### 2026-09-12 - Round 26
Completed:
- Added a shared lazy loader in `modules/entries.sh` and converted every active main-menu entry to load its business module on first use.
- Removed eager business-module sourcing from `core/menu.sh` while keeping the registry, dispatcher, UI, environment, logging, and runtime layers available at startup.
- Reworked app-market rendering to build label and installed-state associative lookups once per render instead of repeatedly scanning the registry and `/home/docker/appno.txt` for every item.
- Deferred all native app implementations until the user selects an app; opening, backing up, restoring, or leaving the app market no longer loads them.
- Added isolated behavioral smoke coverage for entry lazy loading, legacy app ID compatibility, render caching, and deferred native-app loading.

Result:
- On the Windows Git Bash benchmark, median main-menu source time fell from about `3323 ms` to `803 ms` (about 76% faster).
- Median app-market first-render time fell from about `13389 ms` to `1201 ms` (about 91% faster).
- The first explicit native-app load measured about `1414 ms` including main-menu and app-market loader startup; this cost is paid only when an app is selected.

Remaining after round:
- Run the same timing checks on a Linux VPS, where process startup and filesystem behavior differ from Git Bash on Windows.
- Run live install/update/uninstall checks for representative app-market entries.

### 2026-10-07 - Round 27
Completed:
- Reviewed upstream `kejilion.sh` 4.5.11 at commit `6beba29450a31525fd38d02a36487841934febf3`, focusing on menus and application state/validation.
- Fixed an app-market lazy-loading regression: associative arrays declared inside the module loader now explicitly use global scope and retain legacy ID mappings after the loader returns.
- Extracted `render_main_menu` from the interactive loop and removed repeated field-extraction command substitutions from main-menu rendering and dispatch.
- Applied direct registry-row parsing to Tools, WARP, Network test, and Workspace menus while preserving their labels, ordering, categories, and alignment.
- Removed a nested translation-formatting subshell and reused the shared UI renderer for submenu rows.
- Added `tests/menu_runtime.sh` for real lazy loading, bilingual rows, dispatch/pause behavior, app marker migration/cache invalidation, and EOF handling. Every behavioral assertion has an explicit failure path.
- Main-menu and affected submenu loops now return cleanly when input ends.
- Fixed both quality-check entrypoints to invoke `bash -n` once per file: passing multiple script paths to one invocation only checks the first script. Updated the Windows fallback command accordingly.

Result:
- On the same Windows Git Bash benchmark, median main-menu startup plus one render improved from `3849 ms` to `549 ms` (about 86% less time).
- Median network-test menu startup plus one render improved from `3916 ms` to `500 ms` (about 87% less time).
- The benchmark measures rendering, whereas Round 26's main-menu measurement only loaded the menu module; their numbers should not be compared directly.

Remaining after round:
- Measure representative menu timings and run live operations on a Linux VPS.
- Review application marker identity/migration and atomic persistence before changing the state-file format.

### 2026-10-07 - Round 28
Completed:
- Reproduced a shared app-install bug where port-conflict diagnostics on stdout became part of the captured Docker port argument.
- Extracted `native/ports.sh` for integer/range validation, normalized ports, cancellation/EOF, exact socket checks with ss/netstat, saved-port fallback, and atomic port-file replacement.
- Changed individual container status checks from a full container list plus grep to exact Docker container inspection.
- Added explicit dependency and Docker-daemon checks. Shared app menus stop on failed install/update/uninstall callbacks or persistence instead of recording success or continuing post-install hooks.
- Shared single-container installation now pulls the target image before invoking an installer that may remove an existing container. Eight Compose wrappers pass an empty single-image argument and retain their own `docker compose pull` workflows.
- Application marker helpers explicitly return write failures and invalidate the render cache before mutations; the numeric state-file format is unchanged.
- Backups use unique temporary files and publish complete archives only after tar succeeds. Restore validates an archive first, reports extraction failures honestly, accepts Y/y, and cancels on EOF.
- Added `tests/app_marketplace_runtime.sh` with isolated socket/Docker failure doubles, both shared app-menu variants, atomic-save failure coverage, and real tar backup/restore round-trips in temporary directories.
- Updated native-loader routing checks, directory documentation, both README files, and the live VPS checklist.

Result:
- Full tracked Bash files plus new modules/tests pass ShellCheck at `info` severity and shfmt validation.
- Windows preflight passes syntax, strict lint, version synchronization, menu runtime checks, app-market runtime checks, and routing smoke checks.
- Tests cover shared single-container, Compose, and no-port action menus, failed writes/downloads/callbacks, real temporary-directory backup/restore, and rejection of corrupt archives.

Remaining after round:
- Run live Linux socket checks and representative app installs/updates/uninstalls on a disposable VPS.
- Review numeric current/legacy app-ID collisions and migrate marker identity with a separately tested compatibility strategy.
- Audit application-specific callbacks that intentionally suppress Docker errors; shared menus can only detect errors those callbacks propagate.

### 2026-12-11 - Round 29

- Consolidated the Site builder and System tools display order, category headings, labels, and handlers into one registry per menu. Both menus use a shared renderer that draws rows directly, eliminating two command substitutions per item and repeated registry scans. Both return cleanly on EOF.
- Consolidated Bash syntax checks into `scripts/lint.sh`. Preflight invokes it once, using `--syntax-only` when lint tools are unavailable. File discovery reads NUL-delimited Git paths and propagates Git errors. Preflight checks both staged and unstaged diffs.
- Added smoke coverage for grouped rendering, route selection, failed actions, invalid input, and return behavior. Strict Windows preflight passed, and a temporary Git repository verified paths with spaces, syntax errors beyond the first file, and Git enumeration failures.
- Windows Git Bash medians over five render-only runs fell from `2034 ms` to `6 ms` for Site builder and from `3462 ms` to `10 ms` for System tools. The benchmark preloads both modules and stubs the Site builder status probe. Both rendered outputs have identical SHA-256 hashes before and after the change.

### 2026-12-20 - Round 30 (Phase 1)

Completed:
- Fixed Windows PowerShell 5.1 native-probe stderr handling and added staged diff validation in `scripts/preflight.ps1`.
- Added centralized runtime/install/data/log path definitions in `core/paths.sh`.
- Refactored `core/env.sh` to parse `/etc/os-release` in a subshell without leaking global variables, detect multi-distro OS families and package managers without silent exit on non-Debian hosts, and own canonical `root_use()`.
- Refactored `core/ui.sh` with `NO_COLOR`/TTY-aware `luopo_init_colors()`, EOF-safe `confirm()`, and reusable grouped submenu helpers (`ui_frame_line`, `ui_sep_line`, `ui_category_header`, `ui_confirm_yn`, `ui_dispatch_grouped_rows`, `ui_run_grouped_submenu`).
- Refactored `core/logger.sh` for lazy directory creation and 1 MiB log rotation.
- Extracted shared core system services into `core/pkg.sh`, `core/firewall.sh`, `core/ssh_system.sh`, and `core/docker_runtime.sh`, keeping `core/runtime.sh` as a lightweight loader and helper module.
- Fixed POSIX `/usr/bin/install -*` passthrough, single-refresh batch package installation, non-destructive `fix_dpkg`, multi-network/host-network `DOCKER-USER` rule ordering, SSH port lockout protection, non-destructive `sshd_config.d` conflict handling with `sshd -t` validation/rollback, `bbr_off()` cleanup of `/etc/sysctl.d/99-luopo-bbr.conf`, and `pipefail`-safe crontab helpers.
- Removed duplicate/colliding global helper definitions across `modules/luopo/ldnmp/`, `modules/luopo/system_tools/`, and `modules/luopo/app_marketplace/`, replaced `grep -oP` in LDNMP helpers with portable `awk`/`sed`, and wired `luopo_bbr_disable_alpine()` to `bbr_off()`.
- Removed 6 dead accessor functions from `core/menu_registry.sh`.
- Added `tests/core_runtime.sh` and updated `tests/smoke_menu.sh` to enforce single canonical `core/` definitions and zero global function collisions.

### 2026-12-20 - Round 30 (Phase 2)

Completed:
- Wired `modules/system_update.sh` and `modules/system_cleanup.sh` to multi-distro `luopo_system_update_all` and `luopo_system_cleanup_all` in `core/pkg.sh`.
- Upgraded `core/diagnose.sh` to stage system summary, logs, and recent journal output into a temporary directory and atomically publish a `.tar.gz` bundle under `LUOPO_BACKUP_DIR`.
- Added `core/cli.sh` implementing `z <cmd>` subcommand routing (`info`, `update`, `clean`, `install`, `remove`, `uninstall`, service controls, module shortcuts, `app [id|slug]`, `ssh`, `swap`, `time`, `diagnose`, `help`, `version`), wired it into `toolkit.sh`, and synced `k_info()` in `system_tools/helpers/rendering.sh` to the single-source CLI help output.
- Fixed `luopo_system_tools_current_swap_info()` to use `LC_ALL=C free -m` and replaced `tr | head` with `dd | tr | cut` in credential generation to avoid `SIGPIPE` failures.
- Hardened `install.sh` (clean directory sync preserving `data/` and excluding local-only docs, overridable `LUOPO_BIN_PATH`, ownership-verified legacy `k` cleanup, and sourceable `main` guard).
- Hardened `core/self_update.sh` (official GitHub raw installer URL, `AUTO_LAUNCH=0` to prevent nested interactive launches, EOF safety, action logging) and `core/uninstall.sh` (honest deletion reporting, ownership-verified legacy `k` and custom shortcut cleanup, EOF/cancel pause handling).
- Updated `luopo_system_tools_set_shortcut()` to respect `LUOPO_BIN_PATH`, handle EOF, and guard `/usr/bin` symlink creation.
- Refactored `modules/system_info.sh` with `luopo_sysinfo_*` namespacing, 40-char `====` framing, subshell-safe OS parsing, ARM64 CPU/frequency detection, `LC_ALL=C` memory parsing, consolidated network metadata probes, `/proc` guards, and bilingual `LANG_CHOICE` rendering.
- Expanded `tests/core_runtime.sh` uniqueness scanning to root modules, added `tests/cli_runtime.sh`, and updated `tests/smoke_menu.sh` to prevent unconditional `k` deletion and retired short-link regressions.

### 2026-12-20 - Round 30 (Phase 3)

Completed:
- Unified Menus `4` (`basic_tools`), `5` (`bbr_management`), `6` (`docker`), `7` (`warp_management`), `8` (`network_test`), and `11` (`workspace`) onto the single-array grouped menu engine in `core/ui.sh`, removing 16 dead field-getter functions and separate section arrays.
- Eliminated `eval` execution in `basic_tools` (using safe `luopo_pkg_install`/`luopo_pkg_remove` token splitting and subshell directory isolation) and `network_test` (using temp-directory `luopo_network_test_run_remote` downloads and validated target input for `nexttrace`).
- Removed `--no-check-certificate` and CWD script littering from `bbr_management/helpers.sh`, added EOF handling and `LUOPO_BBR_FORCE_MENU` testing support in `bbr_management/menu.sh`.
- Removed duplicate loop-end pauses in `warp_management/menu.sh` and upgraded `luopo_warp_mode_menu()` to a clean EOF-safe loop with immediate `0` return.
- Fixed `workspace` session deletion (`tmux kill-session` directly), added numbered selector + `(Y/N)` confirmation, switched `tmux_run`/`tmux_run_d` to positional args, guarded `.bashrc` SSH mode snippet with interactive TTY checks and marker-based atomic removal, and moved `send_stats` out of the redraw loop.
- Namespaced `docker/parts/` internals, removed `ensure_apt` in favor of multi-distro `core/pkg.sh` and `install_docker`, added EOF guards and `DOCKER_ACTION_CANCELLED` pause suppression across all 6 Docker menus, added resource preview before `docker system prune`, fixed shell injection in volume backup/restore via `-e BACKUP_NAME`, added archive validation + rollback on Docker data restore, and implemented `luopo_docker_ssh_migrate()`.
- Updated `tests/smoke_menu.sh` and expanded `tests/menu_runtime.sh` to verify all 6 grouped menus plus BBR/Docker EOF safety, zero-pause cancellation, cleanup preview, volume backup safety, custom package splitting, and `.bashrc` marker lifecycle.

### 2026-12-20 - Round 30 (Phase 4)

Completed:
- Resolved all 31 active-vs-legacy numeric ID collisions in `app_marketplace/helpers.sh` via `luopo_app_marketplace_safe_legacy_id()` and pruned `LUOPO_APP_MARKETPLACE_LEGACY_IDS` to genuinely retired IDs only (retaining `[10]="60"`).
- Rewrote `appno.txt` mutations in `native/common.sh` to use atomic `mktemp` + `awk` + `mv -f` replacement instead of in-place `sed -i`.
- Fixed cross-module reverse-proxy lazy loading in `ldnmp/helpers_site.sh` (`ldnmp_install_status` / `nginx_install_status` load `sites/environment.sh` on demand) and guarded `ipv4_address` expansion and proxy error propagation in `native/common.sh`.
- Replaced the 190-line `case` dispatcher in `app_marketplace/actions.sh` with a table-driven `LUOPO_APP_MARKETPLACE_ROUTES` map and per-group lazy loader (`luopo_app_marketplace_load_native_group`), plus on-demand `ldnmp/helpers_site.sh` fallback for standalone backup/restore calls.
- Added declarative container, Compose, and remote-script drivers in `native/drivers.sh` (with `LUOPO_DOCKER_APP_ROOT`, secondary host-port conflict checks, Docker-daemon guard before uninstall, subshell `$PWD`-safe Compose execution, `-p` project isolation via `luopo_app_compose_resolve_project`, and `curl -fsSL` temp-file script execution).
- Migrated all 46 apps across `panels.sh`, `ai_productivity.sh`, `files_media/*.sh`, and `network_security/*.sh` onto the shared drivers and unified all shared and custom Level-3 submenus to 40-char `ui_frame_line` single-column frames with EOF-safe input and immediate `0` return.
- Applied app-specific fixes and feature restorations: `onepanel`/`nezha`/`safeline` safe script downloads without `-k` and strict status recording; `npm` and `openlist` post-install credential hints; `adguardhome`/`npm`/`syncthing` secondary port checks; `dify` and `karakeep` isolated Compose projects and `.env` preservation/secret generation; `immich` `IMMICH_PORT` + random `DB_PASSWORD`; `linkwarden` custom `NEXTAUTH_URL` preservation; `lucky` bounded startup wait and error propagation; `n8n` error propagation and uninstall proxy cleanup; `rustdesk` shared-image guard on uninstall; and multi-arch `snowdreamtech/frps` + `snowdreamtech/frpc` with restored `frpc` tunnel rule CRUD (`add`, `list`, `remove`, supporting both `[[proxies]]` and legacy `[service]` blocks).
- Synced `tests/smoke_menu.sh`, `docs/DIRECTORY_STRUCTURE.md`, and expanded `tests/app_marketplace_runtime.sh` with collision isolation, Compose isolation/env preservation/`$PWD` safety, FRP CRUD/custom menu EOF, and proxy safety tests.

### 2026-12-20 - Round 30 (Phase 5)

Completed:
- Hardened LDNMP helpers (`helpers_site.sh`, `helpers_install.sh`, `sites/environment.sh`): added `LUOPO_WEB_ROOT`, `luopo_ldnmp_validate_domain` path-traversal protection, `(Y/N)` repeat-domain confirmation, portable `awk` DB credential lookups replacing `grep -oP`, listener-only `ss` port-owner termination (no outbound connection kills), subshell `$PWD`-safe Compose operations, IP-SAN self-signed HTTPS support, and install-guard error propagation preventing `/home/web/docker-compose.yml` overwrites.
- Extracted declarative site and proxied-container recipes into `modules/luopo/ldnmp/sites/recipes.sh`, migrating `php_cms.sh` and `apps_static.sh` onto reusable helpers with pull-before-remove and explicit `break_end` pauses on leaf actions.
- Fixed LDNMP proxy/maintenance/UI modules: resolved unbound `$port` in `luopo_ldnmp_reverse_proxy_ip_port`, added `stream {}` auto-include + multi-backend/IPv6/`nginx -t` rollback in `actions_stream.sh`, restored Clone Domain / Alias Domain / phpMyAdmin / GoAccess / HTTP sites listing in `actions_site_status.sh`, added customizable CC parameters + Cloudflare Real-IP toggle in `actions_security.sh`, replaced stub Option 5 with real gzip/static-cache tuning + `nginx -t` rollback in `actions_optimization.sh`, added atomic backups, safe `chmod 600` scheduled remote backups, archive-validated rollback restore, and pull-before-remove PHP/MySQL/Redis updaters in `actions_maintenance.sh`.
- Upgraded `modules/luopo/bbr_management/` into a cross-distro native BBR / BBRv3 manager with pure-`awk` x86_64 psABI detection (`luopo_bbr_detect_x86_64_level`), XanMod install/remove with last-kernel safety guard (`LUOPO_BOOT_DIR`), and optional TCPX suite access.
- Hardened `modules/luopo/system_tools/` and unified Level-3 submenus to 40-char `ui_frame_line` single-column frames with EOF-safe reads and `(Y/N)` confirmations: removed render-time `sshd_config` mutation in `modify_ssh_port_menu`, switched SSH edits to `luopo_sshd_set_option`, fixed `iptables` Option 4 SSH lockout via `luopo_detect_ssh_port`, replaced `jhb.ovh` with native IPv6 recovery, added `visudo -cf` drop-in validation, literal `/etc/hosts` deletion preserving localhost, safe remote script downloads, inode-preserving `/etc/fstab` cleanup and `/`+`/boot` format protection, `0600` + delimiter-validated + `0`-cancel-safe atomic `rsync_tasks` and `ssh_manager`, ClamAV exit-code `1` warning handling, `$PWD`-isolated `file_menu`, and `LUOPO_*` test path overrides.
- Updated `tests/core_runtime.sh` to scan untracked `modules/luopo/**/*.sh` for function collisions, added `tests/ldnmp_and_system_tools_runtime.sh`, wired it into `tests/smoke_menu.sh`, and synced `docs/DIRECTORY_STRUCTURE.md`.

### 2026-12-20 - Round 30 (Phase 6)

Completed:
- Updated `luopo_cli_run_app()` in `core/cli.sh` to resolve slug handlers through `LUOPO_APP_MARKETPLACE_ROUTES` for per-group lazy loading (`z app <slug>`, `z frps`, `z frpc`), and replaced backslash-continued `case` patterns in `luopo_dispatch_cli()` with clean single-line `case` arms.
- Fixed heredoc redirection order in `modules/luopo/system_tools/actions_access.sh` (`cat >>"$HOME/.bashrc" <<'EOF'`) and replaced literal tab characters in `tests/cli_runtime.sh` with `printf` escapes for strict `shfmt -i 2 -ci -bn` compliance.
- Synchronized `README.md` and `README_en.md` (keeping `VERSION` at `26.12.11`) with `z <cmd>` CLI shortcuts, shared core services, unified 40-char grouped menu UI, declarative App Marketplace drivers, declarative LDNMP recipes, cross-distro BBR/XanMod BBRv3, and the 6-suite automated test setup.
- Updated `docs/RUN_CHECKLIST.md` (current `12 -> 65` CLI help and valid option numbers, unified BBR/LDNMP/App Market/Docker checks) and `docs/VENDOR_DEPENDENCY_AUDIT.md` (Round 30 architecture refactor summary).
- Verified syntax across all active `.sh` files (tracked and untracked), static LF/UTF-8/formatting checks, and full Windows preflight suite (`tests/smoke_menu.sh` + 5 runtime suites).
