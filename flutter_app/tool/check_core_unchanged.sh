#!/usr/bin/env bash
# 核心一致性检查：逐文件对比「原仓库 CORE 文件」与「Flutter 工程中同名文件」。
# 任何差异（bridge 包除外）都导致失败退出（exit 1）。
#
# R1（改名）：Flutter 副本的包名改为 com.dayu.zhishui，legacy 基线仍是 com.water.widget。
# 比较前做两类归一化，其余字节必须一致：
#   1) 包名：com.dayu.zhishui → com.water.widget（唯一的结构性归一化）；
#   2) R1 品牌串：DayuZhishui/ → WaterWidget/、DayuZhishui- → WaterWidget-、
#      占位更新源 dayu-zhishui/dayu-zhishui → 上游 nocookies111/life-798。
#      只影响 IlifeApi.java 的 UA 与 AppUpdates.kt 的更新源常量；这两处已在
#      docs/core-change-allowlist.md 的「R1」条目登记。
#
# 会话 8 例外（AGENTS §5 已确认）：通知/磁贴/小部件三类原生组件的 Intent 目标
# 由已删除的 Compose ConfigActivity 改为 Flutter 宿主 MainActivity + 路由参数，
# 通知补 Notification.setColor 样式行。因此以下 4 个文件在归一化后再逐字节比较：
#   - java/.../AppNotifications.java
#   - java/.../WaterTileService.java
#   - java/.../WaterWidgetProvider.java
#   - kotlin/.../TaskForegroundService.kt
# 归一化只抹掉包名/品牌串 + Intent 目标/路由 extra/通知颜色，其余任何改动仍会失败。
#
# 用法：bash flutter_app/tool/check_core_unchanged.sh
#
# F5（实时更新）：通知呈现层需要改写 4 个 CORE 文件的样式/字段（经用户确认）：
#   AppNotifications.java、WaterService.java、TaskForegroundService.kt、
#   TaskNotificationTextFormatter.kt。
# 这 4 个文件改为与 flutter_app/tool/core-baseline-f5/ 下的 F5 基线逐字节比较，
# 仍能发现 F5 之后的任何改动；其余 CORE 文件继续与 legacy 基线比较。
#
# F9（应用内更新）：AppUpdates.kt 需要双源检查、语义化版本、ETag、下载/校验所需的
# 纯函数与资产命名（经用户确认）。该文件改为与 tool/core-baseline-f9/AppUpdates.kt
# 逐字节比较，F9 之后的任何改动仍会失败。
#
# P11（设备停止/积分/服务端时间）：IlifeApi.java 增加 serverNowMillis、viewInfo/
# scoreLst 的通道重载；WaterService.java 用服务端时间计算账单窗口并按通道请求积分明细。
# 这两个文件改为与 tool/core-baseline-p11/ 逐字节比较（经用户确认，2026-12-04）。
#
# P12（实时更新/停止同步/每日积分）：WaterService 快速轮询与结算态、WaterConsumptionParser
# 待结算/cata/时间容差、AppNotifications 结算通知与确定进度、TaskForegroundService 完成岛、
# TaskNotificationTextFormatter 积分进度、TaskMissionPlanner 每日总分。经用户确认（2026-12-05），
# 这 6 个文件改为与 tool/core-baseline-p12/ 逐字节比较，P12 之后的任何改动仍会失败。
#
# P13（自动任务前置拦截）：AutoTasks.kt 在触发前检查未开通积分/今日已领完，改为与
# tool/core-baseline-p13/ 逐字节比较（经用户确认，2026-12-05）。新增 TaskDailyInspector.kt
# 为共享只读检查，不属于 legacy 的 34 个 CORE 文件，登记在 allowlist。
#
# P15（任务进度源/去上限/消费双币种/会话时间）：TaskForegroundService.kt、
# TaskMissionPlanner.kt、WaterConsumptionParser.kt、WaterControlState.kt 改为与
# tool/core-baseline-p15/ 逐字节比较；WaterNotificationTextFormatter.kt 为通知呈现层
# 新文件，也加入 P15_NEW_FILES 校验。经用户 2026-12-06 明确授权。
#
# P16（动态岛数字口径/更新可靠性）：TaskNotificationTextFormatter.kt 统一收起/展开的
# “今日已增”口径；TaskForegroundService.kt 只删除已废弃的 earnedPoints 通知字段，
# 不改任务调度/计分。两文件改为与 tool/core-baseline-p16/ 逐字节比较（2026-12-06）。
set -euo pipefail

# 仓库根目录（本脚本位于 flutter_app/tool/）
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# 会话 9：原 Compose 工程整体移到 legacy/（用户确认），CORE 基线路径随之调整。
SRC="$ROOT/legacy/src/main"
DST="$ROOT/flutter_app/android/app/src/main"

# 包路径映射：legacy 用旧包名，Flutter 副本用新包名。
LEGACY_PKG="com/water/widget"
NEW_PKG="com/dayu/zhishui"

# CORE + CORE 依赖文件（相对 src/main 的路径，按 legacy 旧包名书写），与会话 1 复制的文件一一对应。
# bridge 包（com.dayu.zhishui.bridge）不在此清单，本脚本也不对 bridge 包做比较。
FILES=(
  # Java（9）
  "java/$LEGACY_PKG/Account.java"
  "java/$LEGACY_PKG/AccountStore.java"
  "java/$LEGACY_PKG/AppNotifications.java"
  "java/$LEGACY_PKG/IlifeApi.java"
  "java/$LEGACY_PKG/Signer.java"
  "java/$LEGACY_PKG/WaterApi.java"
  "java/$LEGACY_PKG/WaterService.java"
  "java/$LEGACY_PKG/WaterTileService.java"
  "java/$LEGACY_PKG/WaterWidgetProvider.java"
  # Kotlin 根包（22）
  "kotlin/$LEGACY_PKG/AccountExecutionPlanner.kt"
  "kotlin/$LEGACY_PKG/AppUpdates.kt"
  "kotlin/$LEGACY_PKG/AutoTasks.kt"
  "kotlin/$LEGACY_PKG/AutoTaskSchedule.kt"
  "kotlin/$LEGACY_PKG/DailySignInPlanner.kt"
  "kotlin/$LEGACY_PKG/DeviceIdParser.kt"
  "kotlin/$LEGACY_PKG/LoginStatusStore.kt"
  "kotlin/$LEGACY_PKG/TaskExecutionCoordinator.kt"
  "kotlin/$LEGACY_PKG/TaskForegroundService.kt"
  "kotlin/$LEGACY_PKG/TaskMissionPlanner.kt"
  "kotlin/$LEGACY_PKG/TaskNotificationTextFormatter.kt"
  "kotlin/$LEGACY_PKG/TaskRiskConsent.kt"
  "kotlin/$LEGACY_PKG/TaskRunRepository.kt"
  "kotlin/$LEGACY_PKG/ThemeSettings.kt"
  "kotlin/$LEGACY_PKG/TokenImportResolver.kt"
  "kotlin/$LEGACY_PKG/TokenTaskRateLimiter.kt"
  "kotlin/$LEGACY_PKG/TokenValidity.kt"
  "kotlin/$LEGACY_PKG/WalletModels.kt"
  "kotlin/$LEGACY_PKG/WaterConsumptionParser.kt"
  "kotlin/$LEGACY_PKG/WaterControlState.kt"
  "kotlin/$LEGACY_PKG/WaterEstimate.kt"
  "kotlin/$LEGACY_PKG/WaterUsageSettings.kt"
  # ui 包 CORE 依赖（3）
  "kotlin/$LEGACY_PKG/ui/DashboardUiState.kt"
  "kotlin/$LEGACY_PKG/ui/TaskLogFormatter.kt"
  "kotlin/$LEGACY_PKG/ui/UsageHistoryStore.kt"
)

# 会话 8 允许「Intent 目标 / 通知颜色」差异的文件（其余行必须逐字节一致）。
ALLOWED=(
  "java/$LEGACY_PKG/WaterTileService.java"
  "java/$LEGACY_PKG/WaterWidgetProvider.java"
)

# F5 通知呈现层：与 F5 基线比较（基线即 F5 会话结束时的内容）。
F5_BASELINE=(
  "java/$LEGACY_PKG/AppNotifications.java"
  "java/$LEGACY_PKG/WaterService.java"
  "kotlin/$LEGACY_PKG/TaskForegroundService.kt"
  "kotlin/$LEGACY_PKG/TaskNotificationTextFormatter.kt"
)
F5_BASELINE_DIR="$ROOT/flutter_app/tool/core-baseline-f5"

# F9 更新链路：AppUpdates.kt 与 F9 基线比较。
F9_BASELINE=(
  "kotlin/$LEGACY_PKG/AppUpdates.kt"
)
F9_BASELINE_DIR="$ROOT/flutter_app/tool/core-baseline-f9"

# P11 设备停止/积分/服务端时间：与 P11 基线比较。
P11_BASELINE=(
  "java/$LEGACY_PKG/IlifeApi.java"
  "java/$LEGACY_PKG/WaterService.java"
)
P11_BASELINE_DIR="$ROOT/flutter_app/tool/core-baseline-p11"

# P12 实时更新/停止同步/每日积分：与 P12 基线比较（优先于 P11/F5）。
P12_BASELINE=(
  "java/$LEGACY_PKG/AppNotifications.java"
  "java/$LEGACY_PKG/WaterService.java"
  "kotlin/$LEGACY_PKG/TaskForegroundService.kt"
  "kotlin/$LEGACY_PKG/TaskNotificationTextFormatter.kt"
  "kotlin/$LEGACY_PKG/TaskMissionPlanner.kt"
  "kotlin/$LEGACY_PKG/WaterConsumptionParser.kt"
)
P12_BASELINE_DIR="$ROOT/flutter_app/tool/core-baseline-p12"

# P13 自动任务前置拦截：AutoTasks.kt 与 P13 基线比较（优先于 P12）。
P13_BASELINE=(
  "kotlin/$LEGACY_PKG/AutoTasks.kt"
)
P13_BASELINE_DIR="$ROOT/flutter_app/tool/core-baseline-p13"

# P15 任务进度源/去上限/消费双币种/会话时间：与 P15 基线比较（优先于 P13/P12）。
P15_BASELINE=(
  "kotlin/$LEGACY_PKG/TaskForegroundService.kt"
  "kotlin/$LEGACY_PKG/TaskMissionPlanner.kt"
  "kotlin/$LEGACY_PKG/WaterConsumptionParser.kt"
  "kotlin/$LEGACY_PKG/WaterControlState.kt"
)
P15_BASELINE_DIR="$ROOT/flutter_app/tool/core-baseline-p15"
# P15 新增/不在 legacy FILES 的通知呈现层文件：只与 P15 基线比较。
P15_NEW_FILES=(
  "kotlin/$NEW_PKG/WaterNotificationTextFormatter.kt"
)

# P16 动态岛数字口径/更新可靠性：与 P16 基线比较（优先于 P15/P12）。
P16_BASELINE=(
  "kotlin/$LEGACY_PKG/TaskForegroundService.kt"
  "kotlin/$LEGACY_PKG/TaskNotificationTextFormatter.kt"
)
P16_BASELINE_DIR="$ROOT/flutter_app/tool/core-baseline-p16"

is_allowed() {
  local rel="$1"
  for item in "${ALLOWED[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

is_f5_baseline() {
  local rel="$1"
  for item in "${F5_BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

is_f9_baseline() {
  local rel="$1"
  for item in "${F9_BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

is_p11_baseline() {
  local rel="$1"
  for item in "${P11_BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

is_p12_baseline() {
  local rel="$1"
  for item in "${P12_BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

is_p13_baseline() {
  local rel="$1"
  for item in "${P13_BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

is_p15_baseline() {
  local rel="$1"
  for item in "${P15_BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

is_p16_baseline() {
  local rel="$1"
  for item in "${P16_BASELINE[@]}"; do
    [ "$item" = "$rel" ] && return 0
  done
  return 1
}

# 把 R1 改名与会话 8 允许的改动归一化掉，再逐字节比较。
# R1：新包名 → 旧包名；品牌串/占位更新源 → 上游原文。
# 会话 8：MainActivity 目标、路由 extra、恢复常量归属、通知颜色、对应 import 与空行。
normalize() {
  sed \
    -e 's/com\.dayu\.zhishui/com.water.widget/g' \
    -e 's#dayu-zhishui/dayu-zhishui#nocookies111/life-798#g' \
    -e 's/DayuZhishui-/WaterWidget-/g' \
    -e 's#DayuZhishui/#WaterWidget/#g' \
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
  rel_new="${rel//$LEGACY_PKG/$NEW_PKG}"
  b="$DST/$rel_new"
  if [ ! -f "$a" ]; then
    echo "ERROR: 原仓库 CORE 文件不存在：$rel" >&2
    fail=1
    continue
  fi
  if [ ! -f "$b" ]; then
    echo "ERROR: Flutter 工程缺少 CORE 文件：$rel_new" >&2
    fail=1
    continue
  fi
  if is_p16_baseline "$rel"; then
    base="$P16_BASELINE_DIR/$(basename "$rel")"
    if [ ! -f "$base" ]; then
      echo "ERROR: 缺少 P16 基线文件：tool/core-baseline-p16/$(basename "$rel")" >&2
      fail=1
    elif ! cmp -s "$base" "$b"; then
      echo "DIFF（P16 动态岛数字口径与更新可靠性与 P16 基线不一致）：$rel_new" >&2
      diff -u "$base" "$b" >&2 || true
      fail=1
    fi
    continue
  fi
  if is_p15_baseline "$rel"; then
    base="$P15_BASELINE_DIR/$(basename "$rel")"
    if [ ! -f "$base" ]; then
      echo "ERROR: 缺少 P15 基线文件：tool/core-baseline-p15/$(basename "$rel")" >&2
      fail=1
    elif ! cmp -s "$base" "$b"; then
      echo "DIFF（P15 任务进度/消费双币种/会话时间与 P15 基线不一致）：$rel_new" >&2
      diff -u "$base" "$b" >&2 || true
      fail=1
    fi
    continue
  fi
  if is_p13_baseline "$rel"; then
    base="$P13_BASELINE_DIR/$(basename "$rel")"
    if [ ! -f "$base" ]; then
      echo "ERROR: 缺少 P13 基线文件：tool/core-baseline-p13/$(basename "$rel")" >&2
      fail=1
    elif ! cmp -s "$base" "$b"; then
      echo "DIFF（P13 自动任务前置拦截与 P13 基线不一致）：$rel_new" >&2
      diff -u "$base" "$b" >&2 || true
      fail=1
    fi
    continue
  fi
  if is_p12_baseline "$rel"; then
    base="$P12_BASELINE_DIR/$(basename "$rel")"
    if [ ! -f "$base" ]; then
      echo "ERROR: 缺少 P12 基线文件：tool/core-baseline-p12/$(basename "$rel")" >&2
      fail=1
    elif ! cmp -s "$base" "$b"; then
      echo "DIFF（P12 实时更新/停止同步/每日积分改动与 P12 基线不一致）：$rel_new" >&2
      diff -u "$base" "$b" >&2 || true
      fail=1
    fi
    continue
  fi
  if is_p11_baseline "$rel"; then
    base="$P11_BASELINE_DIR/$(basename "$rel")"
    if [ ! -f "$base" ]; then
      echo "ERROR: 缺少 P11 基线文件：tool/core-baseline-p11/$(basename "$rel")" >&2
      fail=1
    elif ! cmp -s "$base" "$b"; then
      echo "DIFF（P11 设备停止/积分/时间改动与 P11 基线不一致）：$rel_new" >&2
      diff -u "$base" "$b" >&2 || true
      fail=1
    fi
    continue
  fi
  if is_f9_baseline "$rel"; then
    base="$F9_BASELINE_DIR/$(basename "$rel")"
    if [ ! -f "$base" ]; then
      echo "ERROR: 缺少 F9 基线文件：tool/core-baseline-f9/$(basename "$rel")" >&2
      fail=1
    elif ! cmp -s "$base" "$b"; then
      echo "DIFF（F9 更新链路与 F9 基线不一致）：$rel_new" >&2
      diff -u "$base" "$b" >&2 || true
      fail=1
    fi
    continue
  fi
  if is_f5_baseline "$rel"; then
    base="$F5_BASELINE_DIR/$(basename "$rel")"
    if [ ! -f "$base" ]; then
      echo "ERROR: 缺少 F5 基线文件：tool/core-baseline-f5/$(basename "$rel")" >&2
      fail=1
    elif ! cmp -s "$base" "$b"; then
      echo "DIFF（F5 通知呈现层与 F5 基线不一致）：$rel_new" >&2
      diff -u "$base" "$b" >&2 || true
      fail=1
    fi
    continue
  fi
  if is_allowed "$rel"; then
    if ! cmp -s <(normalize "$a") <(normalize "$b"); then
      echo "DIFF（除已确认的包名/Intent 目标/通知颜色外仍有改动）：$rel_new" >&2
      diff -u <(normalize "$a") <(normalize "$b") >&2 || true
      fail=1
    fi
  elif ! cmp -s <(normalize "$a") <(normalize "$b"); then
    echo "DIFF: $rel_new" >&2
    diff -u <(normalize "$a") <(normalize "$b") >&2 || true
    fail=1
  fi
done

# P15 新增的通知呈现层文件不在 legacy FILES 中，单独与 P15 基线比较。
for rel in "${P15_NEW_FILES[@]}"; do
  b="$DST/$rel"
  base="$P15_BASELINE_DIR/$(basename "$rel")"
  if [ ! -f "$b" ]; then
    echo "ERROR: Flutter 工程缺少 P15 核心文件：$rel" >&2
    fail=1
  elif [ ! -f "$base" ]; then
    echo "ERROR: 缺少 P15 基线文件：tool/core-baseline-p15/$(basename "$rel")" >&2
    fail=1
  elif ! cmp -s "$base" "$b"; then
    echo "DIFF（P15 通知呈现层与 P15 基线不一致）：$rel" >&2
    diff -u "$base" "$b" >&2 || true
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

echo "check_core_unchanged: OK（${#FILES[@]} 个 CORE 文件；P16 的动态岛数字口径/更新可靠性文件与 P16 基线一致，P15 的任务进度/消费双币种/会话时间文件与 P15 基线一致，P13 的 AutoTasks.kt 与 P13 基线一致，P12 的 6 个实时更新/停止同步文件与 P12 基线一致，P11 的 IlifeApi 与 P11 基线一致，F5 剩余通知文件与 F5 基线一致，AppUpdates.kt 与 F9 基线一致，其余归一化后与 legacy 一致）"
