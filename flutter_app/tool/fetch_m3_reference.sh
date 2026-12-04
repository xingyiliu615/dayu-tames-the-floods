#!/usr/bin/env bash
# F4.5 / 2b：把 androidx compose material3 的源码拉到 flutter_app/android/m3_reference/，
# 只作「官方组件长什么样」的本地参考（不入库，见 flutter_app/.gitignore）。
# 取不到不算失败：跳过并在报告里说明（任务允许此项非必须）。
#
# 用法：bash flutter_app/tool/fetch_m3_reference.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/android/m3_reference"
REPO="https://github.com/androidx/androidx.git"
TMP="$(mktemp -d 2>/dev/null || mktemp -d -t m3ref)"
trap 'rm -rf "$TMP"' EXIT

log() { printf '%s\n' "$*"; }

clone_repo() {
  git clone --depth 1 --filter=blob:none --sparse "$REPO" "$TMP/androidx" >/dev/null 2>&1
}

copy_module() {
  local module="$1" src="$TMP/androidx/$1"
  rm -rf "$DEST"
  mkdir -p "$DEST"
  cp -R "$src"/. "$DEST"/ || return 1
  {
    printf 'repo: %s\n' "$REPO"
    printf 'commit: %s\n' "$(git -C "$TMP/androidx" rev-parse HEAD)"
    printf 'module: %s\n' "$module"
  } > "$DEST/SOURCE.txt"
  log "OK -> $DEST (module: $module)"
}

# 尝试 1：已知模块路径 compose/material3/material3。
# 尝试 2：用 ls-tree 按 FloatingActionButtonMenu 定位真实模块目录。
for attempt in 1 2; do
  log "attempt $attempt: cloning androidx (sparse)..."
  rm -rf "$TMP/androidx"
  if ! clone_repo; then
    log "attempt $attempt failed: clone"
    continue
  fi
  cd "$TMP/androidx" || continue

  MODULE=""
  if [ "$attempt" = 1 ]; then
    MODULE="compose/material3/material3"
  else
    HIT="$(git ls-tree -r --name-only HEAD | grep -i 'FloatingActionButtonMenu' | head -n 1)"
    if [ -n "$HIT" ]; then
      MODULE="$(printf '%s' "$HIT" | cut -d/ -f1-3)"
      log "located by ls-tree: $MODULE ($HIT)"
    fi
  fi

  if [ -z "$MODULE" ] || ! git ls-tree -r --name-only HEAD | grep -q "^$MODULE/"; then
    log "attempt $attempt failed: module not found"
    continue
  fi

  if ! git sparse-checkout set "$MODULE" >/dev/null 2>&1; then
    log "attempt $attempt failed: sparse-checkout"
    continue
  fi

  if [ -d "$MODULE" ] && copy_module "$MODULE"; then
    exit 0
  fi
  log "attempt $attempt failed: copy"
done

log "SKIP: 2 次尝试均未取到 material3 源码；不影响 analyze/构建/提交。"
exit 0
