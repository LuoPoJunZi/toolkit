#!/usr/bin/env bash
set -euo pipefail

get_toolkit_version() {
  local base_dir version_file
  base_dir="${ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
  version_file="$base_dir/VERSION"
  if [[ -f "$version_file" ]]; then
    tr -d '[:space:]' <"$version_file"
    return
  fi
  echo "dev"
}

render_banner() {
  local version
  version="$(get_toolkit_version)"
  msg banner_title_fmt "$version"
  msg banner_quick_start
}

supports_color() {
  [[ -t 1 ]] || return 1
  command -v tput >/dev/null 2>&1 || return 1
  [[ "$(tput colors 2>/dev/null || echo 0)" -ge 8 ]]
}

luopo_init_colors() {
  if [[ -z "${NO_COLOR:-}" ]] && supports_color; then
    gl_lv=$'\033[32m'
    gl_hong=$'\033[31m'
    gl_huang=$'\033[33m'
    gl_hui=$'\033[90m'
    gl_bai=$'\033[0m'
    gl_kjlan=$'\033[96m'
  else
    gl_lv=""
    gl_hong=""
    gl_huang=""
    gl_hui=""
    gl_bai=""
    gl_kjlan=""
  fi
}

luopo_init_colors

color_text() {
  local color="$1"
  shift
  local text="$*"
  if [[ -z "${NO_COLOR:-}" ]] && supports_color; then
    printf '\033[%sm%s\033[0m' "$color" "$text"
    return
  fi
  printf '%s' "$text"
}

msg() {
  local key="$1"
  shift || true
  local value="${I18N[$key]:-}"
  if [[ -z "$value" ]]; then
    echo "$key $*"
    return
  fi
  # Translation values are trusted printf templates with positional placeholders.
  # shellcheck disable=SC2059
  printf "$value" "$@"
  printf '\n'
}

press_enter() {
  read -r -p "$(msg prompt_press_enter)" _ || true
}

read_menu_choice() {
  local __var_name="$1"
  local __prompt="${2:-$(msg prompt_select)}"
  local __input
  read -r -p "$__prompt" __input || return 1
  printf -v "$__var_name" '%s' "$__input"
}

is_yes() {
  local ans="${1:-}"
  [[ "$ans" == "y" || "$ans" == "Y" ]]
}

confirm() {
  local prompt_key="$1"
  local ans=""
  read -r -p "$(msg "$prompt_key")" ans || return 1
  is_yes "$ans"
}

ui_frame_line() {
  echo "========================================"
}

ui_sep_line() {
  local color="${1:-}"
  printf '%b----------------------------------------%b\n' "$color" "${gl_bai:-}"
}

ui_category_header() {
  local title="$1"
  local color="${2:-}"
  printf '%b[ %s ]%b\n' "$color" "$title" "${gl_bai:-}"
}

ui_confirm_yn() {
  local prompt="$1"
  local ans=""
  read -r -p "${prompt} (Y/N): " ans || return 1
  is_yes "$ans"
}

# Unified single-column menu item renderer.
# Ensures the first character after "." is vertically aligned.
menu_item() {
  local number="$1"
  shift
  local text="$*"
  printf " %-3s %s\n" "${number}." "$text"
}

menu_item_message() {
  local number="$1"
  shift
  printf ' %-3s ' "${number}."
  msg "$@"
}

# Rows are separators, category titles, or number|label|handler[|pause_mode] records.
render_grouped_menu_rows() {
  local color="$1"
  shift
  local row number label
  for row in "$@"; do
    case "$row" in
      ---)
        printf '%b----------------------------------------%b\n' "$color" "${gl_bai:-}"
        ;;
      '##|'*)
        printf '%b[ %s ]%b\n' "$color" "${row#*|}" "${gl_bai:-}"
        ;;
      *)
        IFS='|' read -r number label _ <<<"$row"
        printf '%b%-4s %b%s%b\n' "$color" "${number}." "${gl_bai:-}" "$label" "${gl_bai:-}"
        ;;
    esac
  done
}

ui_dispatch_grouped_rows() {
  local choice="$1"
  local -n rows_ref="$2"
  local row number handler pause_mode

  if [[ "$choice" == "0" ]]; then
    return 1
  fi

  for row in "${rows_ref[@]}"; do
    case "$row" in
      --- | '##|'*)
        continue
        ;;
      *)
        IFS='|' read -r number _ handler pause_mode <<<"$row"
        if [[ "$number" == "$choice" ]]; then
          if ! "$handler"; then
            if declare -F log_error >/dev/null; then
              log_error "submenu_action_failed:$handler"
            fi
          fi
          if [[ "$pause_mode" == "pause" ]]; then
            press_enter
          fi
          return 0
        fi
        ;;
    esac
  done

  echo "无效的输入!"
  press_enter
  return 0
}

ui_run_grouped_submenu() {
  local title="$1"
  local color="$2"
  local banner_fn="$3"
  local array_name="$4"
  local back_label="${5:-返回主菜单}"
  local -n submenu_rows_ref="$array_name"
  local sub_choice=""

  while true; do
    clear
    ui_frame_line
    echo "$title"
    ui_frame_line
    if [[ -n "$banner_fn" ]]; then
      "$banner_fn"
    fi
    render_grouped_menu_rows "$color" "${submenu_rows_ref[@]}"
    ui_sep_line "$color"
    printf '%b%-4s %b%s%b\n' "$color" "0." "${gl_bai:-}" "$back_label" "${gl_bai:-}"
    ui_frame_line
    read -r -p "请输入你的选择: " sub_choice || return 0
    if ! ui_dispatch_grouped_rows "$sub_choice" "$array_name"; then
      return 0
    fi
  done
}
