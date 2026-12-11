#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

case "$#:${1:-}" in
  0:) syntax_only=0 ;;
  1:--syntax-only) syntax_only=1 ;;
  *)
    printf 'Usage: %s [--syntax-only]\n' "$0" >&2
    exit 2
    ;;
esac

lint_tracked_shell_files() {
  local file tool
  local -a tracked_shell_files shell_files=() missing_tools=()
  mapfile -d '' -t tracked_shell_files
  for file in "${tracked_shell_files[@]}"; do
    if [[ -f "$file" ]]; then
      shell_files+=("./$file")
    fi
  done
  if ((${#shell_files[@]} == 0)); then
    echo "No tracked Bash files found."
    return 0
  fi

  if ((syntax_only == 0)); then
    for tool in shellcheck shfmt; do
      if ! command -v "$tool" >/dev/null 2>&1; then
        missing_tools+=("$tool")
      fi
    done
    if ((${#missing_tools[@]} > 0)); then
      printf 'Missing required lint tool: %s\n' "${missing_tools[@]}" >&2
      return 127
    fi
  fi

  for file in "${shell_files[@]}"; do
    bash -n "$file" || return
  done
  if ((syntax_only == 0)); then
    shellcheck "${shell_files[@]}" || return
    shfmt -d -i 2 -ci -bn "${shell_files[@]}"
  fi
}

git ls-files -z -- '*.sh' | lint_tracked_shell_files
