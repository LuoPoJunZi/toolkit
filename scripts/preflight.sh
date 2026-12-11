#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

git diff --check
git diff --cached --check

if command -v shellcheck >/dev/null 2>&1 && command -v shfmt >/dev/null 2>&1; then
  bash scripts/lint.sh
else
  echo "shellcheck/shfmt not found; running Bash syntax checks only (CI still enforces full lint)."
  bash scripts/lint.sh --syntax-only
fi

bash scripts/check-version-sync.sh
bash tests/smoke_menu.sh
