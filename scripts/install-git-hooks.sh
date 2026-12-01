#!/usr/bin/env bash
# 安装仓库内 .githooks（含 LockedInvariants 硬拦截 pre-commit）。
# 不改全局 gitconfig；只对本仓库设置 core.hooksPath。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
chmod +x "$ROOT/.githooks/pre-commit" "$ROOT/scripts/check-locked-invariants-guard.sh"
git config core.hooksPath .githooks
echo "==> Git hooksPath → .githooks（LockedInvariants pre-commit 已启用）"
