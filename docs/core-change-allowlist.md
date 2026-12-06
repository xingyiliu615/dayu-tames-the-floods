# CORE 修改白名单

> 规则见 AGENTS.md 阶段二 B。`check_core_unchanged.sh` 对清单内文件只放宽已登记的差异，未登记的改动一律失败。
>
> **R1（2026-12-03）**：Flutter 副本包名由 `com.water.widget` 改为 `com.dayu.zhishui`；比较前统一归一化回旧包名（见脚本 `normalize`）。品牌串（User-Agent）与占位更新源只涉及 `IlifeApi.java`、`AppUpdates.kt` 两处，均已登记并对应用 sed 归一化。
>
> **F5（2026-12-03）**：通知呈现层改写 4 个 CORE 文件（用户确认「只改样式/渠道/字段」并要求通知内真停止）。`check_core_unchanged.sh` 对这 4 个文件改为与 `flutter_app/tool/core-baseline-f5/` 的 F5 基线逐字节比较：F5 之前的 legacy 差异不再重复校验，F5 之后任何改动仍会失败。
>
> **F9（2026-12-04）**：应用内更新链路重建，仅 `AppUpdates.kt` 一个 CORE 文件被改写（双源检查、语义化版本、ETag、固定资产命名、四个纯函数）。`check_core_unchanged.sh` 改为与 `flutter_app/tool/core-baseline-f9/AppUpdates.kt` 逐字节比较。`AppUpdateViewModel.kt` 只存在于 `legacy/`，Flutter 工程没有该文件，因此不在本清单。
>
> **P11（2026-12-04）**：设备停止后状态不同步的修复需要 CORE 支持服务端时间与积分明细通道；仅 `IlifeApi.java`、`WaterService.java` 两个文件改动，`check_core_unchanged.sh` 改为与 `flutter_app/tool/core-baseline-p11/` 逐字节比较。
>
> **P12（2026-12-05）**：实时更新（动态岛）内容/生命周期、物理停止同步、结算金额与每日积分完成度需要改 6 个 CORE/通知文件；经用户明确授权，`check_core_unchanged.sh` 改为与 `flutter_app/tool/core-baseline-p12/` 逐字节比较。P12 只改通知/服务编排与纯解析，不改登录、签名、网络域名、存储键名。
>
> **P13（2026-12-05）**：自动任务入口前置拦截需要改 `AutoTasks.kt`，并新增共享只读检查 `TaskDailyInspector.kt`；经用户明确授权，`AutoTasks.kt` 改为与 `flutter_app/tool/core-baseline-p13/` 逐字节比较。新文件不属于 legacy 的 34 个 CORE 文件，但属于核心逻辑，登记在本表。
>
> **P15（2026-12-06）**：用户明确授权「全部 CORE」，用于修复任务领取 5 分后停止/接近 200 分停止、接水完成通知双币种、以及物理停止后的本机监测清理。`TaskForegroundService.kt`、`TaskMissionPlanner.kt`、`WaterConsumptionParser.kt`、`WaterControlState.kt` 改为与 `tool/core-baseline-p15/` 逐字节比较；`WaterNotificationTextFormatter.kt` 为新通知呈现层，加入 `P15_NEW_FILES` 校验。未改登录、签名、网络域名、存储键名。
>
> **P16（2026-12-06）**：动态岛收起/展开数字口径不一致，需要统一为“今日已增”；同时删除通知进度里已废弃的 `earnedPoints` 字段（只影响通知展示，不参与计分）。`TaskNotificationTextFormatter.kt`、`TaskForegroundService.kt` 改为与 `tool/core-baseline-p16/` 逐字节比较。未改任务调度、限流、登录、签名、网络域名与存储键名。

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
| `java/com/water/widget/AppNotifications.java` | 全文（256 行） | F5：通知渠道不变，构建方式改为 NotificationCompat；接水通知增加设备名/计时器/待结算金额/「停止」动作、ProgressStyle 与置顶请求、锁屏公开版本；任务结果通知补公开版本 | 2026-12-03 | F5 |
| `java/com/water/widget/WaterService.java` | 35、107-118、121-124、192-200、377-440、572-605 | F5：新增 `ACTION_STOP_DEVICE` 分支复用既有停止逻辑；通知阶段改为枚举（启动/接水/停止中/查询）；Session 增加 deviceName 与 notificationStage；不新增轮询、不改编排与计费 | 2026-12-03 | F5 |
| `kotlin/com/water/widget/TaskForegroundService.kt` | 第 640-641 行 | F5：通知构建移交给 `TaskNotifications`（呈现层），服务触发/调度/计分逻辑未改 | 2026-12-03 | F5 |
| `kotlin/com/water/widget/TaskNotificationTextFormatter.kt` | 全文（138 行） | F5：新增短文本/公开版本字段；标题改为「今日任务」；补第 x/共 y 进度；账号标签脱敏（不出现完整手机号） | 2026-12-03 | F5 |
| `kotlin/com/water/widget/AppUpdates.kt` | 全文（原 100 行 → F9 版） | F9：更新源改为 `xingyiliu615/dayu-tames-the-floods` 与 `liu-xingyi-starrr/dayu-tames-the-floods`；语义化版本、预发布忽略、双源取高版本、8 秒超时、ETag 缓存；固定资产名 `<slug>-<version>-arm64-v8a.apk` 与 `.sha256`；新增主机白名单/哈希/APK 身份校验纯函数。宿主下载/安装与事件流在 bridge 新增文件，不在 CORE。 | 2026-12-04 | F9 |
| `java/com/water/widget/IlifeApi.java` | 新增 `serverNowMillis()`；`scoreLstWithToken` 增加 `useApp` 重载；原单参方法委托旧通道 | P11：账单时间窗用服务端 HTTP Date 偏移，避免手机时钟偏差导致物理停止后漏单；积分明细按 token 通道发请求（上游 issue #35） | 2026-12-04 | P11 |
| `java/com/water/widget/WaterService.java` | `beginDeviceStart` 的 `monitoringStartedAt`；`readScores` 的通道参数 | P11：用服务端时间计算本次账单起点；积分明细与 appToken/1,5 token 的通道保持一致 | 2026-12-04 | P11 |
| `java/com/water/widget/WaterService.java` | 常量区；`beginQueryAfterManualStop`/`scheduleExpiry`/`markDeviceStopped`；账单/积分轮询与 `finishConsumption`；`onDestroy` | P12：物理停止后 4–10 秒内切“结算中”；待结算账单先于终态被发现；结算金额回写同一通知并保留 20 秒；不再出现“永久接水中” | 2026-12-05 | P12 |
| `kotlin/com/water/widget/WaterConsumptionParser.kt` | `candidateIds`/`pendingIds`/`isWaterBill`/`latestSince` | P12：待结算账单识别；设备 ID 明确匹配时接受非 6 的 cata；时间窗容差 60 秒，避免服务端时钟偏差漏单 | 2026-12-05 | P12 |
| `java/com/water/widget/AppNotifications.java` | `waterProgress` 样式/动作/置顶；新增 `waterSettled` | P12：去掉无意义的不确定进度条；接水用计时器；结算通知显示最终金额并短暂保持实时更新 | 2026-12-05 | P12 |
| `kotlin/com/water/widget/TaskForegroundService.kt` | 进度字段、每日积分累计、完成态通知、跳过未开通账号、8 秒收尾 | P12：任务岛显示积分/任务进度而非 1/1；完成岛 8 秒后消失；全部领完不再重复执行 | 2026-12-05 | P12 |
| `kotlin/com/water/widget/TaskNotificationTextFormatter.kt` | 全文 | P12：短芯片改为积分/项数进度；去掉账号序号 1/1；完成态显示“今日积分已领取完成”；≤6 字符 | 2026-12-05 | P12 |
| `kotlin/com/water/widget/TaskMissionPlanner.kt` | `TaskDailyPoints`/`dailyPoints`/`isExecutable` | P12：按任务 score×limit + 当日签到分计算今日总分/已领取/完成度 | 2026-12-05 | P12 |
| `kotlin/com/water/widget/AutoTasks.kt` | `AutoTaskReceiver` + `AutoTaskPlan`/`decideAutoTaskPlan` | P13：自动任务触发前检查未开通/今日已领完；整批无需运行时不再启动任务服务；未知不拦截 | 2026-12-05 | P13 |
| `TaskDailyInspector.kt`（新增，无 legacy 对应文件） | 全文 | P13：任务页 bridge 与自动任务入口共享的只读 mission+acc-score 检查；6 秒超时、失败不误拦截 | 2026-12-05 | P13 |
| `kotlin/com/water/widget/TaskForegroundService.kt` | `loadAndRunAccountTasks` 的进度源；`loadPlatformTaskData` 追加 acc-score；`MAX_RUN_MILLIS` | P15：任务领取 5 分后停止的根因是 service 把 mission-lst 内嵌 limits 当已完成次数；改用独立 acc-score，失败回退；单轮上限从 1h 放宽到 2h | 2026-12-06 | P15 |
| `kotlin/com/water/widget/TaskMissionPlanner.kt` | `completedFromScore`/`resolveCompleted`；`buildWork` 默认上限；`MAX_DAILY_ITEMS`/`MAX_WORK_ITEMS` | P15：统一任务页与 service 的进度口径；单轮最多 500 项，避免接近 200 分时被 30 项上限截断 | 2026-12-06 | P15 |
| `kotlin/com/water/widget/WaterConsumptionParser.kt` | `WaterConsumption` 的积分/金额拆分与文案；`WaterBillParser.latestSince` | P15：接水完成通知按「积分数量 / 支付宝金额 / 两者」展示，不再把积分折算成 ¥ | 2026-12-06 | P15 |
| `kotlin/com/water/widget/WaterControlState.kt` | `WaterControlSession.startedAtMillis`、`begin` 重载 | P15：应用回前台只读核对本次会话开始后的完成账单，供 bridge `reconcileWaterSession` 使用 | 2026-12-06 | P15 |
| `WaterNotificationTextFormatter.kt`（新增，无 legacy 对应文件） | `settled`、`chipText` | P15：结算通知/动态岛使用双币种文案，芯片 ≤6 字符（混合支付显示「已结算」） | 2026-12-06 | P15 |
| `kotlin/com/water/widget/TaskNotificationTextFormatter.kt` | `TaskNotificationProgress`、`format`、`runningTitle`、`runningChip`、`completed`、`partial` | P16：收起态与展开态统一显示“今日已增 N 分”（含运行前已领取），不再一边显示今日进度、一边显示本次核验；删除已废弃的 `earnedPoints` | 2026-12-06 | P16 |
| `kotlin/com/water/widget/TaskForegroundService.kt` | `verifyAccountIncrease` 与 `runMissionItems` 的 `runProgress.copy` | P16：只删除不再参与通知展示的 `earnedPoints` 赋值；任务调度、计分、限流不变 | 2026-12-06 | P16 |
