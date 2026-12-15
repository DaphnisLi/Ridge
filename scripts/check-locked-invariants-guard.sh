#!/usr/bin/env bash
# LockedInvariants 闸门已开放（用户 2026-12-15 明确授权：锁定文件不再需要逐次授权，可直接改）。
# 本脚本保留为 no-op 占位：保留调用点（pre-commit / recurring / CI）以免改动接线，
# 但不再拦截任何 LockedInvariants.swift 变更。
set -euo pipefail

echo "==> LockedInvariants guard: 已开放（无需授权，直接放行）"
exit 0
