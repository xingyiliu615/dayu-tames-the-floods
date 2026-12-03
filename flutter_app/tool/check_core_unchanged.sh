#!/usr/bin/env bash
# 核心一致性检查：逐文件对比「原仓库 CORE 文件」与「Flutter 工程中同名文件」。
# 任何差异（bridge 包除外）都导致失败退出（exit 1）。
#
# 会话 8 例外（AGENTS §5 已确认）：通知/磁贴/小部件三类原生组件的 Intent 目标
# 由已删除的 Compose ConfigActivity 改为 Flutter 宿主 MainActivity + 路由参数，
# 通知补 Notification.setColor 样式行。因此以下 4 个文件采用「归一化后逐字节一致」：
#   - java/com/water/widget/AppNotifications.java
#   - java/com/water/widget/WaterTileService.java
#   - java/com/water/widget/WaterWidgetProvider.java
#   - kotlin/com/water/widget/TaskForegroundService.kt
# 归一化只抹掉 Intent 目标 / 路由 extra / 通知颜色这几处，其余任何改动仍会失败。
# 另外：CORE 中不得再残留指向 ConfigActivity 的引用。
#
# 用法：bash flutter_app/tool/check_core_unchanged.sh
set -euo pipefail

# 仓库根目录（本脚本位于 flutter_app/tool/）
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# 会话 9：原 Compose 工程整体移到 legacy/（用户确认），CORE 基线路径随之调整。
SRC="$ROOT/legacy/src/main"
DST="$ROOT/flutter_app/android/app/src/main"

# CORE + CORE 依赖文件（相对 src/main 的路径），与会话 1 复制的文件一一对应。
# bridge 包（com.water.widget.bridge）不在此清单，本脚本也不对 bridge 包做比较。
FILES=(
  # Java（9）
  "java/com/water/widget/Account.java"
  "java/com/water/widget/AccountStore.java"
  "java/com/water/widget/AppNotifications.java"
  "java/com/water/widget/IlifeApi.java"
  "java/com/water/widget/Signer.java"
  "java/com/water/widget/WaterApi.java"
  "java/com/water/widget/WaterService.java"
  "java/com/water/widget/WaterTileService.java"
  "java/com/water/widget/WaterWidgetProvider.java"
  # Kotlin 根包（22）
  "kotlin/com/water/widget/AccountExecutionPlanner.kt"
  "kotlin/com/water/widget/AppUpdates.kt"
  "kotlin/com/water/widget/AutoTasks.kt"
  "kotlin/com/water/widget/AutoTaskSchedule.kt"
  "kotlin/com/water/widget/DailySignInPlanner.kt"
  "kotlin/com/water/widget/DeviceIdParser.kt"
  "kotlin/com/water/widget/LoginStatusStore.kt"
  "kotlin/com/water/widget/TaskExecutionCoordinator.kt"
  "kotlin/com/water/widget/TaskForegroundService.kt"
  "kotlin/com/water/widget/TaskMissionPlanner.kt"
  "kotlin/com/water/widget/TaskNotificationTextFormatter.kt"
  "kotlin/com/water/widget/TaskRiskConsent.kt"
  "kotlin/com/water/widget/TaskRunRepository.kt"
  "kotlin/com/water/widget/ThemeSettings.kt"
  "kotlin/com/water/widget/TokenImportResolver.kt"
  "kotlin/com/water/widget/TokenTaskRateLimiter.kt"
  "kotlin/com/water/widget/TokenValidity.kt"
  "kotlin/com/water/widget/WalletModels.kt"
  "kotlin/com/water/widget/WaterConsumptionParser.kt"
  "kotlin/com/water/widget/WaterControlState.kt"
  "kotlin/com/water/widget/WaterEstimate.kt"
  "kotlin/com/water/widget/WaterUsageSettings.kt"
  # ui 包 CORE 依赖（3）
  "kotlin/com/water/widget/ui/DashboardUiState.kt"
  "kotlin/com/water/widget/ui/TaskLogFormatter.kt"
  "kotlin/com/water/widget/ui/UsageHistoryStore.kt"
)

# 会话 8 允许「Intent 目标 / 通知颜色」差异的文件（其余行必须逐字节一致）。
ALLOWED=(
  "java/com/water/widget/AppNotifications.java"
  "java/com/water/widget/WaterTileService.java"
  "java/com/water/widget/WaterWidgetProvider.java"
  "kotlin/com/water/widget/TaskForegroundService.kt"
)

is_allowed() {
  local rel="$1"
  for item in "${ALLOWED[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

# 把会话 8 允许的改动归一化掉，再逐字节比较。
# 只抹掉：MainActivity 目标、路由 extra、恢复常量归属、通知颜色、对应 import 与空行。
normalize() {
  sed \
    -e 's/MainActivity/ConfigActivity/g' \
    -e 's/NativeRoutes\.EXTRA_OPEN_WATER_RECOVERY/ConfigActivity.EXTRA_OPEN_WATER_RECOVERY/g' \
    -e '/\.putExtra(NativeRoutes\.EXTRA_ROUTE, NativeRoutes\.ROUTE_HOME)/d' \
    -e '/\.setColor(ContextCompat\.getColor(context, R\.color\.notification_accent))/d' \
    -e '/\.setColor(getColor(R\.color\.notification_accent))/d' \
    -e '/^import androidx\.core\.content\.ContextCompat;$/d' \
    -e '/^[[:space:]]*$/d' \
    "$1"
}

fail=0
for rel in "${FILES[@]}"; do
  a="$SRC/$rel"
  b="$DST/$rel"
  if [ ! -f "$a" ]; then
    echo "ERROR: 原仓库 CORE 文件不存在：$rel" >&2
    fail=1
    continue
  fi
  if [ ! -f "$b" ]; then
    echo "ERROR: Flutter 工程缺少 CORE 文件：$rel" >&2
    fail=1
    continue
  fi
  if is_allowed "$rel"; then
    if ! cmp -s <(normalize "$a") <(normalize "$b"); then
      echo "DIFF（除已确认的 Intent 目标/通知颜色外仍有改动）：$rel" >&2
      diff -u <(normalize "$a") <(normalize "$b") >&2 || true
      fail=1
    fi
  elif ! cmp -s "$a" "$b"; then
    echo "DIFF: $rel" >&2
    fail=1
  fi
done

# 会话 8 验收：CORE 与资源里不得再有指向已删除 Compose Activity 的引用。
if grep -rnE 'ConfigActivity\.(class|EXTRA_)' "$DST" >/dev/null 2>&1; then
  echo "ERROR: 仍有指向 ConfigActivity 的 CORE 引用：" >&2
  grep -rnE 'ConfigActivity\.(class|EXTRA_)' "$DST" >&2 || true
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  echo "check_core_unchanged: FAILED（存在差异或缺失文件）" >&2
  exit 1
fi

echo "check_core_unchanged: OK（${#FILES[@]} 个 CORE 文件与原仓库一致；其中 ${#ALLOWED[@]} 个仅允许 Intent 目标/通知颜色差异）"
