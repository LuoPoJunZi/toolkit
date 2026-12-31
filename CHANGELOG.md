# Changelog

## 26.12.31

### 主要变化
- 应用卸载流程增加二次确认，并验证容器、镜像和 Compose 清理结果；只有清理成功后才删除应用数据，FRP 共用配置目录也得到保留。
- 应用市场缓存同一菜单绘制中的访问 IP，去除每次通用 Docker 应用操作重复安装 `jq` 的开销，并为 `appno.txt` 状态写入增加文件锁。
- CLI 未知应用编号现在返回明确的非零错误码；未知应用标识不再加载全部原生应用模块，同时保留已知短标识的兼容路由。
- 修复 `opencode` 安装脚本失败仍返回成功的问题，统一文件管理器 EOF 返回路径，并补充卸载失败保护、CLI 错误和安装失败回归测试。
- 完成 Windows 完整预检与全部跟踪 Bash 文件的 ShellCheck、shfmt 严格检查。

## 26.12.29

### 主要变化
- style(ui): compact menu labels, status banners, and separators to 40 columns (c51f76a)
- fix: resolve shellcheck info warnings and shfmt formatting (9315fd5)

## 26.12.28

### 主要变化
- refactor: overhaul core services, CLI routing, drivers, and menus (c2ac3f9)

## 26.12.11

### 主要变化

- 建站管理和系统工具各用一份注册表维护菜单分组、文案和操作入口，共用绘制逻辑，输入结束时正常返回。
- 减少菜单绘制时的重复查找和子进程。在 Windows Git Bash 的单次绘制测试中，建站管理中位数从 `2034 ms` 降到 `6 ms`，系统工具从 `3462 ms` 降到 `10 ms`，绘制输出逐字节一致。计时不含模块加载和建站状态查询。
- Bash 预检统一调用 `scripts/lint.sh`，语法检查只执行一次。预检覆盖暂存和未暂存的差异，正确处理带空格的脚本路径，并保留缺少工具时的语法检查模式。
- 补充菜单分组、路由、失败处理和退出行为的回归测试，同步中英文 README 与目录说明。

## 26.10.7

### 主要变化

- 修复按需加载后应用市场关联数组失效的问题，保留应用标签、安装状态和旧编号兼容。
- 主菜单及基础工具、WARP、网络测试、后台工作菜单直接解析注册项，减少子进程开销；Windows Git Bash 中主菜单启动加一次绘制中位数约从 `3849 ms` 降至 `549 ms`。
- 应用端口统一校验、支持取消，修复冲突提示混入 Docker 参数的问题；端口配置采用原子保存，损坏配置可回退读取容器映射。
- 共用应用流程显式处理依赖、Docker 服务、安装/更新回调与状态保存失败；单容器安装先下载镜像，Compose 应用保留自身镜像组下载流程。
- 应用备份采用唯一临时文件，压缩成功后才发布完整备份；还原前检查压缩包，失败时不误报完成。
- 修复预检仅检查首个 Bash 文件的缺陷，新增菜单、应用失败路径和真实压缩包回归测试，并同步中英文 README、目录说明与运行清单。

## 26.9.12

### 主要变化

- 主菜单入口统一使用共享按需加载器，启动时不再预载未选择的业务模块，保持入口结构轻量一致。
- 应用市场改为每次绘制只读取一次应用标签和安装状态，并在用户选择具体应用后才加载原生应用实现。
- Windows Git Bash 基准中，主菜单加载中位数约从 `3323 ms` 降至 `803 ms`，应用市场首屏约从 `13389 ms` 降至 `1201 ms`。
- 补充懒加载、旧应用编号兼容、状态迁移和缓存失效的行为测试，同步中英文 README、目录结构与运行检查文档。
- 全部受跟踪 Bash 文件通过 ShellCheck `info` 级别、shfmt、语法检查、版本同步和菜单烟测。

## 26.9.1

### 主要变化
- feat: improve Docker resource management UX (93fa696)
- docs: use official GitHub install link (6650756)

## 26.8.31

### 主要变化
- feat: remove script hub from main menu (b400814)
- chore(release): keep version for script hub fallback (0461edb)

## 26.8.29

### 主要变化

- 全面检查主菜单、子菜单和应用市场，确认主菜单编号连续、48 个应用市场入口注册与分发完整。
- 修复网络测试中的失效短链接，改用可访问的维护源，并统一关键下载地址为 HTTPS 和失败即停止。
- 应用市场改为直接使用本地维护清单，不再进入菜单时同步未使用的远程索引仓库。
- 容器应用更新改为先拉取新镜像再重建；Compose 应用更新保留现有环境文件、数据和重要凭据。
- 更新 Portainer CE LTS 与 Stirling PDF 镜像来源，并补充应用更新安全性烟测和运行检查项。

## 26.8.21

### 主要变化

- 删除甲骨文云脚本合集和服务器集群控制的入口及功能代码。
- 修复脚本中心缺少 `jq` 或索引解析失败时不显示内容的问题。
- 版本号改为按修改提交时间转换到上海时区后生成的 `YY.M.D` 格式。
- 完善删除文件场景下的本地严格预检和菜单烟测。

## 1.0.4

### 主要变化
- fix(ci): support Ubuntu shellcheck (d03a4b1)

## 1.0.3

### 主要变化
- chore: standardize shell code quality (16ed4a4)

## 1.0.2

### 主要变化

- 主菜单标题和启动横幅改为语言文件驱动，英文界面不再显示中文快捷启动提示。
- 菜单 `4` 的运行时标题统一为“脚本中心”，与主菜单短标签保持一致。
- 新增 Windows 本地预检脚本 `scripts/preflight.ps1`，可自动检测 Git Bash 或 WSL 并运行 Bash 语法检查和菜单烟测。
- README 中英文和目录结构文档已同步 Windows 预检入口与新脚本位置。
- 菜单烟测新增主菜单标题国际化、英文快捷启动文案和脚本中心标题断言。

## 1.0.1

### 主要变化

- 主菜单 `1-13` 文案改为更短、更均衡的 4-5 字风格：系统概览、系统更新、系统清理、脚本中心、基础工具、BBR管理、Docker、WARP管理、网络测试、建站管理、应用市场、后台工作、系统工具。
- 同步更新英文界面短标签，使中英文主菜单都保持更整齐的视觉长度。
- README 中英文和运行检查清单已同步新的主菜单展示名称。
- 功能入口和编号保持不变，仍为连续编号 `1-13 / 99 / 88 / 0`。

## 1.0.0

### 主要变化

- 正式版主菜单调整为连续编号 `1-13 / 99 / 88 / 0`，整体保持单列、清晰、易扫描的 VPS 运维菜单风格。
- 主菜单当前提供系统信息、系统更新、系统清理、一键脚本中心、基础工具、BBR、Docker、WARP、测试脚本合集、LDNMP 建站、应用市场、后台工作区、系统工具等核心能力。
- 一键脚本中心仅展示 LuoPo 自维护脚本，包括 Hysteria2 与 Sing-box，并保留下载缓存和 SHA256 校验执行链路。
- Docker 管理已覆盖安装升级、状态查看、容器/镜像/网络/卷管理、清理、IPv6、备份迁移还原等常用操作。
- LDNMP 建站、应用市场、后台工作区、系统工具等模块已迁移到 `modules/luopo/` 原生模块体系，主运行路径不再依赖旧兼容层。
- 甲骨文云脚本合集和服务器集群控制代码仍保留在仓库中，但当前从主菜单隐藏，后续可按需要恢复入口。
- README 中英文、目录结构文档、运行检查清单、语言文案和菜单烟测断言已同步当前正式版菜单。
- 后续 GitHub Release 描述必须包含“主要变化”，方便维护者和用户区分不同版本差异。

## 0.9.14
- Auto release: v0.9.14
- chore: limit script hub to luopo scripts (327ae04)

## 0.9.13
- Auto release: v0.9.13
- feat: expand warp menu and unify submenu style (c7a6a08)

## 0.9.12
- Auto release: v0.9.12
- refactor: deepen native module splits (3a20538)

## 0.9.11
- Auto release: v0.9.11
- refactor: split ldnmp site actions (11c904a)

## 0.9.10
- Auto release: v0.9.10
- refactor: split system tools operations and helpers (aacad1a)

## 0.9.9
- Auto release: v0.9.9
- refactor: split large native module files (7a075f7)
- fix(ci): guard fixed-string grep patterns (da6a8e9)

## 0.9.8
- Auto release: v0.9.8
- chore: keep vendor snapshot local only (74fc7ad)

## 0.9.7
- Auto release: v0.9.7
- fix(ci): restore uptime kuma app market entry (15a9fea)
- fix(ci): relax app market backup shortcut assertion (bb29d51)

## 0.9.6
- Auto release: v0.9.6
- style: organize app market menu categories (c0b0713)

## 0.9.5
- Auto release: v0.9.5
- style: normalize submenu numbering and layout (4e7de1a)
- chore: make auto release patch only (105eb12)

## 0.9.4
- Auto release: v0.9.4
- style: align long submenu columns (e6a00ff)

## 0.9.3
- Auto release: v0.9.3
- style: simplify ldnmp menu layout (94c0005)

## 0.9.2
- Auto release: v0.9.2
- fix: remove dangling system tools declarations (8ccdfc7)
- docs: refresh architecture documentation (741a2b8)

## 0.9.1
- Auto release: v0.9.1
- chore: keep retired menu drafts local (7c2070c)

## 0.9.0
- Auto release: v0.9.0
- refactor: complete native module migration (8b7255b)

## 0.8.1
- Auto release: v0.8.1
- refactor: reduce luopo legacy fallbacks (170d0f0)

## 0.8.0
- Manual release: v0.8.0
- refactor: deepen native ldnmp and system tools structure
- refactor: remove app marketplace proxy bridge and reuse native ldnmp helpers
- docs: sync structure optimization log and dependency audit

## 0.7.30
- Auto release: v0.7.30
- feat: complete native app marketplace entries (95eed6c)

## 0.7.29
- Auto release: v0.7.29
- feat: add native ai and ops app entries (55e3cb4)

## 0.7.28
- Auto release: v0.7.28
- feat: add native compose app marketplace entries (7a343af)

## 0.7.27
- Auto release: v0.7.27
- feat: add native core app marketplace entries (e94ea0d)

## 0.7.26
- Auto release: v0.7.26
- refactor: narrow app marketplace scope (f293bdd)

## 0.7.25
- Auto release: v0.7.25
- feat: add more native app marketplace entries (41f2e70)

## 0.7.24
- Auto release: v0.7.24
- refactor: complete native ldnmp routing (b79aaee)

## 0.7.23
- Auto release: v0.7.23
- refactor: add native ldnmp commerce installers (83fc9dc)

## 0.7.22
- Auto release: v0.7.22
- refactor: add native ldnmp forum installers (5ac31b5)

## 0.7.21
- Auto release: v0.7.21
- refactor: add native ldnmp blog installers (90b5b1b)

## 0.7.20
- Auto release: v0.7.20
- refactor: add native ldnmp site utilities (54f0c90)

## 0.7.19
- Auto release: v0.7.19
- refactor: route system tools bbr shortcut natively (a7be9d5)

## 0.7.18
- Auto release: v0.7.18
- refactor: deepen native ldnmp operations (4203549)

## 0.7.17
- Auto release: v0.7.17
- feat: expand native app marketplace coverage (43c3424)

## 0.7.16
- Auto release: v0.7.16
- refactor: complete native system tools routing (7a62790)

## 0.7.15
- Auto release: v0.7.15
- refactor: deepen system tools and ldnmp routing (6720994)

## 0.7.14
- Auto release: v0.7.14
- refactor: deepen native system tools actions (be7da79)

## 0.7.13
- Auto release: v0.7.13
- refactor: move system tools menu flow into luopo layer (470591c)

## 0.7.12
- Auto release: v0.7.12
- feat: expand native app marketplace docker handlers (bad4094)

## 0.7.11
- Auto release: v0.7.11
- feat: add native app marketplace handlers for core docker apps (5ddcd76)

## 0.7.10
- Auto release: v0.7.10
- refactor: render and dispatch app marketplace in luopo layer (392f819)

## 0.7.9
- Auto release: v0.7.9
- docs: refresh run checklist for current menu layout (abcada0)

## 0.7.8
- Auto release: v0.7.8
- refactor: align menu action names with luopo handlers (d1016c1)

## 0.7.7
- Auto release: v0.7.7
- refactor: remove obsolete compat menu shims (2ec41e0)

## 0.7.6
- Auto release: v0.7.6
- refactor: extract ldnmp and system tools menus (17efa9f)

## 0.7.5
- Auto release: v0.7.5
- refactor: extract warp and app marketplace menus (d834f09)

## 0.7.4
- Auto release: v0.7.4
- refactor: move docker management under luopo modules (884475c)

## 0.7.3
- Auto release: v0.7.3
- refactor: extract cluster control menu (f679ecc)

## 0.7.2
- Auto release: v0.7.2
- refactor: extract oracle cloud menu (55c3a00)

## 0.7.1
- Auto release: v0.7.1
- refactor: extract workspace basic tools and bbr menus (033f4a2)

## 0.7.0
- Auto release: v0.7.0
- refactor: modularize menu routing and extract network test suite (90d52b5)
- fix(ci): drop stale app market contribution assertion (b054365)
- style: remove duplicate app market separator (1d14f85)
- style: trim third-party app list from app market (15d0900)
- style: refresh visible luopo branding in compat layer (645157c)

## 0.6.1
- Auto release: v0.6.1
- refactor: standardize launcher on z only (595afc8)

## 0.6.0
- Auto release: v0.6.0
- refactor: rename compatibility layer files to luopo (4cffa0b)
- style: refresh cloned submenu branding and fix display text (4bf8260)

## 0.5.1
- Auto release: v0.5.1
- fix: support remote bootstrap install via z domain (013120f)

## 0.5.0
- Auto release: v0.5.0
- feat: mirror kejilion menus 4-14 via compatibility layer (c9624a9)
- Update README_en.md (9362638)
- Update README.md (cf7a116)

## 0.4.0
- Auto release: v0.4.0
- fix: avoid double-enter on menu return paths (ec443e2)
- feat: replace toolkit menus 5-15 with a kejilion/sh 4-14 compatibility layer
- feat: vendor upstream compatibility layer in `vendor/luopo.sh` with telemetry/self-install disabled
- docs: add upstream attribution notes and sync zh/en README to the cloned menu structure

## 0.3.3
- Auto release: v0.3.3
- feat: expand docker management suite and add route smoke checks (9cc6233)

## 0.3.2
- Auto release: v0.3.2
- feat: switch system info to single-column layout and refresh READMEs (dd0a354)
- chore: restore docs tracking and keep local ignore rules (d9e8c46)
- fix(ci): disable brittle submenu mapping assertion (afcfca0)
- fix(ci): make case label extraction independent of ')' spacing (136b435)
- fix(ci): skip menu 0 in submenu case mapping check (144a8dd)
- fix(ci): preserve line boundaries when parsing case labels (a25befe)
- fix(ci): tolerate shfmt spacing in case label parsing (dfad182)
- fix(ci): simplify smoke script for runner compatibility (94fa469)
- chore(ci): add ERR trap for smoke diagnostics (b5eaf34)
- fix(ci): allow shfmt spacing in 99|00 case assertion (8677168)
- chore(ci): emit smoke failure annotations for debugging (3e07a23)
- fix(ci): stabilize smoke checks and lint submenu scripts (51ba838)
- docs: add run-level checklist for all menus (99d2819)

## 0.3.1
- Auto release: v0.3.1
- fix: avoid silent no-op for remote script actions (33be5f1)

## 0.3.0
- Auto release: v0.3.0
- refactor: modularize submenus and harden menu action reliability (22e36dd)
- Update LICENSE (ce1e511)

## 0.2.0
- Auto release: v0.2.0
- style: improve main menu spacing and column alignment (1d3aed0)
- docs: remove duplicated language link blocks from READMEs (ed09c60)
- docs: sync multilingual READMEs and release version badges (b2635a1)
- docs: add multilingual README language-switch section (9c48ef6)
- chore: refine auto-release version bump policy (406661c)

## 0.1.4
- Auto release: v0.1.4
- docs: rewrite README with structured toolkit guide (dbb6008)

## 0.1.3
- Auto release: v0.1.3
- feat: polish toolkit UI, script hub grouping, and update UX (6a75b4a)

## 0.1.2
- Auto release: v0.1.2
- style: refine system info layout and silent auto-launch install (e161299)

## 0.1.1
- Auto release: v0.1.1
- ci: add automatic release workflow with version bump (a3b2415)
- feat: add uninstall menu and improve update/install flow (7607b9b)
- feat: improve system info view and streamline one-click script execution (e204bf5)
- docs: polish v0.1.0 usage and switch launcher to z (bed9f31)
- first commit (273c4c1)

## 0.1.0
- Initial release of LuoPo VPS Toolkit.
- Added pure menu-driven toolkit for Ubuntu/Debian.
- Added core menu items:
  - system info
  - system update
  - system cleanup
  - one-click scripts hub
  - Docker management
  - self-update
- Added one-click script integrations with SHA256 verification:
  - LuoPoJunZi/hysteria2-luopo
  - LuoPoJunZi/sing-box-ev
  - fscarmen/sing-box
  - eooce/sing-box
  - yonggekkk/sing-box-yg
  - 233boy/sing-box
- Added self-update rollback on failure.
- Added installer deployment to `/opt/luopo-toolkit`.
- Added launcher commands:
  - `luo`
  - `z`
