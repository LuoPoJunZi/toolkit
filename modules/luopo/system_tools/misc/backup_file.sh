#!/usr/bin/env bash
set -euo pipefail

# Backup, safe-trash, and file-manager menus.

luopo_system_tools_backup_dir() {
  printf '%s\n' "${LUOPO_SYS_BACKUP_DIR:-/backups}"
}

luopo_system_tools_backup_list() {
  local backup_dir="$1" file idx=0
  echo "可用备份:"
  for file in "$backup_dir"/*.tar.gz; do
    [[ -f "$file" ]] || continue
    ((idx += 1))
    printf '%-4s %s\n' "${idx}." "$(basename "$file")"
  done
  if ((idx == 0)); then
    echo "暂无备份"
  fi
}

luopo_system_tools_backup_select_file() {
  local backup_dir="$1"
  local prompt="$2"
  local choice i
  local -a files=()

  for choice in "$backup_dir"/*.tar.gz; do
    [[ -f "$choice" ]] || continue
    files+=("$choice")
  done
  if ((${#files[@]} == 0)); then
    echo "暂无可用备份文件。" >&2
    return 1
  fi

  for i in "${!files[@]}"; do
    printf '%-4s %s\n' "$((i + 1))." "$(basename "${files[i]}")" >&2
  done
  read -r -p "${prompt}（输入0取消）: " choice || return 1
  [[ "$choice" == "0" ]] && return 1
  if [[ ! "$choice" =~ ^[0-9]+$ ]] || ((10#$choice < 1 || 10#$choice > ${#files[@]})); then
    echo "无效的编号!" >&2
    return 1
  fi
  printf '%s\n' "${files[$((10#$choice - 1))]}"
}

luopo_system_tools_backup_create() {
  local backup_dir="$1"
  local input path timestamp prefix="" backup_name tmp_file
  local -a backup_paths=() valid_paths=()

  echo "创建备份示例: /var/www 或 /etc /home /var/log (回车默认 /etc /usr /home)"
  read -r -p "请输入要备份的目录（多个用空格分隔）: " input || return 0
  if [[ -z "$input" ]]; then
    backup_paths=(/etc /usr /home)
  else
    read -r -a backup_paths <<<"$input"
  fi

  for path in "${backup_paths[@]}"; do
    if [[ ! -e "$path" ]]; then
      echo "跳过不存在的路径: $path"
      continue
    fi
    valid_paths+=("$path")
    prefix+="$(basename "$path")_"
  done

  prefix="${prefix%_}"
  if [[ -z "$prefix" ]]; then
    echo "没有可备份的有效路径。"
    return 1
  fi

  timestamp="$(date +"%Y%m%d%H%M%S")"
  backup_name="${prefix}_${timestamp}.tar.gz"
  luopo_install_package tar || return 1
  tmp_file="$(mktemp "${backup_dir}/.luopo-sys-backup.XXXXXX")" || return 1
  echo "正在创建备份 ${backup_name}..."
  if ! tar -czf "$tmp_file" "${valid_paths[@]}" || ! mv -f -- "$tmp_file" "${backup_dir}/${backup_name}"; then
    rm -f -- "$tmp_file"
    echo "备份失败，未保留不完整的备份文件。" >&2
    return 1
  fi
  echo "备份创建成功: ${backup_dir}/${backup_name}"
}

luopo_system_tools_backup_restore() {
  local backup_dir="$1" selected
  selected="$(luopo_system_tools_backup_select_file "$backup_dir" "请输入要恢复的备份编号")" || return 0

  if ! tar -tzf "$selected" >/dev/null 2>&1; then
    echo "备份文件损坏或不可读取，未执行恢复。" >&2
    return 1
  fi
  if ! ui_confirm_yn "确认恢复 $(basename "$selected") 到系统根目录 / ? 此操作会覆盖同名文件"; then
    echo "已取消恢复。"
    return 0
  fi
  tar -xzf "$selected" -C / || return 1
  echo "备份恢复成功。"
}

luopo_system_tools_backup_delete() {
  local backup_dir="$1" selected
  selected="$(luopo_system_tools_backup_select_file "$backup_dir" "请输入要删除的备份编号")" || return 0

  if ui_confirm_yn "确认删除 $(basename "$selected") ?"; then
    rm -f -- "$selected"
    echo "备份删除成功。"
  else
    echo "已取消删除。"
  fi
}

luopo_system_tools_backup_menu() {
  local backup_dir choice
  root_use || return 1
  send_stats "系统备份功能"
  backup_dir="$(luopo_system_tools_backup_dir)"
  mkdir -p "$backup_dir"

  while true; do
    clear
    ui_frame_line
    echo "系统备份与恢复"
    ui_frame_line
    echo "备份目录: $backup_dir"
    ui_sep_line "${gl_kjlan:-}"
    luopo_system_tools_backup_list "$backup_dir"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "创建备份" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "恢复备份" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "删除备份" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " choice || return 0

    case "$choice" in
      1) luopo_system_tools_backup_create "$backup_dir" ;;
      2) luopo_system_tools_backup_restore "$backup_dir" ;;
      3) luopo_system_tools_backup_delete "$backup_dir" ;;
      0) return 0 ;;
      *)
        luopo_system_tools_invalid_choice
        continue
        ;;
    esac
    break_end
  done
}

luopo_system_tools_trash_menu() {
  local bashrc_profile="$HOME/.bashrc"
  local trash_dir="$HOME/.local/share/Trash/files"
  local trash_status choice file_to_restore safe_name
  root_use || return 1
  send_stats "系统回收站"

  while true; do
    if grep -q "alias rm='trash-put'" "$bashrc_profile" 2>/dev/null; then
      trash_status="${gl_lv:-}已启用${gl_bai:-}"
    else
      trash_status="${gl_hui:-}未启用${gl_bai:-}"
    fi

    clear
    ui_frame_line
    echo -e "系统回收站 ${trash_status}"
    ui_frame_line
    echo "启用后 rm 删除的文件会先进入回收站。"
    ui_sep_line "${gl_kjlan:-}"
    if [[ -d "$trash_dir" ]]; then
      ls -l "$trash_dir" 2>/dev/null || echo "回收站为空"
    else
      echo "回收站为空"
    fi
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "启用回收站" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "关闭回收站" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "还原内容到主目录" "${gl_bai:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "清空回收站" "${gl_bai:-}"
    ui_sep_line "${gl_kjlan:-}"
    printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
    ui_frame_line
    read -r -p "输入你的选择: " choice || return 0

    case "$choice" in
      1)
        luopo_install_package trash-cli || {
          break_end
          continue
        }
        touch "$bashrc_profile"
        sed -i '/alias rm=/d' "$bashrc_profile"
        echo "alias rm='trash-put'" >>"$bashrc_profile"
        echo "回收站已启用，重新登录 SSH 后生效。"
        ;;
      2)
        touch "$bashrc_profile"
        sed -i '/alias rm=/d' "$bashrc_profile"
        echo "alias rm='rm -i'" >>"$bashrc_profile"
        echo "回收站已关闭，重新登录 SSH 后生效。"
        ;;
      3)
        read -r -p "输入要还原的文件名: " file_to_restore || return 0
        safe_name="$(basename "$file_to_restore")"
        if [[ -z "$file_to_restore" || "$safe_name" != "$file_to_restore" || "$safe_name" == "." || "$safe_name" == ".." ]]; then
          echo "文件名不合法（不允许路径分隔符）。"
        elif [[ -e "${trash_dir}/${safe_name}" ]]; then
          mv -- "${trash_dir}/${safe_name}" "$HOME/"
          echo "${safe_name} 已还原到 $HOME。"
        else
          echo "文件不存在。"
        fi
        ;;
      4)
        if ui_confirm_yn "确认清空回收站？"; then
          if command -v trash-empty >/dev/null 2>&1; then
            trash-empty
          elif [[ -d "$trash_dir" ]]; then
            find "$trash_dir" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
          fi
          echo "回收站已清空。"
        else
          echo "已取消。"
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

luopo_system_tools_file_menu() {
  root_use || return 1
  send_stats "文件管理器"

  (
    local choice dirname filename perm current_name new_name name src_path dest_path
    local file_to_transfer remote_ip remote_user remote_port remote_password
    while true; do
      clear
      ui_frame_line
      echo "文件管理器"
      ui_frame_line
      echo "当前路径: $PWD"
      ui_sep_line "${gl_kjlan:-}"
      ls -x 2>/dev/null || true
      ui_sep_line "${gl_kjlan:-}"
      ui_category_header "目录操作" "${gl_kjlan:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "1." "${gl_bai:-}" "进入目录" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "2." "${gl_bai:-}" "创建目录" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "3." "${gl_bai:-}" "修改目录权限" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "4." "${gl_bai:-}" "重命名目录" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "5." "${gl_bai:-}" "删除目录" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "6." "${gl_bai:-}" "返回上一级目录" "${gl_bai:-}"
      ui_sep_line "${gl_kjlan:-}"
      ui_category_header "文件操作" "${gl_kjlan:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "11." "${gl_bai:-}" "创建文件" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "12." "${gl_bai:-}" "编辑文件" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "13." "${gl_bai:-}" "修改文件权限" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "14." "${gl_bai:-}" "重命名文件" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "15." "${gl_bai:-}" "删除文件" "${gl_bai:-}"
      ui_sep_line "${gl_kjlan:-}"
      ui_category_header "归档与传输" "${gl_kjlan:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "21." "${gl_bai:-}" "压缩文件/目录" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "22." "${gl_bai:-}" "解压 .tar.gz" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "23." "${gl_bai:-}" "移动文件/目录" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "24." "${gl_bai:-}" "复制文件/目录" "${gl_bai:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "25." "${gl_bai:-}" "传文件至其他服务器" "${gl_bai:-}"
      ui_sep_line "${gl_kjlan:-}"
      printf '%b%-4s %b%s%b\n' "${gl_kjlan:-}" "0." "${gl_bai:-}" "返回上一级选单" "${gl_bai:-}"
      ui_frame_line
      read -r -p "请输入你的选择: " choice || return 0

      case "$choice" in
        1)
          read -r -p "请输入目录名: " dirname || return 0
          if ! cd "$dirname" 2>/dev/null; then
            echo "无法进入目录"
          fi
          ;;
        2)
          read -r -p "请输入要创建的目录名: " dirname || return 0
          if [[ -n "$dirname" ]] && mkdir -p -- "$dirname"; then
            echo "目录已创建"
          else
            echo "创建失败"
          fi
          ;;
        3)
          read -r -p "请输入目录名: " dirname || return 0
          read -r -p "请输入权限 (如 755): " perm || return 0
          if [[ -d "$dirname" && "$perm" =~ ^[0-7]{3,4}$ ]] && chmod "$perm" -- "$dirname"; then
            echo "权限已修改"
          else
            echo "修改失败"
          fi
          ;;
        4)
          read -r -p "请输入当前目录名: " current_name || return 0
          read -r -p "请输入新目录名: " new_name || return 0
          if [[ -d "$current_name" && -n "$new_name" ]] && mv -- "$current_name" "$new_name"; then
            echo "目录已重命名"
          else
            echo "重命名失败"
          fi
          ;;
        5)
          read -r -p "请输入要删除的目录名: " dirname || return 0
          if [[ -z "$dirname" || ! -d "$dirname" ]]; then
            echo "目录不存在。"
          elif ui_confirm_yn "确认删除目录 ${dirname} ?"; then
            rm -rf -- "$dirname"
            echo "目录已删除"
          else
            echo "已取消"
          fi
          ;;
        6)
          cd .. || true
          ;;
        11)
          read -r -p "请输入要创建的文件名: " filename || return 0
          if [[ -n "$filename" ]] && touch -- "$filename"; then
            echo "文件已创建"
          else
            echo "创建失败"
          fi
          ;;
        12)
          read -r -p "请输入要编辑的文件名: " filename || return 0
          if [[ -n "$filename" ]]; then
            luopo_install_package nano
            nano "$filename"
          else
            echo "文件名不能为空。"
          fi
          ;;
        13)
          read -r -p "请输入文件名: " filename || return 0
          read -r -p "请输入权限 (如 644): " perm || return 0
          if [[ -f "$filename" && "$perm" =~ ^[0-7]{3,4}$ ]] && chmod "$perm" -- "$filename"; then
            echo "权限已修改"
          else
            echo "修改失败"
          fi
          ;;
        14)
          read -r -p "请输入当前文件名: " current_name || return 0
          read -r -p "请输入新文件名: " new_name || return 0
          if [[ -f "$current_name" && -n "$new_name" ]] && mv -- "$current_name" "$new_name"; then
            echo "文件已重命名"
          else
            echo "重命名失败"
          fi
          ;;
        15)
          read -r -p "请输入要删除的文件名: " filename || return 0
          if [[ -z "$filename" || ! -f "$filename" ]]; then
            echo "文件不存在。"
          elif ui_confirm_yn "确认删除文件 ${filename} ?"; then
            rm -f -- "$filename"
            echo "文件已删除"
          else
            echo "已取消"
          fi
          ;;
        21)
          read -r -p "请输入要压缩的文件/目录名: " name || return 0
          if [[ -e "$name" ]]; then
            luopo_install_package tar
            if tar -czf "${name}.tar.gz" "$name"; then
              echo "已压缩为 ${name}.tar.gz"
            else
              echo "压缩失败"
            fi
          else
            echo "文件或目录不存在。"
          fi
          ;;
        22)
          read -r -p "请输入要解压的文件名 (.tar.gz): " filename || return 0
          if [[ -f "$filename" ]]; then
            luopo_install_package tar
            if tar -tzf "$filename" >/dev/null 2>&1 && tar -xzf "$filename"; then
              echo "已解压 $filename"
            else
              echo "压缩文件损坏或解压失败"
            fi
          else
            echo "压缩文件不存在。"
          fi
          ;;
        23)
          read -r -p "请输入源路径: " src_path || return 0
          read -r -p "请输入目标路径: " dest_path || return 0
          if [[ -e "$src_path" && -n "$dest_path" ]] && mv -- "$src_path" "$dest_path"; then
            echo "已移动到 $dest_path"
          else
            echo "移动失败"
          fi
          ;;
        24)
          read -r -p "请输入源路径: " src_path || return 0
          read -r -p "请输入目标路径: " dest_path || return 0
          if [[ -e "$src_path" && -n "$dest_path" ]] && cp -r -- "$src_path" "$dest_path"; then
            echo "已复制到 $dest_path"
          else
            echo "复制失败"
          fi
          ;;
        25)
          read -r -p "请输入要传送的文件路径: " file_to_transfer || return 0
          if [[ ! -f "$file_to_transfer" ]]; then
            echo "错误: 文件不存在。"
            break_end
            continue
          fi
          read -r -p "请输入远端服务器IP: " remote_ip || return 0
          read -r -p "请输入远端服务器用户名 [默认root]: " remote_user || return 0
          read -r -p "请输入登录端口 [默认22]: " remote_port || return 0
          remote_user="${remote_user:-root}"
          remote_port="${remote_port:-22}"
          if [[ -z "$remote_ip" ]]; then
            echo "远端服务器IP不能为空。"
            break_end
            continue
          fi
          read -r -s -p "请输入远端服务器密码（留空则使用 SSH Key）: " remote_password || return 0
          echo
          ssh-keygen -f "$HOME/.ssh/known_hosts" -R "$remote_ip" >/dev/null 2>&1 || true
          if [[ -n "$remote_password" ]]; then
            luopo_install_package sshpass
            SSHPASS="$remote_password" sshpass -e scp -P "$remote_port" -o StrictHostKeyChecking=no "$file_to_transfer" "${remote_user}@${remote_ip}:/home/"
          else
            scp -P "$remote_port" -o StrictHostKeyChecking=no "$file_to_transfer" "${remote_user}@${remote_ip}:/home/"
          fi
          echo "传输命令已执行，请检查上方输出确认结果。"
          ;;
        0) return 0 ;;
        *)
          luopo_system_tools_invalid_choice
          continue
          ;;
      esac
      break_end
    done
  )
}
