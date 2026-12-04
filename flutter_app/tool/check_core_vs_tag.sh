#!/usr/bin/env bash
# 核心一致性（发布前复核）：把 legacy/ 中的 CORE 文件与 pre-flutter tag 对比。
#
# 目的：证明「迁移没有改动核心逻辑」。
#   - legacy/ 是原 Compose 工程（会话 9 由仓库根目录移入），保留原始工作树内容。
#   - 该工作树在会话 0 之前就存在少量未提交改动（见 PROGRESS「已知问题」），
#     因此与 tag 的差异应当**只有**下列 BASELINE 文件；其余任何差异都视为异常。
#   - 会话 8 的 4 个文件（Intent 目标/通知颜色）只在 flutter 副本中改过，legacy 仍与 tag 一致，
#     所以本脚本对它们应与 tag 完全相同；flutter 副本的差异由 check_core_unchanged.sh 归一化校验。
#
# 用法：bash flutter_app/tool/check_core_vs_tag.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$ROOT/legacy/src/main"
TAG="pre-flutter"

# 会话 0 基线时就存在的未提交改动（非本次迁移引入）。
BASELINE=(
  "java/com/water/widget/Account.java"          # 仅多一个空行，无逻辑差异
  "kotlin/com/water/widget/ThemeSettings.kt"    # 已存在的 dynamic_color 读写
  "kotlin/com/water/widget/ui/DashboardUiState.kt" # 已存在的 alipayLoginStatusText
)

FILES=$(sed -n '/^FILES=(/,/^)/p' "$ROOT/flutter_app/tool/check_core_unchanged.sh" \
  | grep -o '"[^"]*"' | tr -d '"' | grep -v '^$' | sed 's#\$LEGACY_PKG#com/water/widget#g')

is_baseline() {
  local rel="$1"
  for item in "${BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fail=0
baseline_count=0
for rel in $FILES; do
  mkdir -p "$TMP/$(dirname "$rel")"
  if ! git -C "$ROOT" show "$TAG:src/main/$rel" > "$TMP/$rel" 2>/dev/null; then
    echo "ERROR: tag $TAG 缺少文件：src/main/$rel" >&2
    fail=1
    continue
  fi
  if cmp -s "$TMP/$rel" "$SRC/$rel"; then
    continue
  fi
  if is_baseline "$rel"; then
    baseline_count=$((baseline_count + 1))
    echo "BASELINE（会话 0 前既有未提交改动，非迁移引入）：$rel"
    diff -u "$TMP/$rel" "$SRC/$rel" | sed -n '3,20p' || true
  else
    echo "DIFF（迁移引入了核心改动）：$rel" >&2
    diff -u "$TMP/$rel" "$SRC/$rel" >&2 || true
    fail=1
  fi
done

if [ "$fail" -ne 0 ]; then
  echo "check_core_vs_tag: FAILED" >&2
  exit 1
fi
echo "check_core_vs_tag: OK（$(echo "$FILES" | wc -w | tr -d ' ') 个 CORE 文件；与 $TAG 的差异仅 $baseline_count 个基线文件）"
