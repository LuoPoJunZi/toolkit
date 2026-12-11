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

color_text() {
  local color="$1"
  shift
  local text="$*"
  if supports_color; then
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
  read -r -p "$(msg prompt_press_enter)" _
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
  read -r -p "$(msg "$prompt_key")" ans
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

# Rows are separators, category titles, or number|label|handler records.
render_grouped_menu_rows() {
  local color="$1"
  shift
  local row number label
  for row in "$@"; do
    case "$row" in
      ---)
        printf '%b----------------------------------------%b\n' "$color" "$gl_bai"
        ;;
      '##|'*)
        printf '%b[ %s ]%b\n' "$color" "${row#*|}" "$gl_bai"
        ;;
      *)
        IFS='|' read -r number label _ <<<"$row"
        printf '%b%-4s %b%s%b\n' "$color" "${number}." "$gl_bai" "$label" "$gl_bai"
        ;;
    esac
  done
}
