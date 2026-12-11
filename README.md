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

- 主入口：`toolkit.sh`
- 主菜单：`core/menu.sh`
- 主菜单注册：`core/menu_registry.sh`
- 主菜单分发：`core/menu_dispatcher.sh`
- 功能加载：主菜单仅加载轻量入口，业务模块在首次选择时按需加载
- 菜单绘制：主菜单、基础工具、WARP、网络测试、建站管理、后台工作和系统工具直接解析注册项，减少子进程开销，输入结束时正常返回
- 活动功能模块：`modules/luopo/`
- 应用市场：首屏一次读取本地应用状态，具体应用实现仅在选择应用后加载
- 应用缓存：使用全局关联数组，经过按需加载后仍保留标签、安装状态及旧编号兼容
- 应用安装：共用流程校验端口并支持取消，依赖、下载、安装或状态保存失败时明确提示；端口配置通过临时文件替换
- 应用备份：完整压缩后才显示为可用备份，还原前先检查压缩包，失败时不误报完成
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
| 5. BBR管理 | BBR / BBRv3 相关管理与上游网络加速脚本接入 |
| 6. Docker | Docker 安装升级、全局状态、容器/镜像/网络/卷编号选择管理、危险操作二次确认、IPv6、备份迁移还原 |
| 7. WARP管理 | 接入上游 WARP 管理脚本 |
| 8. 网络测试 | 解锁检测、回程测试、测速脚本、硬件性能与综合测评 |
| 9. 建站管理 | LDNMP、WordPress、站点反代、重定向、全站备份恢复、防护优化 |
| 10. 应用市场 | 本地维护应用清单，提供 Docker 应用安装、保留配置更新、卸载与数据备份还原 |
| 11. 后台工作 | Tmux 工作区、常驻 SSH 模式、自定义工作区与命令注入 |
| 12. 系统工具 | SSH、时区、主机名、端口、swap、用户、防火墙、日志、环境变量等 |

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
