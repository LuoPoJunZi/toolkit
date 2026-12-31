<h1 align="center">⚙️ LuoPo VPS Toolkit</h1>
<div align="center">

一个面向 VPS 新手站长的终端工具箱。<br>
目标：**安装即用、菜单清晰、常见运维操作低门槛完成**。

[![Language](https://img.shields.io/badge/Language-Bash-4EAA25?style=flat-square&logo=gnu-bash)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/Platform-Ubuntu%20%7C%20Debian-0A66C2?style=flat-square)](#)
[![Version](https://img.shields.io/github/v/release/LuoPoJunZi/toolkit?display_name=tag&style=flat-square&label=Version)](https://github.com/LuoPoJunZi/toolkit/releases)
[![License](https://img.shields.io/badge/License-GPL--3.0-blue.svg?style=flat-square)](LICENSE)

<br>

[![简体中文](https://img.shields.io/badge/简体中文-2f4858?style=for-the-badge)](README.md)
[![ENGLISH](https://img.shields.io/badge/ENGLISH-2f4858?style=for-the-badge)](README_en.md)

</div>

---

## 简介

`LuoPo VPS Toolkit` 是一个纯 Bash 的 VPS 菜单工具箱，聚焦 Ubuntu / Debian 场景，面向新手站长提供“可视化菜单 + 一键操作”的运维体验。

## 快速开始

### 1) 一键安装（推荐）

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/LuoPoJunZi/toolkit/main/install.sh)
```

### 2) 启动命令

```bash
z
```

英文界面：

```bash
z en
```

### 3) CLI 快捷命令

```bash
z help                                    # 查看全部快捷指令（与菜单 12 -> 65 同步）
z version                                 # 查看工具箱版本
z info                                    # 查看系统概览
z diagnose                                # 收集原子打包的诊断日志 (.tar.gz)
z update | z clean                        # 系统更新 / 系统清理
z install <pkg...> | z remove <pkg...>    # 多发行版安装 / 卸载软件包
z start|stop|restart|status|enable <svc...> # 服务控制 (systemctl/rc-service/service)
z docker [install|ps|img|net|vol|status]  # Docker 快捷入口
z web [status|opt]                        # LDNMP 站点状态与优化入口
z app [id|slug]                           # 应用市场或直达指定应用
z frps | z frpc                           # FRP 服务端 / 客户端管理
z ssh [port|key|remote]                   # SSH 端口 / 密钥 / 远程连接
z swap [MB]                               # 虚拟内存管理
z port | z dns | z time [TZ]              # 防火墙 / DNS / 时区
z dd | z nhyh | z trash | z backup        # 重装 / 内核优化 / 回收站 / 备份
z rsync | z disk | z ssl                  # 远程同步 / 硬盘管理 / 站点与证书状态
```

## 主菜单（当前实现）

```text
========================================
LuoPo VPS Toolkit v{VERSION} (快捷启动: z)
========================================
 1.  系统概览
 2.  系统更新
 3.  系统清理
 4.  基础工具
 5.  BBR管理
 6.  Docker
 7.  WARP管理
 8.  网络测试
 9.  建站管理
 10. 应用市场
 11. 后台工作
 12. 系统工具
----------------------------------------
 99. 更新脚本
 88. 卸载脚本
 0.  退出脚本
========================================
请输入选择:
```

## 复刻说明

- 当前可见主菜单入口 `4-12` 基于 `kejilion/sh` 的相关功能体系做了本地模块化复刻；甲骨文云脚本合集和服务器集群控制已从项目代码中移除。
- 本地模块优先保留上游菜单结构、子菜单层级、外部脚本调用方式与运行习惯，便于后续继续二次开发。
- 上游来源与本地适配说明见：[docs/UPSTREAM_ATTRIBUTION.md](docs/UPSTREAM_ATTRIBUTION.md)。
- 当前本地适配主要包括：关闭上游遥测、关闭上游自安装副作用、将活动菜单迁移到 `modules/luopo/` 原生模块。`vendor/luopo.sh` 仅允许作为本地来源参考文件保留，不再上传到 GitHub 仓库。

## 当前架构状态

- 主入口与 CLI 路由：`toolkit.sh` + `core/cli.sh`（支持 `z <cmd>` 子命令直达，并与菜单 `12 -> 65` 共用同一份帮助输出）
- 注册驱动菜单与统一 UI 引擎：`core/menu.sh`、`core/menu_registry.sh`、`core/menu_dispatcher.sh`、`core/ui.sh`（主菜单、二级及三级子菜单统一为 40 字符 `====` 单列分组风格，输入结束安全退出，危险操作统一 `(Y/N)` 确认，`0` 返回无多余暂停）
- 共享核心服务层：`core/paths.sh`、`core/env.sh`、`core/pkg.sh`、`core/firewall.sh`、`core/ssh_system.sh`、`core/docker_runtime.sh`、`core/diagnose.sh`（优先适配 Ubuntu/Debian，同时兼容 `apt`/`dnf`/`yum`/`apk`/`pacman`/`zypper` 多发行版；内置 SSH 端口防失联保护、`sshd -t` 校验回滚、`DOCKER-USER` 防火墙规则顺序保护与原子 `.tar.gz` 诊断包）
- 活动功能模块：`modules/luopo/`
- 声明式应用市场（`modules/luopo/app_marketplace/`）：首屏单次读取本地状态，旧编号防冲突映射与带锁原子 `appno.txt` 写入；通过 `LUOPO_APP_MARKETPLACE_ROUTES` 按分类懒加载（包括 `z app <slug>`、`z frps`、`z frpc`）；容器、Compose 与远端脚本统一复用 `native/drivers.sh` 声明式驱动，卸载时二次确认并验证 Docker 清理结果后才删除数据，支持 Compose `-p` 项目隔离、保留 `.env` 与隔离 `$PWD`、副端口冲突检测、先拉取后重建及多架构 FRP（`snowdreamtech/frps`、`frpc`）穿透规则增删改查
- 声明式建站管理（`modules/luopo/ldnmp/`）：PHP 与反代容器站点复用 `sites/recipes.sh` 配方，支持域名路径穿越校验、IP-SAN 自签 HTTPS、Stream 四层代理 `stream {}` 自动引入与 `nginx -t` 回滚、克隆/关联域名、phpMyAdmin、GoAccess、Cloudflare 真实 IP 及备份校验回滚还原
- 自动化验证套件（`tests/`）：`smoke_menu.sh` 串联 `core_runtime.sh`、`cli_runtime.sh`、`menu_runtime.sh`、`app_marketplace_runtime.sh` 与 `ldnmp_and_system_tools_runtime.sh`
- 保留但未启用：脚本中心代码 `modules/scripts_hub.sh` 与索引 `integrations/index.json`
- 上游参考备份：`vendor/luopo.sh` 可本地保留，但不上传 GitHub

当前活动运行路径不再依赖：

- `modules/compat/`
- `legacy_bridge.sh`
- `ensure_luopo_vendor_loaded`
- `run_luopo_compat_menu`

旧菜单草稿已本地保留、不再上传 GitHub：

- `modules/menus/`
- `modules/extended_menus.sh`
- `modules/singbox.sh`

## 子菜单能力概览

| 菜单 | 主要能力 |
| --- | --- |
| 4. 基础工具 | 常用系统包、终端工具、编辑器、实用小工具与批量安装/卸载 |
| 5. BBR管理 | 跨发行版原生 BBR/FQ 开关、Debian/Ubuntu XanMod BBRv3（psABI v1–v3 检测与最后内核卸载保护）及可选 TCPX 综合脚本 |
| 6. Docker | Docker 安装升级、全局状态、容器/镜像/网络/卷编号选择管理、清理预览与危险操作二次确认、IPv6、SSH 远程迁移及校验回滚备份还原 |
| 7. WARP管理 | 接入上游 WARP 管理脚本 |
| 8. 网络测试 | 解锁检测、回程测试、测速脚本、硬件性能与综合测评 |
| 9. 建站管理 | LDNMP、声明式站点配方、反代/重定向、Stream 四层代理（含 `nginx -t` 回滚）、克隆/关联站点、phpMyAdmin、GoAccess、Cloudflare 真实 IP、全站校验备份恢复 |
| 10. 应用市场 | 声明式应用驱动、按分类懒加载、卸载二次确认与失败保护、Compose `-p` 项目隔离与保留配置更新、多架构 FRP（`frps`/`frpc` 穿透规则管理）、数据备份还原 |
| 11. 后台工作 | Tmux 工作区、常驻 SSH 模式、自定义工作区与命令注入 |
| 12. 系统工具 | SSH 防失联与密钥/端口管理、防火墙高级管理、时区/主机名/swap/用户/日志/环境变量、原子 `0600` rsync 与 SSH 远程连接、硬盘防误格保护与 `z` 命令帮助 |

## 更新与回滚

- 选择 `99` 可执行脚本更新。
- Git 安装场景：`fetch + ff-only merge`，失败自动回滚。
- 非 Git 安装场景：通过 GitHub 官方 Raw 安装脚本更新。

## 卸载

- 菜单 `88`：一键卸载。
- 手动卸载：

```bash
rm -rf /opt/luopo-toolkit
rm -f /usr/local/bin/z
```

## 目录与日志

- 安装目录：`/opt/luopo-toolkit`
- 启动命令：`/usr/local/bin/z`
- 缓存目录：`data/cache/`
- 操作日志：`logs/action.log`
- 错误日志：`logs/error.log`

## 开发与维护

本地运行：

```bash
bash toolkit.sh
```

代码检查：

```bash
bash scripts/lint.sh
bash tests/smoke_menu.sh
```

`scripts/lint.sh` 会对全部受 Git 跟踪的 `.sh` 文件执行 Bash 语法检查、ShellCheck（`info` 及以上）和 shfmt 只读格式校验。开发环境需安装 `shellcheck` 与 `shfmt`；Bash 统一使用 2 空格缩进，CI 发现问题会直接失败，不会自动改写文件。

仓库使用 `.editorconfig` 统一编辑器基础格式，使用 `.gitattributes` 固定脚本与文档为 LF 换行。

Windows 预检（自动检测 Git Bash/WSL）：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\preflight.ps1
```

预检会检查暂存和未暂存的差异、Bash 语法、版本元数据，并运行菜单烟测。装齐 `shellcheck` 和 `shfmt` 时，预检直接调用完整 lint。缺少工具时，使用 `bash scripts/lint.sh --syntax-only` 执行同一套语法检查。GitHub Actions 始终执行完整 lint。
在 Linux、Git Bash 或 WSL 中也可以直接运行 `bash scripts/preflight.sh`。

版本与发布：

- `VERSION` + `CHANGELOG.md` 管理版本历史。
- GitHub Actions 执行 `ci` 与 `release` 工作流。
- 版本号使用修改提交时间转换到上海时区后的 `YY.M.D` 格式，例如 `2026-08-21` 的修改发布为 `26.8.21`。
- 同一天只创建一个版本标签，避免重复发布或移动已有标签。
- 发布 GitHub Release 时，版本描述必须包含简洁的“主要变化”说明，便于区分不同版本之间的差异。
- Release 页面：<https://github.com/LuoPoJunZi/toolkit/releases>
- 当前目录结构说明：[docs/DIRECTORY_STRUCTURE.md](docs/DIRECTORY_STRUCTURE.md)
- 结构优化记录：[docs/STRUCTURE_OPTIMIZATION_LOG.md](docs/STRUCTURE_OPTIMIZATION_LOG.md)

## 开源协议

- 本项目基于 [GPL-3.0 License](LICENSE) 开源。
- 可见 `4-12` 模块包含来自 `kejilion/sh` 的 Apache-2.0 授权代码与适配修改，详细说明见 [docs/UPSTREAM_ATTRIBUTION.md](docs/UPSTREAM_ATTRIBUTION.md)。
