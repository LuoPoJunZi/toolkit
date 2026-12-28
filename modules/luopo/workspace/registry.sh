#!/usr/bin/env bash
set -euo pipefail

LUOPO_WORKSPACE_ITEMS=(
  "##|固定工作区"
  "1|1号工作区|luopo_workspace_open_work1"
  "2|2号工作区|luopo_workspace_open_work2"
  "3|3号工作区|luopo_workspace_open_work3"
  "4|4号工作区|luopo_workspace_open_work4"
  "5|5号工作区|luopo_workspace_open_work5"
  "6|6号工作区|luopo_workspace_open_work6"
  "7|7号工作区|luopo_workspace_open_work7"
  "8|8号工作区|luopo_workspace_open_work8"
  "9|9号工作区|luopo_workspace_open_work9"
  "10|10号工作区|luopo_workspace_open_work10"
  "---"
  "##|工作区管理"
  "21|SSH常驻模式|luopo_workspace_manage_ssh_mode"
  "22|创建/进入工作区|luopo_workspace_enter_custom"
  "23|注入命令到后台工作区|luopo_workspace_inject_command"
  "24|删除指定工作区|luopo_workspace_remove_custom"
)
