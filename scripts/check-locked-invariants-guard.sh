#!/usr/bin/env bash
# 硬拦截：改 Ridge/Invariants/LockedInvariants.swift 必须同批更新 LOCKED_AUTH.stamp。
# stamp 仅在本对话用户明确授权后由 Agent / 维护者写入；无 stamp 变更则 recurring / pre-commit / CI 失败。
#
# 用法：
#   ./scripts/check-locked-invariants-guard.sh              # 工作区相对 HEAD（本地）
#   ./scripts/check-locked-invariants-guard.sh --against REF  # REF...HEAD 范围（CI / PR）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

LOCKED="Ridge/Invariants/LockedInvariants.swift"
AUTH="Ridge/Invariants/LOCKED_AUTH.stamp"

AGAINST=""
if [[ "${1:-}" == --against ]]; then
  AGAINST="${2:-}"
  if [[ -z "$AGAINST" ]]; then
    echo "error: --against 需要 REF（如 origin/master）" >&2
    exit 2
  fi
elif [[ "${1:-}" == --against=* ]]; then
  AGAINST="${1#--against=}"
fi

path_changed() {
  local path="$1"
  if [[ -n "$AGAINST" ]]; then
    local base
    base="$(git merge-base "$AGAINST" HEAD 2>/dev/null || true)"
    if [[ -z "$base" ]]; then
      base="$AGAINST"
    fi
    git diff --name-only "${base}...HEAD" -- "$path" | grep -q .
    return $?
  fi
  # 工作区 / 暂存区相对 HEAD
  if ! git diff --quiet HEAD -- "$path" 2>/dev/null; then
    return 0
  fi
  if ! git diff --cached --quiet HEAD -- "$path" 2>/dev/null; then
    return 0
  fi
  # 尚未纳入版本库的新文件
  if [[ -f "$path" ]] && ! git ls-files --error-unmatch "$path" >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

locked_changed=false
auth_changed=false
if path_changed "$LOCKED"; then
  locked_changed=true
fi
if path_changed "$AUTH"; then
  auth_changed=true
fi

if [[ "$locked_changed" != true ]]; then
  echo "==> LockedInvariants guard: OK（锁定文件未改）"
  exit 0
fi

echo "==> LockedInvariants guard: 检测到 $LOCKED 变更"

if [[ "$auth_changed" != true ]]; then
  cat >&2 <<EOF
error: 硬拦截 — 改 LockedInvariants.swift 必须同批更新 $AUTH

未获得用户本对话明确授权时，禁止改锁定文件。
授权后须写入 / 更新 stamp（首行 AUTHORIZED，含 authorized-at / reason / lock-id），
再与 LockedInvariants.swift 一起提交。

详见 .cursor/rules/locked-invariants.mdc
EOF
  exit 1
fi

if [[ ! -f "$AUTH" ]]; then
  echo "error: 硬拦截 — 缺少 $AUTH" >&2
  exit 1
fi

if ! head -n 1 "$AUTH" | grep -qx 'AUTHORIZED'; then
  echo "error: 硬拦截 — $AUTH 首行必须是 AUTHORIZED" >&2
  exit 1
fi

if ! grep -qE '^authorized-at:[[:space:]]*.+' "$AUTH"; then
  echo "error: 硬拦截 — $AUTH 缺少 authorized-at:" >&2
  exit 1
fi

if ! grep -qE '^reason:[[:space:]]*.+' "$AUTH"; then
  echo "error: 硬拦截 — $AUTH 缺少 reason:" >&2
  exit 1
fi

if ! grep -qE '^lock-id:[[:space:]]*ridge\.locked-invariants\.' "$AUTH"; then
  echo "error: 硬拦截 — $AUTH 缺少合法 lock-id: ridge.locked-invariants.*" >&2
  exit 1
fi

# stamp 里的 lock-id 必须与源码 lockID 一致，防止只改一边。
SOURCE_LOCK_ID="$(
  rg -N --only-matching 'static let lockID = "([^"]+)"' -r '$1' "$LOCKED" | head -n 1
)"
STAMP_LOCK_ID="$(
  awk -F':[[:space:]]*' '/^lock-id:/{print $2; exit}' "$AUTH" | tr -d '\r'
)"
if [[ -z "$SOURCE_LOCK_ID" || -z "$STAMP_LOCK_ID" || "$SOURCE_LOCK_ID" != "$STAMP_LOCK_ID" ]]; then
  cat >&2 <<EOF
error: 硬拦截 — stamp lock-id 与 LockedInvariants.lockID 不一致
  stamp:  ${STAMP_LOCK_ID:-<empty>}
  source: ${SOURCE_LOCK_ID:-<empty>}
EOF
  exit 1
fi

echo "==> LockedInvariants guard: OK（stamp 已同批更新且与 lockID 一致）"
exit 0
