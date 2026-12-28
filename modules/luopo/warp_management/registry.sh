#!/usr/bin/env bash
set -euo pipefail

LUOPO_WARP_ITEMS=(
  "##|状态信息"
  "1|查看 WARP 状态|luopo_warp_status|pause"
  "2|查看当前 IP 与出口信息|luopo_warp_ip_info|pause"
  "3|检测 IPv4 / IPv6 连通性|luopo_warp_connectivity_test|pause"
  "---"
  "##|安装与管理"
  "11|打开 WARP 官方管理脚本|luopo_warp_launch_menu|none"
  "12|安装 / 更新 WARP|luopo_warp_install_or_update|none"
  "13|卸载 WARP|luopo_warp_uninstall|none"
  "---"
  "##|常用操作"
  "21|启动 WARP|luopo_warp_start|pause"
  "22|停止 WARP|luopo_warp_stop|pause"
  "23|重启 WARP|luopo_warp_restart|pause"
  "24|切换 WARP 模式|luopo_warp_mode_menu|none"
)
