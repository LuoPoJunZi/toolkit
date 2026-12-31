# Toolkit Directory Structure

This file describes the **current** repository layout after the native module migration.

## Goals

- Keep the entry path small: `toolkit.sh` -> `core/menu.sh` -> `modules/entries.sh`.
- Keep active features in native modules under `modules/luopo/`.
- Keep runtime helpers in `core/` or module-local helper files.
- Keep optional upstream reference snapshots local-only; do not upload `vendor/luopo.sh` to GitHub.
- Keep retired drafts and local memory out of GitHub through `.gitignore`.

## Current Tree

```text
toolkit/
├─ toolkit.sh                         # Entry script, language/CLI router, and rsync runner
├─ install.sh                         # Remote/local bootstrap installer
├─ .gitignore                         # Shared ignore rules
├─ .editorconfig                      # Editor whitespace and indentation rules
├─ .gitattributes                     # Repository line-ending policy
├─ .shellcheckrc                      # Bash static-analysis policy
├─ README.md
├─ README_en.md
├─ LICENSE
├─ CHANGELOG.md
├─ VERSION
├─ core/
│  ├─ paths.sh                        # Centralized runtime, install, data, and log paths
│  ├─ cli.sh                          # z <cmd> quick command router and help renderer
│  ├─ menu.sh                         # Independent main-menu renderer and interactive loop
│  ├─ menu_registry.sh                # Main menu registry
│  ├─ menu_dispatcher.sh              # Main menu action dispatcher
│  ├─ ui.sh                           # UI output, palette, prompt, and grouped submenu helpers
│  ├─ env.sh                          # Root guards and isolated multi-distro OS detection
│  ├─ logger.sh                       # Lazy action/error logs with size rotation
│  ├─ runtime.sh                      # Shared runtime loader and basic helpers
│  ├─ pkg.sh                          # Multi-distro package, update, cleanup, and safe dpkg helpers
│  ├─ firewall.sh                     # IP detection, SSH port detection, iptables, and DOCKER-USER rules
│  ├─ ssh_system.sh                   # Crontab, disk/swap, IPv4/DNS, BBR, and atomic SSH config helpers
│  ├─ docker_runtime.sh               # Docker readiness/install and tmux runtime helpers
│  ├─ self_update.sh                  # self-update flow
│  ├─ uninstall.sh                    # toolkit uninstall flow
│  └─ diagnose.sh                     # Atomic diagnostic bundle collector
├─ lang/
│  ├─ zh_CN.sh
│  └─ en_US.sh
├─ modules/
│  ├─ entries.sh                      # Loads entry wrappers and provides lazy module loading
│  ├─ entry_*.sh                      # Thin lazy main-menu entry wrappers
│  ├─ system_info.sh                  # 1. system information
│  ├─ system_update.sh                # 2. full system update
│  ├─ system_cleanup.sh               # 3. system cleanup
│  ├─ scripts_hub.sh                  # Retained inactive script hub
│  └─ luopo/
│     ├─ basic_tools/                 # 4. basic tools
│     ├─ bbr_management/              # 5. BBR management
│     ├─ docker/                      # 6. Docker management
│     │  ├─ manager.sh                # Docker menu loader and main menu
│     │  └─ parts/
│     │     ├─ common.sh
│     │     ├─ install_status.sh
│     │     ├─ resource_selectors.sh  # Numbered Docker resource selectors
│     │     ├─ resources.sh
│     │     └─ daemon_backup.sh
│     ├─ warp_management/             # 7. WARP management
│     ├─ network_test/                # 8. test script suite
│     ├─ ldnmp/                       # 9. LDNMP site builder
│     │  ├─ menu.sh
│     │  ├─ registry.sh
│     │  ├─ actions.sh
│     │  ├─ actions_sites.sh
│     │  ├─ sites/
│     │  │  ├─ environment.sh
│     │  │  ├─ recipes.sh             # Declarative PHP and proxied-container site recipes
│     │  │  ├─ php_cms.sh
│     │  │  └─ apps_static.sh
│     │  ├─ actions_proxy.sh
│     │  ├─ actions_proxy_core.sh
│     │  ├─ actions_stream.sh
│     │  ├─ actions_site_status.sh
│     │  ├─ actions_security.sh
│     │  ├─ actions_optimization.sh
│     │  ├─ actions_maintenance.sh
│     │  ├─ helpers.sh
│     │  ├─ helpers_install.sh
│     │  ├─ helpers_runtime.sh
│     │  └─ helpers_site.sh
│     ├─ app_marketplace/             # 10. app market
│     │  ├─ menu.sh
│     │  ├─ registry.sh
│     │  ├─ actions.sh                # Table-driven dispatch and per-group lazy loader
│     │  ├─ helpers.sh                # Menu rendering, collision-safe legacy IDs, and cache
│     │  ├─ native_apps.sh            # Full native app loader (used by CLI/tests)
│     │  └─ native/                   # split native app implementations
│     │     ├─ common.sh
│     │     ├─ ports.sh               # Port validation, selection, detection, and atomic saving
│     │     ├─ drivers.sh             # Declarative container, Compose, and script drivers
│     │     ├─ panels.sh
│     │     ├─ files_media.sh
│     │     ├─ files_media/
│     │     │  ├─ notes_bookmarks.sh
│     │     │  ├─ file_storage_sync.sh
│     │     │  ├─ media_gallery.sh
│     │     │  └─ docs_dev_data.sh
│     │     ├─ network_security.sh
│     │     ├─ network_security/
│     │     │  ├─ dns_search_speed.sh
│     │     │  ├─ cert_remote_access.sh
│     │     │  └─ tunnels.sh
│     │     └─ ai_productivity.sh
│     ├─ workspace/                   # 11. background workspace
│     ├─ system_tools/                # 12. system tools
│     │  ├─ menu.sh
│     │  ├─ registry.sh
│     │  ├─ actions.sh
│     │  ├─ actions_access.sh          # compatibility loader for access actions
│     │  ├─ access/                    # account, SSH, network, user, firewall, key actions
│     │  │  ├─ account_basics.sh
│     │  │  ├─ ssh_access.sh
│     │  │  ├─ network.sh
│     │  │  ├─ users.sh
│     │  │  ├─ firewall.sh
│     │  │  └─ ssh_keys.sh
│     │  ├─ actions_operations.sh     # operations action loader
│     │  ├─ operations/
│     │  │  ├─ host_schedule.sh
│     │  │  ├─ security_monitoring.sh
│     │  │  ├─ network_env.sh
│     │  │  └─ shell_locale.sh
│     │  ├─ actions_misc.sh           # misc action loader
│     │  ├─ misc/
│     │  │  ├─ maintenance.sh
│     │  │  ├─ backup_file.sh
│     │  │  ├─ sync_remote.sh
│     │  │  ├─ sync_remote/
│     │  │  │  ├─ rsync_tasks.sh
│     │  │  │  └─ ssh_manager.sh
│     │  │  ├─ security_disk_kernel.sh
│     │  │  └─ security_disk_kernel/
│     │  │     ├─ clamav.sh
│     │  │     ├─ disk_manager.sh
│     │  │     └─ reinstall_kernel.sh
│     │  ├─ helpers.sh                # helper loader
│     │  └─ helpers/
│     │     ├─ common.sh
│     │     ├─ access_network.sh
│     │     ├─ ssh_users.sh
│     │     ├─ system_maintenance.sh
│     │     └─ rendering.sh
├─ integrations/
│  ├─ index.json                      # Approved one-click scripts
│  ├─ fetcher.sh                      # Download/cache wrapper
│  ├─ verifier.sh                     # Hash/source verification
│  └─ runners.sh                      # Safe execution wrapper
├─ scripts/
│  ├─ auto-release.sh
│  ├─ check-version-sync.sh
│  ├─ lint.sh
│  ├─ preflight.sh
│  └─ preflight.ps1
├─ tests/
│  ├─ smoke_menu.sh                   # Smoke-suite runner and compatibility entry point
│  ├─ smoke/                          # Focused static smoke checks by subsystem
│  │  ├─ common.sh
│  │  ├─ core_menu.sh
│  │  ├─ docker_warp.sh
│  │  ├─ ldnmp_workspace.sh
│  │  ├─ app_marketplace.sh
│  │  ├─ system_tools.sh
│  │  └─ runtime.sh
│  ├─ core_runtime.sh                 # Core uniqueness, OS detection, pkg, SSH, DOCKER-USER, and logger tests
│  ├─ cli_runtime.sh                  # CLI routing, install/update/uninstall, diagnostics, and system_info tests
│  ├─ menu_runtime.sh                 # Lazy-loading, rendering, dispatch, and EOF behavior
│  ├─ app_marketplace_runtime.sh      # Port, failure-path, and backup/restore behavior
│  └─ ldnmp_and_system_tools_runtime.sh # LDNMP, BBRv3, and system tools safety/EOF checks
├─ docs/
│  ├─ DIRECTORY_STRUCTURE.md
│  ├─ RUN_CHECKLIST.md
│  ├─ STRUCTURE_OPTIMIZATION_LOG.md
│  ├─ UPSTREAM_ATTRIBUTION.md
│  ├─ VENDOR_DEPENDENCY_AUDIT.md
│  └─ ...
├─ vendor/                            # Optional local-only upstream reference snapshots
├─ data/                              # Runtime state/cache/backups, ignored where generated
└─ logs/                              # Runtime logs, ignored
```

## Active Runtime Path

```text
toolkit.sh
  -> core/menu.sh
     -> core/menu_registry.sh
     -> core/menu_dispatcher.sh
     -> modules/entries.sh
        -> modules/entry_*.sh
           -(on selection)-> modules/luopo/*/menu.sh
```

## Vendor / Legacy Policy

- Active modules must not call:
  - `ensure_luopo_vendor_loaded`
  - `run_luopo_compat_menu`
  - `luopo_*_require_vendor_runtime`
  - module-local `legacy_bridge.sh`
- `modules/compat/` has been removed.
- `vendor/luopo.sh` is local-only and ignored by Git. Attribution is documented in `docs/UPSTREAM_ATTRIBUTION.md`.
- Retired drafts stay local only:
  - `modules/menus/`
  - `modules/extended_menus.sh`
  - `modules/singbox.sh`
  - `LOCAL_SESSION_MEMORY.md`
  - `kejilion_upstream.sh`
  - `vendor/luopo.sh`

## Notes

- `data/state/`, `data/backups/`, `data/cache/`, and `logs/` are runtime-generated and ignored.
- `integrations/index.json` is the source of truth for one-click script definitions.
- Main-menu entry wrappers lazy-load their business modules on first use; do not restore eager feature sourcing in `core/menu.sh`.
- Arrays declared by lazily sourced modules must use `declare -gA` when they need to survive the loader's function scope.
- Main and category menus parse each registry row with Bash `read`; avoid command substitutions for individual fields inside render loops.
- The Tools, WARP, Network test, Docker, Site builder, Workspace, and System tools menus each store display order, category headings, labels, and action handlers in one ordered list and share the grouped renderer in `core/ui.sh`.
- App-market rendering builds its labels and installed-state lookup once per render; native app implementations load only after an app is selected.
- Native app port helpers live in `app_marketplace/native/ports.sh`; diagnostics go to stderr so captured stdout remains a single validated port.
- Shared app workflows handle failed dependencies, unavailable Docker, callbacks, and persistence explicitly rather than relying on `set -e` inside conditional calls.
- Tracked Bash files use two-space indentation and are checked by `bash -n`, ShellCheck, and read-only shfmt validation through `scripts/lint.sh`.
- Preflight checks staged and unstaged diffs, then calls `scripts/lint.sh` once. The `--syntax-only` option uses the same tracked-file collection when ShellCheck or shfmt is unavailable.
- Shell and documentation files use LF line endings on every platform.
- Main menu numbering is registry-driven and currently reserves:
  - `99` update toolkit
  - `88` uninstall toolkit
  - `0` exit
