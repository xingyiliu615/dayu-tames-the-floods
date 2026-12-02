#!/usr/bin/env bash
# 核心一致性检查：逐文件对比「原仓库 CORE 文件」与「Flutter 工程中同名文件」。
# 任何差异（bridge 包除外）都导致失败退出（exit 1）。
#
# 用法：bash flutter_app/tool/check_core_unchanged.sh
set -euo pipefail

# 仓库根目录（本脚本位于 flutter_app/tool/）
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$ROOT/src/main"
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
  if ! cmp -s "$a" "$b"; then
    echo "DIFF: $rel" >&2
    fail=1
  fi
done

if [ "$fail" -ne 0 ]; then
  echo "check_core_unchanged: FAILED（存在差异或缺失文件）" >&2
  exit 1
fi

echo "check_core_unchanged: OK（${#FILES[@]} 个 CORE 文件与原仓库逐字节一致）"
