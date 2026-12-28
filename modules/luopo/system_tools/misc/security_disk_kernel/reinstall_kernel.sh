#!/usr/bin/env bash
set -euo pipefail

# System reinstall, ELRepo, and kernel optimization menus.

luopo_system_tools_reinstall_menu() {
  local sys_choice default_note tmp_script
  local -a reinstall_args=()
  root_use || return 1
  send_stats "重装系统"

  while true; do
    clear
    ui_frame_line
    echo "一键重装系统"
    ui_frame_line
    echo -e "${gl_hong:-}注意:${gl_bai:-} 重装会清空磁盘并自动重启，请先备份。"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "Debian / Ubuntu" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "Debian 13" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "Debian 12" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "Debian 11" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "Debian 10" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "11." "${gl_bai:-}" "Ubuntu 24.04" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "12." "${gl_bai:-}" "Ubuntu 22.04" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "13." "${gl_bai:-}" "Ubuntu 20.04" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "14." "${gl_bai:-}" "Ubuntu 18.04" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "红帽系与其他 Linux / Windows" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "21." "${gl_bai:-}" "Rocky Linux 9" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "22." "${gl_bai:-}" "Alma Linux 9" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "23." "${gl_bai:-}" "Oracle Linux 9" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "24." "${gl_bai:-}" "Fedora Linux" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "31." "${gl_bai:-}" "Alpine Linux" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "32." "${gl_bai:-}" "Arch Linux" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "41." "${gl_bai:-}" "Windows 11" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "42." "${gl_bai:-}" "Windows 10" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请选择要重装的系统: " sys_choice || return 0

    default_note="重装后请按所选脚本提示记录初始账号、密码和端口。"
    case "$sys_choice" in
      1) reinstall_args=(debian 13) ;;
      2) reinstall_args=(debian 12) ;;
      3) reinstall_args=(debian 11) ;;
      4) reinstall_args=(debian 10) ;;
      11) reinstall_args=(ubuntu 24.04) ;;
      12) reinstall_args=(ubuntu 22.04) ;;
      13) reinstall_args=(ubuntu 20.04) ;;
      14) reinstall_args=(ubuntu 18.04) ;;
      21) reinstall_args=(rocky 9) ;;
      22) reinstall_args=(almalinux 9) ;;
      23) reinstall_args=(oracle 9) ;;
      24) reinstall_args=(fedora) ;;
      31) reinstall_args=(alpine) ;;
      32) reinstall_args=(arch) ;;
      41)
        reinstall_args=(windows 11)
        default_note="Windows 初始账号/密码以脚本输出为准，请务必截图保存。"
        ;;
      42)
        reinstall_args=(windows 10)
        default_note="Windows 初始账号/密码以脚本输出为准，请务必截图保存。"
        ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac

    echo "$default_note"
    if ! ui_confirm_yn "高风险操作: 将重装系统 (${reinstall_args[*]}) 并清空现有数据，确认继续？"; then
      echo "已取消。"
      break_end
      continue
    fi

    tmp_script="$(mktemp)" || return 1
    if ! curl -fsSL -o "$tmp_script" "${gh_proxy:-}raw.githubusercontent.com/bin456789/reinstall/main/reinstall.sh" || [[ ! -s "$tmp_script" ]]; then
      rm -f -- "$tmp_script"
      echo "reinstall.sh 下载失败。" >&2
      break_end
      continue
    fi
    chmod +x "$tmp_script"
    bash "$tmp_script" "${reinstall_args[@]}" || true
    rm -f -- "$tmp_script"
    echo "重装脚本已执行，如脚本未自动重启，请根据输出手动处理。"
    break_end
  done
}

luopo_system_tools_elrepo_menu() {
  local rhel_version sub_choice
  root_use || return 1
  send_stats "红帽内核管理"

  if ! command -v rpm >/dev/null 2>&1 || ! { command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; }; then
    echo "ELRepo 内核管理仅支持 RHEL/CentOS/Alma/Rocky/Oracle 等红帽系发行版。"
    return 1
  fi

  rhel_version="$(rpm -E '%{rhel}' 2>/dev/null || true)"
  if [[ -z "$rhel_version" || "$rhel_version" == "%{rhel}" ]]; then
    echo "无法识别 RHEL 主版本，已取消。"
    return 1
  fi

  while true; do
    clear
    ui_frame_line
    echo "红帽系 ELRepo 内核管理"
    ui_frame_line
    echo "当前内核版本: $(uname -r)"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "安装/更新 ELRepo kernel-ml" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "卸载 ELRepo kernel-ml" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0

    case "$sub_choice" in
      1)
        if ! ui_confirm_yn "确认安装/更新 ELRepo mainline kernel？"; then
          echo "已取消。"
          break_end
          continue
        fi
        if command -v dnf >/dev/null 2>&1; then
          dnf install -y "https://www.elrepo.org/elrepo-release-${rhel_version}.el${rhel_version}.elrepo.noarch.rpm"
          dnf --enablerepo=elrepo-kernel install -y kernel-ml
        else
          yum install -y "https://www.elrepo.org/elrepo-release-${rhel_version}.el${rhel_version}.elrepo.noarch.rpm"
          yum --enablerepo=elrepo-kernel install -y kernel-ml
        fi
        grub2-set-default 0 2>/dev/null || true
        echo "ELRepo kernel-ml 已安装/更新，建议确认启动项后重启。"
        ;;
      2)
        if ! ui_confirm_yn "确认卸载 ELRepo kernel-ml？"; then
          echo "已取消。"
          break_end
          continue
        fi
        if command -v dnf >/dev/null 2>&1; then
          dnf remove -y 'kernel-ml*' elrepo-release
        else
          yum remove -y 'kernel-ml*' elrepo-release
        fi
        echo "ELRepo kernel-ml 已卸载，重启后生效。"
        ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_kernel_write_profile() {
  local mode_name="$1"
  local scene="$2"
  local conf="/etc/sysctl.d/99-luopo-optimize.conf"
  local swappiness dirty_ratio dirty_bg overcommit vfs_pressure rmem_max wmem_max tcp_rmem tcp_wmem somaxconn backlog syn_backlog port_range fin_timeout keepalive_time keepalive_intvl keepalive_probes

  case "$scene" in
    high | stream | game)
      swappiness=10
      dirty_ratio=15
      dirty_bg=5
      overcommit=1
      vfs_pressure=50
      rmem_max=67108864
      wmem_max=67108864
      tcp_rmem="4096 262144 67108864"
      tcp_wmem="4096 262144 67108864"
      somaxconn=8192
      backlog=250000
      syn_backlog=8192
      port_range="1024 65535"
      fin_timeout=10
      keepalive_time=300
      keepalive_intvl=30
      keepalive_probes=5
      ;;
    web)
      swappiness=10
      dirty_ratio=20
      dirty_bg=10
      overcommit=1
      vfs_pressure=50
      rmem_max=33554432
      wmem_max=33554432
      tcp_rmem="4096 131072 33554432"
      tcp_wmem="4096 131072 33554432"
      somaxconn=16384
      backlog=10000
      syn_backlog=16384
      port_range="1024 65535"
      fin_timeout=15
      keepalive_time=600
      keepalive_intvl=60
      keepalive_probes=5
      ;;
    *)
      swappiness=30
      dirty_ratio=20
      dirty_bg=10
      overcommit=0
      vfs_pressure=75
      rmem_max=16777216
      wmem_max=16777216
      tcp_rmem="4096 87380 16777216"
      tcp_wmem="4096 65536 16777216"
      somaxconn=4096
      backlog=5000
      syn_backlog=4096
      port_range="1024 49151"
      fin_timeout=30
      keepalive_time=600
      keepalive_intvl=60
      keepalive_probes=5
      ;;
  esac

  cat >"$conf" <<EOF
# 模式: $mode_name | generated by LuoPo VPS Toolkit
vm.swappiness = $swappiness
vm.dirty_ratio = $dirty_ratio
vm.dirty_background_ratio = $dirty_bg
vm.overcommit_memory = $overcommit
vm.vfs_cache_pressure = $vfs_pressure
net.core.rmem_max = $rmem_max
net.core.wmem_max = $wmem_max
net.ipv4.tcp_rmem = $tcp_rmem
net.ipv4.tcp_wmem = $tcp_wmem
net.core.somaxconn = $somaxconn
net.core.netdev_max_backlog = $backlog
net.ipv4.tcp_max_syn_backlog = $syn_backlog
net.ipv4.ip_local_port_range = $port_range
net.ipv4.tcp_fin_timeout = $fin_timeout
net.ipv4.tcp_keepalive_time = $keepalive_time
net.ipv4.tcp_keepalive_intvl = $keepalive_intvl
net.ipv4.tcp_keepalive_probes = $keepalive_probes
EOF
  sysctl -p "$conf"
  echo "$mode_name 已应用。"
}

luopo_system_tools_kernel_restore_defaults() {
  rm -f /etc/sysctl.d/99-luopo-optimize.conf /etc/sysctl.d/99-kejilion-optimize.conf /etc/sysctl.d/99-network-optimize.conf
  sysctl --system >/dev/null 2>&1 || true
  echo "已移除工具写入的内核优化配置。"
}

luopo_system_tools_kernel_optimize_menu() {
  local current_mode sub_choice tmp_script
  root_use || return 1
  while true; do
    current_mode="$(grep '^# 模式:' /etc/sysctl.d/99-luopo-optimize.conf 2>/dev/null | sed 's/# 模式: //' | awk -F'|' '{print $1}' | xargs || true)"
    clear
    send_stats "Linux内核调优管理"
    ui_frame_line
    echo "Linux 系统内核参数优化"
    ui_frame_line
    if [[ -n "$current_mode" ]]; then
      echo -e "当前模式: ${gl_lv:-}${current_mode}${gl_bai:-}"
    else
      echo -e "当前模式: ${gl_hui:-}未优化${gl_bai:-}"
    fi
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "高性能优化模式" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "均衡优化模式" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "网站优化模式" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "直播优化模式" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "游戏服优化模式" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "还原默认设置" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "7." "${gl_bai:-}" "自动调优 (外部脚本)" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) luopo_system_tools_kernel_write_profile "高性能优化模式" "high" ;;
      2) luopo_system_tools_kernel_write_profile "均衡优化模式" "balanced" ;;
      3) luopo_system_tools_kernel_write_profile "网站优化模式" "web" ;;
      4) luopo_system_tools_kernel_write_profile "直播优化模式" "stream" ;;
      5) luopo_system_tools_kernel_write_profile "游戏服优化模式" "game" ;;
      6) luopo_system_tools_kernel_restore_defaults ;;
      7)
        tmp_script="$(mktemp)" || return 1
        if curl -fsSL "${gh_proxy:-}raw.githubusercontent.com/kejilion/sh/refs/heads/main/network-optimize.sh" -o "$tmp_script" && [[ -s "$tmp_script" ]]; then
          bash "$tmp_script" || true
        else
          echo "外部调优脚本下载失败。" >&2
        fi
        rm -f -- "$tmp_script"
        ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}
