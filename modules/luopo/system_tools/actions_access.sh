#!/usr/bin/env bash
set -euo pipefail

luopo_system_tools_set_shortcut() {
  local kuaijiejian shortcut shortcut_path target_launcher
  local shortcut_conflict

  target_launcher="${LUOPO_BIN_PATH:-/usr/local/bin/z}"

  while true; do
    clear
    read -r -p "请输入你的快捷按键（输入0退出）: " kuaijiejian || return 0
    if [[ "$kuaijiejian" == "0" ]]; then
      return 0
    fi
    if [[ ! "$kuaijiejian" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
      echo "快捷命令只能包含字母、数字、点、下划线和连字符，且必须以字母或数字开头。"
      break_end
      continue
    fi

    shortcut_conflict=0
    for shortcut_path in "/usr/local/bin/$kuaijiejian" "/usr/bin/$kuaijiejian"; do
      if [[ (-e "$shortcut_path" || -L "$shortcut_path") && "$(readlink -f "$shortcut_path")" != "$target_launcher" ]]; then
        echo "命令已存在，拒绝覆盖: $shortcut_path"
        shortcut_conflict=1
      fi
    done
    if ((shortcut_conflict)); then
      break_end
      continue
    fi

    while IFS= read -r -d '' shortcut; do
      if [[ "$(readlink -f "$shortcut")" == "$target_launcher" ]]; then
        rm -f -- "$shortcut"
      fi
    done < <(find /usr/local/bin/ -maxdepth 1 -type l -print0 2>/dev/null)
    if [[ "$kuaijiejian" != "z" ]]; then
      ln -sf "$target_launcher" "/usr/local/bin/$kuaijiejian"
    fi
    ln -sf "$target_launcher" "/usr/bin/$kuaijiejian" >/dev/null 2>&1 || true
    echo "快捷启动命令已设置"
    send_stats "快捷启动命令已设置"
    break_end
  done
}

luopo_system_tools_change_login_password() {
  clear
  send_stats "设置你的登录密码"
  echo "设置你的登录密码"
  passwd || true
  press_enter
}

luopo_system_tools_python_version_menu() {
  local current_version py_new_v tmp_script
  root_use || return 1
  send_stats "py版本管理"
  clear
  ui_frame_line
  echo "Python 版本管理"
  ui_frame_line
  echo "该功能通过 pyenv 安装指定 Python 版本。"
  current_version="$(python3 -V 2>&1 | awk '{print $2}' || true)"
  echo -e "当前 python 版本号: ${gl_huang:-}${current_version:-未检测到}${gl_bai:-}"
  echo "推荐版本: 3.12 / 3.11 / 3.10 / 3.9"
  ui_sep_line "${gl_kjlan:-}"
  read -r -p "输入你要安装的 python 版本号（输入0退出）: " py_new_v || return 0

  if [[ "$py_new_v" == "0" || -z "$py_new_v" ]]; then
    return 0
  fi

  # Match the literal $HOME expression written to the shell profile.
  # shellcheck disable=SC2016
  if ! grep -q 'export PYENV_ROOT="\$HOME/.pyenv"' "$HOME/.bashrc" 2>/dev/null; then
    if command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
      luopo_pkg_install git openssl-devel bzip2-devel libffi-devel ncurses-devel zlib-devel readline-devel sqlite-devel xz-devel findutils gcc make || {
        press_enter
        return 1
      }
    elif command -v apt-get >/dev/null 2>&1; then
      luopo_pkg_install git build-essential libssl-dev zlib1g-dev libbz2-dev libreadline-dev libsqlite3-dev wget curl llvm libncurses5-dev libncursesw5-dev xz-utils tk-dev libffi-dev liblzma-dev libgdbm-dev libnss3-dev libedit-dev || {
        press_enter
        return 1
      }
    elif command -v apk >/dev/null 2>&1; then
      luopo_pkg_install git bash gcc musl-dev libffi-dev openssl-dev bzip2-dev zlib-dev readline-dev sqlite-dev libc6-compat linux-headers make xz-dev build-base ncurses-dev || {
        press_enter
        return 1
      }
    else
      echo "未知的包管理器，无法自动准备 pyenv 编译依赖。"
      press_enter
      return 0
    fi

    tmp_script="$(mktemp)" || return 1
    if ! curl -fsSL "https://pyenv.run" -o "$tmp_script" || [[ ! -s "$tmp_script" ]]; then
      rm -f -- "$tmp_script"
      echo "pyenv 安装脚本下载失败。"
      press_enter
      return 1
    fi
    if ! bash "$tmp_script"; then
      rm -f -- "$tmp_script"
      echo "pyenv 安装失败。"
      press_enter
      return 1
    fi
    rm -f -- "$tmp_script"
    cat >>"$HOME/.bashrc" <<'EOF'

export PYENV_ROOT="$HOME/.pyenv"
if [[ -d "$PYENV_ROOT/bin" ]]; then
  export PATH="$PYENV_ROOT/bin:$PATH"
fi
eval "$(pyenv init --path)"
eval "$(pyenv init -)"
eval "$(pyenv virtualenv-init -)"
EOF
  fi

  export PYENV_ROOT="$HOME/.pyenv"
  export PATH="$PYENV_ROOT/bin:$PATH"
  if command -v pyenv >/dev/null 2>&1; then
    eval "$(pyenv init --path)"
    eval "$(pyenv init -)"
    eval "$(pyenv virtualenv-init -)"
    pyenv install "$py_new_v" && pyenv global "$py_new_v"
    rm -rf /tmp/python-build.* "$(pyenv root)/cache/"*
    echo -e "当前 python 版本号: ${gl_huang:-}$(python -V 2>&1 | awk '{print $2}' || true)${gl_bai:-}"
    send_stats "脚本PY版本切换"
  else
    echo "pyenv 安装后仍不可用，请重新连接 SSH 后再试。"
  fi
  press_enter
}

luopo_system_tools_modify_ssh_port_menu() {
  local current_port new_port
  root_use || return 1
  send_stats "修改SSH端口"
  while true; do
    clear
    current_port="$(luopo_detect_ssh_port)"
    ui_frame_line
    echo "修改 SSH 连接端口"
    ui_frame_line
    echo -e "当前的 SSH 端口号是: ${gl_huang:-}${current_port:-22}${gl_bai:-}"
    echo "端口号范围 1 到 65535 之间的数字（输入0退出）"
    ui_frame_line
    read -r -p "请输入新的 SSH 端口号: " new_port || return 0
    if [[ "$new_port" == "0" ]]; then
      return 0
    fi
    if [[ "$new_port" =~ ^[0-9]+$ ]] && ((10#$new_port >= 1 && 10#$new_port <= 65535)); then
      if ui_confirm_yn "确认将 SSH 端口修改为 ${new_port}？"; then
        send_stats "SSH端口已修改"
        new_ssh_port "$((10#$new_port))"
      else
        echo "已取消"
      fi
    else
      echo "端口号无效，请输入 1 到 65535 之间的数字。"
      send_stats "输入无效SSH端口"
    fi
    break_end
  done
}

luopo_system_tools_open_all_ports() {
  root_use || return 1
  send_stats "开放端口"
  iptables_open
  remove iptables-persistent ufw firewalld iptables-services >/dev/null 2>&1 || true
  echo "端口已全部开放"
  press_enter
}

luopo_system_tools_disable_root_create_user() {
  local new_username
  root_use || return 1
  send_stats "新用户禁用root"
  read -r -p "请输入新用户名（输入0退出）: " new_username || return 0
  if [[ "$new_username" == "0" || -z "$new_username" ]]; then
    return 0
  fi
  if [[ ! "$new_username" =~ ^[a-z_][a-z0-9_-]{0,31}$ || "$new_username" == "root" ]]; then
    echo "用户名不合法（不能为 root，仅支持小写字母/数字/_/-）。"
    press_enter
    return 1
  fi

  create_user_with_sshkey "$new_username" true || {
    press_enter
    return 1
  }
  if ssh-keygen -l -f "/home/${new_username}/.ssh/authorized_keys" >/dev/null 2>&1; then
    passwd -l root >/dev/null 2>&1 || true
    if luopo_sshd_set_option "PermitRootLogin" "no" && restart_ssh; then
      echo "已创建用户 $new_username，并禁用 root SSH 登录。"
    else
      echo "SSH 配置校验失败，已保留原有 root 登录设置。"
    fi
  else
    echo "未检测到新用户 SSH 密钥，已保留 root 登录。"
  fi
  press_enter
}

luopo_system_tools_swap_menu() {
  local sub_choice custom_swap
  root_use || return 1
  send_stats "设置虚拟内存"
  while true; do
    clear
    ui_frame_line
    echo "设置虚拟内存"
    ui_frame_line
    echo -e "当前虚拟内存: ${gl_huang:-}$(luopo_system_tools_current_swap_info)${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "分配 1024M" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "分配 2048M" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "分配 4096M" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "自定义大小" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0

    case "$sub_choice" in
      1) add_swap 1024 ;;
      2) add_swap 2048 ;;
      3) add_swap 4096 ;;
      4)
        read -r -p "请输入虚拟内存大小（单位 M）: " custom_swap || return 0
        if [[ "$custom_swap" =~ ^[0-9]+$ ]] && ((10#$custom_swap > 0)); then
          add_swap "$((10#$custom_swap))"
        else
          echo "请输入有效的数字"
          press_enter
          continue
        fi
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

luopo_system_tools_recover_ipv6() {
  local conf="/etc/sysctl.d/99-luopo-ipv6.conf"
  cat >"$conf" <<'EOF'
net.ipv6.conf.all.disable_ipv6 = 0
net.ipv6.conf.default.disable_ipv6 = 0
EOF
  sysctl -p "$conf" >/dev/null 2>&1 || true
  echo "已重新启用 IPv6 sysctl 参数，当前 IPv6 地址如下:"
  ip -6 addr show scope global 2>/dev/null || true
}

luopo_system_tools_network_priority_menu() {
  local sub_choice
  root_use || return 1
  while true; do
    clear
    send_stats "网络优先级切换"
    ui_frame_line
    echo "切换优先 IPv4 / IPv6"
    ui_frame_line
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "IPv4 优先" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "IPv6 优先" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "IPv6 原生恢复与状态检查" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) prefer_ipv4 ;;
      2)
        rm -f /etc/gai.conf
        echo "已切换为 IPv6 优先"
        send_stats "已切换为 IPv6 优先"
        ;;
      3) luopo_system_tools_recover_ipv6 ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_show_ports() {
  clear
  send_stats "查看端口占用状态"
  ss -tulnape
  press_enter
}

luopo_system_tools_grant_sudo() {
  local username="$1" tmp_file target
  if ! id "$username" >/dev/null 2>&1; then
    echo "用户不存在"
    return 1
  fi
  target="/etc/sudoers.d/${username}"
  tmp_file="$(mktemp)" || return 1
  printf '%s ALL=(ALL:ALL) ALL\n' "$username" >"$tmp_file"
  chmod 440 "$tmp_file"
  if command -v visudo >/dev/null 2>&1 && ! visudo -cf "$tmp_file" >/dev/null 2>&1; then
    rm -f -- "$tmp_file"
    echo "sudoers 语法校验失败，未写入权限。" >&2
    return 1
  fi
  mv -f -- "$tmp_file" "$target"
  chmod 440 "$target"
  echo "已赋予 $username sudo 权限"
}

luopo_system_tools_user_management_menu() {
  local sub_choice new_username username
  root_use || return 1
  while true; do
    clear
    send_stats "用户管理"
    ui_frame_line
    echo "系统用户管理"
    ui_frame_line
    luopo_system_tools_print_user_table
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "账户操作" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "创建普通用户" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "创建高级用户" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "赋予 sudo 权限" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "移除 sudo 权限" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "删除用户" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1 | 2)
        read -r -p "请输入新用户名: " new_username || return 0
        if [[ ! "$new_username" =~ ^[a-z_][a-z0-9_-]{0,31}$ || "$new_username" == "root" ]]; then
          echo "用户名不合法（仅支持小写字母/数字/_/-，且不能为 root）。"
        elif [[ "$sub_choice" == "1" ]]; then
          create_user_with_sshkey "$new_username" false
        else
          create_user_with_sshkey "$new_username" true
        fi
        ;;
      3)
        read -r -p "请输入用户名: " username || return 0
        if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
          echo "用户名不合法。"
        else
          luopo_system_tools_grant_sudo "$username" || true
        fi
        ;;
      4)
        read -r -p "请输入用户名: " username || return 0
        if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
          echo "用户名不合法。"
        else
          rm -f -- "/etc/sudoers.d/${username}"
          echo "已移除 /etc/sudoers.d/${username} 授权文件（不会直接改写 /etc/sudoers）。"
        fi
        ;;
      5)
        read -r -p "请输入要删除的用户名: " username || return 0
        if [[ -z "$username" || "$username" == "root" || ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
          echo "用户名不合法或禁止删除 root。"
        elif ! id "$username" >/dev/null 2>&1; then
          echo "用户不存在"
        elif ui_confirm_yn "确认删除用户 ${username} 及其主目录？"; then
          rm -f -- "/etc/sudoers.d/${username}"
          userdel -r "$username" && echo "用户 $username 已删除"
        else
          echo "已取消"
        fi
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

luopo_system_tools_valid_ip_cidr() {
  [[ "${1:-}" =~ ^[0-9A-Fa-f:.]+(/[0-9]{1,3})?$ ]]
}

luopo_system_tools_iptables_menu() {
  local sub_choice o_port c_port current_port o_ip c_ip d_ip
  local -a open_ports=() closed_ports=()
  root_use || return 1
  install iptables || return 1
  save_iptables_rules || true
  while true; do
    clear
    ui_frame_line
    echo "高级防火墙管理"
    ui_frame_line
    iptables -L INPUT 2>/dev/null || true
    ui_sep_line "${gl_kjlan:-}"
    ui_category_header "端口与规则" "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "开放指定端口" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "关闭指定端口" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "开放所有端口" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "关闭所有端口 (保留当前 SSH)" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "IP 白名单" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "IP 黑名单" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "7." "${gl_bai:-}" "清除指定 IP 规则" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "11." "${gl_bai:-}" "允许 PING" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "12." "${gl_bai:-}" "禁止 PING" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1)
        read -r -p "请输入开放的端口号（可空格分隔多个）: " o_port || return 0
        if [[ -n "$o_port" ]]; then
          read -r -a open_ports <<<"$o_port"
          open_port "${open_ports[@]}"
        fi
        ;;
      2)
        read -r -p "请输入关闭的端口号（可空格分隔多个）: " c_port || return 0
        if [[ -n "$c_port" ]]; then
          read -r -a closed_ports <<<"$c_port"
          close_port "${closed_ports[@]}"
        fi
        ;;
      3)
        luopo_system_tools_open_all_ports
        continue
        ;;
      4)
        current_port="$(luopo_detect_ssh_port)"
        if ! ui_confirm_yn "将关闭除 SSH (${current_port}) 外的所有入站端口，确认继续？"; then
          echo "已取消"
        else
          iptables -F
          iptables -X
          iptables -P INPUT DROP
          iptables -P FORWARD DROP
          iptables -P OUTPUT ACCEPT
          iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
          iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
          iptables -A INPUT -i lo -j ACCEPT
          iptables -A FORWARD -i lo -j ACCEPT
          iptables -A INPUT -p tcp --dport "$current_port" -j ACCEPT
          save_iptables_rules || true
          echo "已关闭所有端口，仅保留 SSH 端口 ${current_port} 访问"
        fi
        ;;
      5)
        read -r -p "请输入放行的IP或CIDR: " o_ip || return 0
        if ! luopo_system_tools_valid_ip_cidr "$o_ip"; then
          echo "IP/CIDR 格式不合法。"
        else
          iptables -D INPUT -s "$o_ip" -j DROP >/dev/null 2>&1 || true
          iptables -C INPUT -s "$o_ip" -j ACCEPT >/dev/null 2>&1 || iptables -I INPUT 1 -s "$o_ip" -j ACCEPT
          save_iptables_rules || true
          echo "已放行 $o_ip"
        fi
        ;;
      6)
        read -r -p "请输入封禁的IP或CIDR: " c_ip || return 0
        if ! luopo_system_tools_valid_ip_cidr "$c_ip"; then
          echo "IP/CIDR 格式不合法。"
        else
          iptables -D INPUT -s "$c_ip" -j ACCEPT >/dev/null 2>&1 || true
          iptables -C INPUT -s "$c_ip" -j DROP >/dev/null 2>&1 || iptables -I INPUT 1 -s "$c_ip" -j DROP
          save_iptables_rules || true
          echo "已封禁 $c_ip"
        fi
        ;;
      7)
        read -r -p "请输入要清除的IP或CIDR: " d_ip || return 0
        if ! luopo_system_tools_valid_ip_cidr "$d_ip"; then
          echo "IP/CIDR 格式不合法。"
        else
          iptables -D INPUT -s "$d_ip" -j ACCEPT >/dev/null 2>&1 || true
          iptables -D INPUT -s "$d_ip" -j DROP >/dev/null 2>&1 || true
          save_iptables_rules || true
          echo "已清除 $d_ip 相关规则"
        fi
        ;;
      11)
        iptables -C INPUT -p icmp --icmp-type echo-request -j ACCEPT >/dev/null 2>&1 || iptables -I INPUT 1 -p icmp --icmp-type echo-request -j ACCEPT
        save_iptables_rules || true
        echo "已允许PING"
        ;;
      12)
        iptables -D INPUT -p icmp --icmp-type echo-request -j ACCEPT >/dev/null 2>&1 || true
        iptables -C INPUT -p icmp --icmp-type echo-request -j DROP >/dev/null 2>&1 || iptables -I INPUT 1 -p icmp --icmp-type echo-request -j DROP
        save_iptables_rules || true
        echo "已禁止PING"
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

luopo_system_tools_sshkey_menu() {
  local real_status sub_choice keys_url
  root_use || return 1
  send_stats "用户密钥登录"
  while true; do
    clear
    real_status="$(grep -i '^PubkeyAuthentication' "${LUOPO_SSHD_CONFIG_FILE:-/etc/ssh/sshd_config}" 2>/dev/null | tr '[:upper:]' '[:lower:]' || true)"
    ui_frame_line
    if [[ "$real_status" =~ yes ]]; then
      echo -e "用户密钥登录模式 ${gl_lv:-}已启用${gl_bai:-}"
    else
      echo -e "用户密钥登录模式 ${gl_hui:-}未启用${gl_bai:-}"
    fi
    ui_frame_line
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "生成新密钥对" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "手动输入已有公钥" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "从 GitHub 导入已有公钥" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "从 URL 导入已有公钥" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "编辑公钥文件" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "查看本机密钥" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    case "$sub_choice" in
      1) add_sshkey ;;
      2) import_sshkey ;;
      3) fetch_github_ssh_keys ;;
      4)
        read -r -p "请输入您的远端公钥URL: " keys_url || return 0
        fetch_remote_ssh_keys "$keys_url"
        ;;
      5)
        install nano
        nano "$HOME/.ssh/authorized_keys"
        ;;
      6)
        ui_sep_line "${gl_kjlan:-}"
        echo "公钥信息:"
        cat "$HOME/.ssh/authorized_keys" 2>/dev/null || echo "未找到 authorized_keys"
        ui_sep_line "${gl_kjlan:-}"
        echo "私钥信息:"
        cat "$HOME/.ssh/sshkey" 2>/dev/null || echo "未找到 sshkey"
        ui_sep_line "${gl_kjlan:-}"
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
