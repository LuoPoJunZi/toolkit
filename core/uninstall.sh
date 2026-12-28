#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

luopo_uninstall_cleanup_legacy_k() {
  local install_dir="$1"
  local launcher="$2"
  local k_path link_target resolved_target file_size
  local -a k_paths=()

  if [[ -n "${LUOPO_LEGACY_K_PATHS:-}" ]]; then
    read -r -a k_paths <<<"$LUOPO_LEGACY_K_PATHS"
  else
    k_paths=("/usr/local/bin/k" "/usr/bin/k")
  fi

  for k_path in "${k_paths[@]}"; do
    if [[ -L "$k_path" ]]; then
      link_target="$(readlink "$k_path" 2>/dev/null || true)"
      resolved_target="$(readlink -f "$k_path" 2>/dev/null || true)"
      if [[ "$link_target" == *"luopo-toolkit"* \
        || "$link_target" == "$launcher" \
        || "$link_target" == "$install_dir/toolkit.sh" \
        || "$resolved_target" == *"luopo-toolkit"* \
        || "$resolved_target" == "$launcher" \
        || "$resolved_target" == "$install_dir/toolkit.sh" ]]; then
        rm -f -- "$k_path"
      fi
    elif [[ -f "$k_path" ]]; then
      file_size="$(wc -c <"$k_path" 2>/dev/null | tr -d '[:space:]')"
      if [[ "$file_size" =~ ^[0-9]+$ ]] && ((file_size < 4096)); then
        if grep -qE 'luopo-toolkit|LuoPoJunZi/toolkit' "$k_path" 2>/dev/null; then
          rm -f -- "$k_path"
        fi
      fi
    fi
  done
}

luopo_uninstall_cleanup_custom_shortcuts() {
  local install_dir="$1"
  local launcher="$2"
  local scan_dir shortcut link_target resolved_target
  local -a scan_dirs=()

  scan_dirs+=("$(dirname "$launcher")")
  if [[ "$launcher" == "/usr/local/bin/z" ]]; then
    scan_dirs+=("/usr/bin")
  fi

  for scan_dir in "${scan_dirs[@]}"; do
    [[ -d "$scan_dir" ]] || continue
    while IFS= read -r -d '' shortcut; do
      if [[ "$shortcut" == "$launcher" ]]; then
        continue
      fi
      link_target="$(readlink "$shortcut" 2>/dev/null || true)"
      resolved_target="$(readlink -f "$shortcut" 2>/dev/null || true)"
      if [[ "$link_target" == "$launcher" \
        || "$link_target" == "$install_dir/toolkit.sh" \
        || "$resolved_target" == "$launcher" \
        || "$resolved_target" == "$install_dir/toolkit.sh" ]]; then
        rm -f -- "$shortcut"
      fi
    done < <(find "$scan_dir" -maxdepth 1 -type l -print0 2>/dev/null)
  done
}

uninstall_toolkit() {
  local install_dir launcher ans="" removed_launcher=0 removed_dir=0

  install_dir="${LUOPO_INSTALL_DIR:-${INSTALL_DIR:-/opt/luopo-toolkit}}"
  launcher="${LUOPO_BIN_PATH:-/usr/local/bin/z}"

  echo "即将完全卸载 LuoPo VPS Toolkit。"
  echo "将删除目录: $install_dir"
  echo "将删除命令: $launcher"
  if ! read -r -p "确认继续？此操作不可恢复 (Y/N): " ans; then
    echo "已取消卸载"
    return 0
  fi
  if [[ "$ans" != "y" && "$ans" != "Y" ]]; then
    echo "已取消卸载"
    if declare -F press_enter >/dev/null; then
      press_enter
    fi
    return 0
  fi

  luopo_uninstall_cleanup_custom_shortcuts "$install_dir" "$launcher"
  luopo_uninstall_cleanup_legacy_k "$install_dir" "$launcher"

  if [[ -e "$launcher" || -L "$launcher" ]]; then
    rm -f -- "$launcher"
    removed_launcher=1
  fi

  if [[ -d "$install_dir" ]]; then
    rm -rf -- "$install_dir"
    removed_dir=1
  fi

  if [[ -d "$ROOT_DIR" && "$ROOT_DIR" != "$install_dir" ]]; then
    echo "当前运行目录不是标准安装目录，未删除: $ROOT_DIR"
  fi

  echo "卸载完成"
  if ((removed_launcher)); then
    echo "已删除: $launcher"
  else
    echo "未找到命令: $launcher"
  fi
  if ((removed_dir)); then
    echo "已删除: $install_dir"
  else
    echo "未找到目录: $install_dir"
  fi

  if [[ "${LUOPO_UNINSTALL_NO_EXIT:-0}" == "1" ]]; then
    return 0
  fi
  echo "脚本即将退出"
  exit 0
}
