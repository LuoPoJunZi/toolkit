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
