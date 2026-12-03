# CORE 修改白名单

> 规则见 AGENTS.md 阶段二 B。`check_core_unchanged.sh` 对清单内文件只放宽已登记的差异，未登记的改动一律失败。
>
> **R1（2026-12-03）**：Flutter 副本包名由 `com.water.widget` 改为 `com.dayu.zhishui`；比较前统一归一化回旧包名（见脚本 `normalize`）。品牌串（User-Agent）与占位更新源只涉及 `IlifeApi.java`、`AppUpdates.kt` 两处，均已登记并对应用 sed 归一化。

| 文件（相对 `legacy/src/main`） | 行范围 | 原因 | 日期 | 会话 |
|---|---|---|---|---|
| `java/com/water/widget/Account.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/AccountStore.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/AppNotifications.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/IlifeApi.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/Signer.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/WaterApi.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/WaterService.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/WaterTileService.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/WaterWidgetProvider.java` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/AccountExecutionPlanner.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/AppUpdates.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/AutoTasks.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/AutoTaskSchedule.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/DailySignInPlanner.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/DeviceIdParser.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/LoginStatusStore.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TaskExecutionCoordinator.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TaskForegroundService.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TaskMissionPlanner.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TaskNotificationTextFormatter.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TaskRiskConsent.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TaskRunRepository.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/ThemeSettings.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TokenImportResolver.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TokenTaskRateLimiter.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/TokenValidity.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/WalletModels.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/WaterConsumptionParser.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/WaterControlState.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/WaterEstimate.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/WaterUsageSettings.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/ui/DashboardUiState.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/ui/TaskLogFormatter.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/ui/UsageHistoryStore.kt` | package/import/全限定类名/Intent action 字面量 | R1 包名机械替换（不改类名、方法名、变量名与逻辑） | 2026-12-03 | R1 |
| `java/com/water/widget/IlifeApi.java` | 第 31 行 `UA` 常量 | R1 品牌串：`WaterWidget/<版本>` → `DayuZhishui/<版本>`（仅请求头值，协议串 `Android_ilife798_3.1.9` 保留） | 2026-12-03 | R1 |
| `kotlin/com/water/widget/AppUpdates.kt` | 第 8-9、43、60、86 行 | R1 品牌串/更新源：`PROJECT_URL`、`LATEST_RELEASE_API` 指向占位仓库 `dayu-zhishui/dayu-zhishui`（F9 校正）；APK 资产名前缀与 UA 改为 `DayuZhishui` | 2026-12-03 | R1 |
