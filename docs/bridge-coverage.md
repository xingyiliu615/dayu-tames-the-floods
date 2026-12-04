# bridge 覆盖清单（会话 2 产物）

> 逐行对应 `docs/bridge-inventory.md` 的 B-001~B-032。状态只有「已实现」与「不需要」（附理由），无「未实现」。
> 通道方法列给出 Dart 调用入口（Pigeon 生成的 `XxxApi` 客户端）；Kotlin 适配类在 `com.dayu.zhishui.bridge` 包。
> 事件流类在 `com.dayu.zhishui.bridge.pigeon`（由 Pigeon 从单一 `@EventChannelApi` 类 `BridgeEventStream` 生成）。

## 1. 覆盖总表

| 编号 | 通道方法 | Kotlin 适配类 | 状态 | 说明 / 不需要理由 |
|---|---|---|---|---|
| B-001 | `LoginApi.loadCaptcha(phone)` | `LoginApiImpl` | 已实现 | 返回验证码图片字节（`Uint8List`）+ captchaKey；手机号非法抛 `INVALID_INPUT`。Bitmap 解码校验随界面移到 Dart。 |
| B-002 | `LoginApi.sendSms(phone, graphCode, captchaKey)` | `LoginApiImpl` | 已实现 | 走 App 通道（asApp=true）；失败文案逐字搬运。 |
| B-003 | `LoginApi.login(phone, smsCode, platform)` | `LoginApiImpl` | 已实现 | 写入 `AccountStore`，后台补全 uid；成功文案按入口（app/alipay）逐字搬运。 |
| B-004 | `LoginApi.inspectToken(token, expectedPhone)` | `LoginApiImpl` | 已实现（只读探测，无 UI 入口） | `probeToken` + `TokenImportResolver.inspect` 只读探测；原 Compose UI 无导入入口（只有「复制登录信息」），会话 5 决定不新增导入 UI，会话 9 删除 debug Playground 后该通道没有页面调用入口，保留给后续「导入登录信息」需求（D29）。 |
| B-005 | `AccountApi.listAccounts / setCurrentAccount / checkLoginStatus / deleteAccount / copyTokenToClipboard` | `AccountApiImpl` | 已实现 | 登录状态、切换/删除、敏感凭据复制均在 Kotlin 侧（token 不进 DTO）。 |
| B-006 | `AccountApi.dashboardSummary()` | `AccountApiImpl` | 已实现 | 复用 `DashboardUiStateFactory.from` 聚合积分/钱包/用量/登录态；手机号脱敏。 |
| B-007 | `DeviceApi.syncFavoriteDevices()` | `DeviceApiImpl` | 已实现 | `masterWithToken` + 收藏设备合并；返回脱敏设备列表。 |
| B-008 | `DeviceApi.addDevice(raw)` | `DeviceApiImpl` | 已实现 | `DeviceIdParser.normalize` + `AccountStore.updateCurrent`。 |
| B-009 | `DeviceApi.editDeviceAlias(deviceId, alias)` | `DeviceApiImpl` | 已实现 | `setDeviceAlias` + 保存。 |
| B-010 | `DeviceApi.removeDevice(deviceId)` | `DeviceApiImpl` | 已实现 | 本地移除 + `deviceFavorite(remove=true)`；接水中拦截；服务器失败文案逐字搬运。 |
| B-011 | `DeviceApi.selectControlCenterDevice(deviceId)` | `DeviceApiImpl` | 已实现 | `selectDevice` + 保存；已是默认抛 `INVALID_INPUT`。 |
| B-012 | `DeviceApi.startDevice(deviceId)` | `DeviceApiImpl` | 已实现 | `WaterService.start`（主线程）；前置校验与失败文案逐字搬运。 |
| B-013 | `DeviceApi.stopDevice(deviceId)` | `DeviceApiImpl` | 已实现 | `devEndWithToken` + `queryAfterManualStop`；返回错误文案（成功为空串）。 |
| B-014 | `ScanApi.scanDevice()` | `ScanApiImpl` | 已实现 | Quickie 扫码（主线程 ActivityResult）+ `DeviceIdParser.normalize`；相机权限与失败文案逐字搬运。 |
| B-015 | `WalletApi.loadWallets()` | `WalletApiImpl` | 已实现 | `walletOwnerWithToken` + `parseWallets`；余额金额以字符串（沿用 `%.2f` 元）返回。 |
| B-016 | `WalletApi.loadRechargeProducts(endpointId)` | `WalletApiImpl` | 已实现 | `rechargeProductsWithToken` + `parseProducts`；价格字符串。 |
| B-017 | `WalletApi.startRecharge(endpointId, ownerId, productId)` | `WalletApiImpl` | 已实现 | 建单→预支付→`PayTask.payV2`（Kotlin 侧）→订单核对，Dart 只拿 `AlipayResultData`。 |
| B-018 | `WalletApi.checkRecharge(orderId)` | `WalletApiImpl` | 已实现 | `exchangeBillWithToken` + `rechargeStatus`；状态文案逐字搬运。 |
| B-019 | `WalletApi.loadAvailableScore / exchangeScore(endpointId, score)` | `WalletApiImpl` | 已实现 | 兑换 + 账单核对；份数/积分校验与文案逐字搬运。 |
| B-020 | `TaskApi.isRiskConfirmed / confirmRisk` | `TaskApiImpl` | 已实现 | `TaskRiskConsent` 读写。 |
| B-021 | `TaskApi.startTasks()` | `TaskApiImpl` | 已实现 | `TaskForegroundService.start`（主线程）；各 `StartResult` 文案逐字搬运。 |
| B-022 | `TaskApi.currentTaskRun()` + `TaskRunStream`（事件流） | `TaskApiImpl` / `EventStreams` | 已实现 | 执行/通知链路留在核心 `TaskForegroundService` 不变；Dart 经快照与事件流订阅进度（日志手机号脱敏）。 |
| B-023 | `StatsApi.refreshRecentWaterBills()` | `StatsApiImpl` | 已实现 | 近期账单逐笔补全到 `UsageHistoryStore`；同步文案逐字搬运。 |
| B-024 | `StatsApi.loadBills(accountId, page)` | `StatsApiImpl` | 已实现 | `billListWithToken` 翻页 + `WaterBillUiStateFactory.records` 过滤。 |
| B-025 | `StatsApi.loadBillPayment(accountId, billId)` | `StatsApiImpl` | 已实现 | `exchangeBillWithToken` + `WaterBillUiStateFactory.payment`。 |
| B-026 | `SettingsApi.readWaterUsageSettings / saveWaterUsageSettings` | `SettingsApiImpl` | 已实现 | `WaterUsageSettings` 读写 + 比例校验（文案逐字搬运）。 |
| B-027 | `UpdateApi.checkUpdate()` | `UpdateApiImpl` | 已实现 | 双源检查（GitHub/Gitee），返回版本、更新说明、发布页与应用内下载/校验 URL；版本比较与资产名校验在 Kotlin。 |
| B-028 | `UpdateApi.readUpdatePolicy / setUpdatePolicy` | `UpdateApiImpl` | 已实现 | `app_updates` 的 `policy` 读写。 |
| B-029 | `SettingsApi.readAppearanceSettings / setThemeMode / setDynamicColor` | `SettingsApiImpl` | 已实现（当前 UI 不调用） | 读写核心 `ThemeSettings`；会话 3 起 Flutter 主题用独立键 `flutter.theme.*`（D14），旧的 `appearance_settings` 键保持不动、新 UI 不读取；通道保留用于读取旧值/未来迁移，不是死代码清理对象。 |
| B-030 | — | 不需要 | 桌面小部件 `WaterWidgetProvider` 直接调 `WaterService.start`，属原生组件，逻辑不变；Flutter 不参与。会话 8：未配置时点击改为「带路由参数打开 MainActivity」（`NativeRoutes`），样式经资源对齐新主题。 |
| B-031 | — | 不需要 | 快捷设置磁贴 `WaterTileService` 原生触发，逻辑不变；Flutter 不参与。会话 8：未配置时 `openConfig` 与通知点击同样改为打开 MainActivity + 路由参数。 |
| B-032 | `SettingsApi.readAutoTaskSettings / setAutoTaskEnabled / setAutoTaskTime` | `SettingsApiImpl` | 已实现（自动任务部分） | 共享状态键名由核心持有；`auto_tasks` 经 SettingsApi 暴露；其余键名经各 API 暴露；Intent 为原生组件内部。 |

## 1.1 会话 5 新增通道方法

| 编号 | 通道方法 | Kotlin 适配类 | 状态 | 说明 / 理由 |
|---|---|---|---|---|
| B-033 | `UpdateApi.checkUpdateIfDue()` | `UpdateApiImpl` | 已实现 | 把原 `AppUpdateViewModel.checkAutomatically` 的「策略是否到期」判断留在 Kotlin（`AutoUpdateCheck.isDue`）；到期才发起检查，结果同时写入 `UpdateStatusBus`；未到期返回 `checked=false`，不产生网络请求（D32）。 |
| B-034 | `UpdateApi.appVersion()` | `UpdateApiImpl` | 已实现 | 返回 `BuildConfig.VERSION_NAME`，供「我的 → 应用更新」与「关于」显示，避免在 Dart 复制版本号。 |
| B-035 | `UpdateApi.openExternalUrl(url)` | `UpdateApiImpl` | 已实现 | 用系统浏览器打开 http(s) 链接（`// moved from ConfigActivity.kt:151-157`）；更新页「打开发布页」、关于页「上游项目 / 问题与权利方联系」使用；非 http(s) 抛 `INVALID_INPUT`。 |

## 1.2 会话 6 新增/扩展的任务通道

| 编号 | 通道方法 | Kotlin 适配类 | 状态 | 说明 / 理由 |
|---|---|---|---|---|
| B-036 | `TaskApi.taskOverview()` | `TaskApiImpl` | 已实现 | 复用核心 `TaskUiStateFactory.from` 计算总账号数、可运行账号数、双通道账号数、`canRun` 与摘要；Dart 不自行判断登录状态，也不计算积分。 |
| B-037 | `TaskRunSnapshot.records`（`TaskRunRecord`） | `TaskApiImpl` + `TaskRunTimeline` | 已实现 | 把核心 `TaskRunState.logs` 结构化为「脱敏账号 / 时间 / 结果 / 已核验积分」：账号分组复用 `TaskLogFormatter.groupByAccount`，失败判定复用 `isFailure`，已核验积分只从核心日志读取、不重新计算；时间由 bridge 记录日志首次出现的时刻，只在进程内保留（日志清空即清空），不落盘。 |

## 1.3 会话 7 新增/扩展的二级页通道

| 编号 | 通道方法 | Kotlin 适配类 | 状态 | 说明 / 理由 |
|---|---|---|---|---|
| B-038 | `DeviceApi.inspectDevice(rawDeviceId)` | `DeviceApiImpl` | 已实现 | 只读检查：`DeviceIdParser.normalize` + `AccountStore.rememberedDevices` 重复判断；返回归一化设备号/是否有效/是否重复/错误文案。Dart 不复制任何解析规则。 |
| B-039 | `ScanApi.openAppSettings()` + `ScanResult.permissionDenied` | `ScanApiImpl` | 已实现 | 相机权限被拒（含永久拒绝）时页面给出「去系统设置 / 重试 / 手动输入」；设置页用原生 `ACTION_APPLICATION_DETAILS_SETTINGS` 打开，不新增权限。 |
| B-040 | `WalletApi.loadExchangeOptions()` / `WalletApi.exchangeQuote(unitScore, quantity, availableScore)` | `WalletApiImpl` | 已实现 | 兑换档位复用 `ScoreExchangeParser.amounts`，最大份数按 `totalScore` 同一规则；报价复用核心规则、金额用 Kotlin `money()` 格式化。Dart 只展示与提交最终积分。 |
| B-041 | `AlipayResultData.orderId` / `WalletApi.checkRecharge` → `RechargeCheckResult` | `WalletApiImpl` | 已实现 | 充值返回订单号供「查询本次充值结果」；支付返回但核对失败时返回 PROCESSING + 订单号（与原 `WalletActivity` 保留 pending 订单一致），Dart 持久化待核对订单；查询状态映射 3/4/9/其它。 |
| B-042 | `ScoreApi.loadScoreOverview()` + `ScoreAccountOverview`/`ScoreLogEntry` | `ScoreApiImpl`（新增） | 已实现 | 逐账号复用 `ScoreUiStateFactory` + `IlifeApi`（与 `ScoreActivity` 同一链路）；账号名用别名或脱敏手机号，accountId 用 SHA-256，日志原样映射。 |
| B-043 | `BillRecord.waterText` / `BillRecord.parts` | `StatsApiImpl` | 已实现 | 金额/水量/明细拆分由 Kotlin 计算：`WaterBillUiStateFactory.payment` + `WaterEstimate.waterText`；Dart 不重新估算。 |
| B-044 | `AccountSummary.hasAppToken` | `AccountApiImpl` | 已实现 | 供钱包空态与消费记录账号筛选，避免 Dart 用状态文案猜测是否有用水凭据。 |

## 1.4 会话 8 新增的原生入口通道

| 编号 | 通道方法 | Kotlin 适配类 | 状态 | 说明 / 理由 |
|---|---|---|---|---|
| B-045 | `com.dayu.zhishui/native_entry`：Dart `takeInitialEntry`；原生 `open` | `MainActivity` + `NativeRoutes` + `lib/app/native_entry_source.dart` | 已实现 | 通知/磁贴/小部件点击的 Intent 目标由已删除的 Compose `ConfigActivity` 改为 `MainActivity`，只带 `EXTRA_ROUTE`（当前仅 `home`）与恢复标记；冷启动由 Flutter 主动取走、热启动由 `onNewIntent` 推送。页面映射、未知路由兜底首页、回根页与「出水失败」提示都在 Dart（文案逐字沿用 `ConfigActivity.kt:136`）。 |
| B-046 | （无 Dart 方法）`WidgetRefresh.request(context)` | `WidgetRefresh`（bridge 新增） | 已实现 | 设备新增/删除/设为默认成功后发送标准 `APPWIDGET_UPDATE` 广播，恢复原 `ConfigActivity.updateWidgets()` 的刷新时机；小部件触发条件、文案与数据来源不变（D49）。 |

## 1.5 会话 9 新增/补齐的原生能力

| 编号 | 通道方法 | Kotlin 适配类 | 状态 | 说明 / 理由 |
|---|---|---|---|---|
| B-047 | `SettingsApi.openExactAlarmSettings()` / `openBatteryOptimizationSettings()` | `SettingsApiImpl` | 已实现 | 补回原 `AutoTaskSettings.kt:79-89` 的「允许定时执行」「忽略电池优化」系统设置入口；用 `ACTION_REQUEST_SCHEDULE_EXACT_ALARM` / `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`，不新增权限。 |
| B-048 | （无 Dart 方法）通知运行时权限 | `BridgePermissions`（bridge 新增） | 已实现 | 对应 `ConfigActivity.kt:55-62,116,193-204`：启动设备/任务成功（STARTED 或 ALREADY_RUNNING）后、开启自动任务时申请 `POST_NOTIFICATIONS`；拒绝时 Toast 原文「未开启通知权限，功能仍会运行，但通知栏不会显示进度」。 |
| B-049 | （无 Dart 方法）自动任务调度 | `SettingsApiImpl.setAutoTaskEnabled/setAutoTaskTime` | 已实现 | 沿用核心 `AutoTasks.setEnabled/setTime`（内部 cancel + `setExactAndAllowWhileIdle`）；Dart 不复制调度规则。 |

会话 9 同时删除 debug Playground / 组件画廊，`inspectToken` 与外观读写通道因此没有页面调用入口（B-004/B-029 已注明），但契约与 Kotlin 实现保留。

## 2. 事件流

| 事件流 | 通道方法 | Kotlin 类 | 数据源 | 脱敏 |
|---|---|---|---|---|
| 设备运行状态 | `BridgeEventStream.watchDeviceState` | `DeviceStateStreamHandler` | `WaterControlState.state` | 仅 deviceId/starting/active，不含 accountKey |
| 任务进度与结果 | `BridgeEventStream.watchTaskRun` | `TaskRunStreamHandler` | `TaskRunRepository.state` + `TaskRunTimeline` | 日志与通道账号标签手机号脱敏；`records` 只带脱敏账号、时间与核心给出的已核验积分 |
| 登录状态变化 | `BridgeEventStream.watchLoginStatus` | `LoginStatusStreamHandler` | `LoginStatusStore.changes` | 仅 accountId + 枚举，不含手机号 |
| 应用更新结果 | `BridgeEventStream.watchUpdateStatus` | `UpdateStatusStreamHandler` | `UpdateStatusBus`（checkUpdate 发出） | 无敏感信息 |

会话 5 补充：`UpdateStatusBus` 使用 `replay=1`，自动检查早于「我的」页创建时，后订阅的界面仍能读到最近一次结果；Dart 侧用 `LoginStatusRepository` 封装 `watchLoginStatus`（账号页据此去抖刷新账号列表）。

## 3. 稳定错误码

桥接层所有错误经 `FlutterError` 抛给 Pigeon，转成 `PlatformException(code, message)`。code 与 Dart `AppErrorCode` 对应：

| code | Dart AppErrorCode | 触发示例 |
|---|---|---|
| `NETWORK` | network | 网络/解析失败（json==null） |
| `AUTH_EXPIRED` | authExpired | 服务端 `code==-99` / `TokenValidity.EXPIRED` |
| `RISK_CONSENT_REQUIRED` | riskConsentRequired | 会话 6：任务页收到该码时重新弹出风险提示并禁止运行（核心目前用 `TaskStartResult.RISK_NOT_CONFIRMED` 表达，Dart 两条路径都覆盖） |
| `RATE_LIMITED` | rateLimited | 会话 6：任务页展示通道原文案并说明「官方频率限制由核心按固定间隔重试/跳过，不会提高频率」；当前核心的限流表现为等待/跳过日志，通道码为预留 |
| `INVALID_INPUT` | invalidInput | 校验失败（手机号非法、设备号无效等） |
| `UNKNOWN` | unknown | 其它业务失败（code!=0 等） |

## 4. BOUNDARY 纯逻辑文件的去向

| 原文件 | 去向 |
|---|---|
| `ui/LoginUiState.kt` | `bridge/LoginUiState.kt`（逐字复制，仅改包名） |
| `ui/ScoreUiState.kt` | `bridge/ScoreUiState.kt`（逐字复制，仅改包名） |
| `ui/TaskUiState.kt` | `bridge/TaskUiState.kt`（逐字复制，仅改包名） |
| `ui/WaterBillUiState.kt` | `bridge/WaterBillUiState.kt`（逐字复制，仅改包名） |
| `ui/DashboardUiState.kt` | 已在 flutter_app（CORE 依赖，会话 1 复制） |
| `AppUpdateViewModel.kt` | `bridge/UpdateApiImpl.kt`（setPolicy/check 逻辑逐字搬运，去掉 ViewModel 外壳） |

其余 BOUNDARY Activity 里的业务逻辑（ConfigActivity/LoginActivity/AccountsActivity/DeviceAddActivity/WalletActivity/ScoreActivity/DashboardViewModel）已逐条搬运到对应的 `XxxApiImpl`，并在代码内注释来源文件与行号。

## 5. 需要真机验证的项

见 PROGRESS.md 本会话「你需要手动验证的清单」。
