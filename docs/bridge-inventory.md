# bridge 通道清单（F0 审计）

> **来源**：契约 `flutter_app/pigeons/bridge_api.dart`（Pigeon 30.0.4，见 `flutter_app/pubspec.yaml:48`）；Kotlin 适配层 `flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/bridge/`（下文简写为 `bridge/`）；Dart 调用层 `flutter_app/lib/data/`（`repositories/**`、`providers.dart`、`app_error.dart`、`result.dart`）与页面 `flutter_app/lib/features/**`、`flutter_app/lib/app/**`。
>
> **编号规则**：严格按 `bridge_api.dart` 的声明顺序，每个 `@HostApi` 方法或 `@EventChannelApi` 事件流一条，从 B-001 起连续编号。共 **57 个 HostApi 方法**（10 个 `@HostApi` 类：Login 4、Account 6、Device 9、Scan 2、Wallet 8、Score 1、Task 6、Stats 3、Settings 12、Update 6）**+ 4 个事件流 = 61 条**。P14/P15 新增的 `TaskApi.clearTaskRunHistory()`、`DeviceApi.reconcileWaterSession()`、`SettingsApi.requestNotificationPermission()/openNotificationSettings()` 按时间追加为 B-058~B-061，不重排既有编号。
>
> **与旧 B 编号的关系**：旧 `docs/bridge-coverage.md` 的 B-001~B-049 按「UI 动作」聚合编号（一个动作可能覆盖多个通道方法）；本文改为「每个通道方法一个编号」，旧编号不再作为契约索引。旧 B-001~B-032 整体被本文取代；旧 B-033~B-049 的逐条对照见附录。
>
> **路径约定**：核心代码位于 `flutter_app/android/app/src/main/java/com/dayu/zhishui/`（Java：`IlifeApi`/`AccountStore`/`WaterService` 等）与 `flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/`（Kotlin：`TaskForegroundService`/`TaskRunRepository`/`TokenValidity` 等），`ui/*` 指 `.../src/main/kotlin/com/dayu/zhishui/ui/`。行号均为当前工作区实测值。
>
> **可读性说明**：主表按 API 类拆成子表，列定义完全一致，编号连续。

---

## 2. 主表（57 条）

列含义：`Dart 调用方` 为页面/provider 文件与调用链；`Kotlin 适配类.方法` 为 override 声明处；`核心类.方法` 仅列实际调用；`线程模型` 指 Kotlin 侧；`错误码` 为该通道抛出的 `BridgeError` code，正常路径写「—」。

### 2.1 LoginApi（B-001~B-004）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-001 | `loadCaptcha(String phone) → Captcha` | `lib/features/login/login_controller.dart:92` `LoginController.loadCaptcha()` → `LoginRepository.loadCaptcha()` → `LoginApi.loadCaptcha` | `LoginApiImpl.loadCaptcha`（`LoginApiImpl.kt:21`） | `IlifeApi.newCaptchaKey()`、`IlifeApi.captcha(key, ImgCallback)` | `withContext(Dispatchers.IO)`；`IlifeApi.captcha` 内部 `new Thread`，回调在后台线程 resume 回 IO | `INVALID_INPUT`（手机号不匹配 `^1\d{10}$`）、`NETWORK`（bytes==null） |
| B-002 | `sendSms(String phone, String graphCode, String captchaKey) → void` | `lib/features/login/login_controller.dart:138` `LoginController.sendSms()` | `LoginApiImpl.sendSms`（`LoginApiImpl.kt:31`） | `IlifeApi.sendSms(phone, graphCode, captchaKey, true, cb)` | `withContext(IO)`；`IlifeApi` 每个请求自建 `new Thread` | `INVALID_INPUT`（手机号非法/图形码空）、`NETWORK`（json==null）、`UNKNOWN`（code!=0，message 含服务端 msg） |
| B-003 | `login(String phone, String smsCode, LoginPlatformEnum platform) → LoginResult` | `lib/features/login/login_controller.dart:177` `LoginController.login()` | `LoginApiImpl.login`（`LoginApiImpl.kt:42`） | `IlifeApi.login(..., true, cb)`、`AccountStore.get`、`AccountStore.addOrUpdate`、`IlifeApi.viewInfoWithToken`（后台补 uid）、`AccountStore.updateUid` | `withContext(IO)` 完成登录与写库；uid 补全在 `IlifeApi` 自建线程，不阻塞返回 | `INVALID_INPUT`（短信码空）、`NETWORK`（json==null）、`UNKNOWN`（code!=0 或无 token） |
| B-004 | `inspectToken(String token, String expectedPhone) → TokenInspection` | **无 UI 调用方（保留契约）**；仅契约测试 `flutter_app/test/data/repositories_contract_test.dart:85` | `LoginApiImpl.inspectToken`（`LoginApiImpl.kt:94`） | `IlifeApi.probeToken`、`TokenImportResolver.inspect` | `withContext(IO)`；`IlifeApi.probeToken` 内部 `new Thread`，回调 resume 回 IO | —（失败放在 `TokenInspection.valid/error`，不抛） |

### 2.2 AccountApi（B-005~B-010）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-005 | `listAccounts() → List<AccountSummary>` | `lib/features/home/home_controller.dart:103`、`lib/features/me/me_controller.dart:205`、`lib/features/consumption/consumption_controller.dart:50`、`lib/features/quota/wallet_controller.dart:65`（均经 `AccountRepository.listAccounts()`） | `AccountApiImpl.listAccounts`（`AccountApiImpl.kt:28`） | `AccountStore.getCurrent`、`AccountStore.list`、`LoginStatusStore.status`、`Account.rememberedDevices()`、`Account.deviceDisplayName()` | `withContext(IO)`；读 SharedPreferences/内存，无网络 | — |
| B-006 | `dashboardSummary() → DashboardSummary` | `lib/features/home/home_controller.dart:87` `HomeController._fetch()` → `AccountRepository.dashboardSummary()` | `AccountApiImpl.dashboardSummary`（`AccountApiImpl.kt:34`） | `WaterUsageSettings.read`、`DashboardUiStateFactory.from`、`IlifeApi.missionLstWithToken`、`IlifeApi.scoreLstWithToken`、`IlifeApi.walletOwnerWithToken`、`LoginStatusStore.record`、`TokenValidity.from`、`WalletResponseParser.dashboardBalance`、`UsageHistoryStore.mergeAndRead` | `withContext(IO)`；3 个 `awaitJson` 串行，各自在 `IlifeApi` 线程完成后 resume 回 IO | —（网络失败降级为「钱包刷新失败」等占位文案，不抛） |
| B-007 | `setCurrentAccount(String accountId) → void` | `lib/features/me/me_controller.dart:92` `MeController.switchAccount()` | `AccountApiImpl.setCurrentAccount`（`AccountApiImpl.kt:89`） | `accountById()`（内部 `AccountStore.list`）、`AccountStore.setCurrent` | `withContext(IO)` | `INVALID_INPUT`（accountId 不存在） |
| B-008 | `checkLoginStatus(String accountId) → void` | `lib/features/me/me_controller.dart:140`、`:250` 与 `lib/features/me/me_page.dart:237` | `AccountApiImpl.checkLoginStatus`（`AccountApiImpl.kt:95`） | `IlifeApi.accountStatWithToken`、`IlifeApi.missionLstWithToken`、`LoginStatusStore.record`、`TokenValidity.from` | `withContext(IO)`；用水/积分两路探测串行，各自 `IlifeApi` 线程 | —（账号不存在直接返回） |
| B-009 | `deleteAccount(String accountId) → void` | `lib/features/me/me_controller.dart:116`（`me_page.dart:268` 触发二次确认） | `AccountApiImpl.deleteAccount`（`AccountApiImpl.kt:114`） | `accountById()`、`AccountStore.remove` | `withContext(IO)` | —（账号不存在静默返回） |
| B-010 | `copyTokenToClipboard(String accountId, bool app) → void` | `lib/features/me/me_controller.dart:157` `MeController.copyToken()` | `AccountApiImpl.copyTokenToClipboard`（`AccountApiImpl.kt:120`） | `AccountStore.list`、系统 `ClipboardManager`/`ClipData`（token 不进入 DTO） | `withContext(IO)` 写系统剪贴板 | `INVALID_INPUT`（账号不存在/对应 token 为空）、`UNKNOWN`（无法访问剪贴板） |

### 2.3 DeviceApi（B-011~B-018、B-059）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-011 | `syncFavoriteDevices() → List<DeviceInfo>` | `lib/features/home/home_controller.dart:114`、`lib/features/device_add/add_device_controller.dart:40` | `DeviceApiImpl.syncFavoriteDevices`（`DeviceApiImpl.kt:25`） | `AccountStore.getCurrent`、`AccountStore.get`、`IlifeApi.masterWithToken`、`TokenValidity.expiredMessage`、`Account.rememberDevice`、`Account.selectDevice`、`AccountStore.addOrUpdateKeepingCurrent` | `withContext(IO)`；`IlifeApi.masterWithToken` 内部 `new Thread` | `INVALID_INPUT`（未登录）、`NETWORK`（json==null）、`AUTH_EXPIRED`（code==-99）、`UNKNOWN`（其它 code） |
| B-012 | `inspectDevice(String rawDeviceId) → DeviceInspection` | `lib/features/device_add/add_device_controller.dart:71`、`:129` | `DeviceApiImpl.inspectDevice`（`DeviceApiImpl.kt:67`） | `DeviceIdParser.normalize`、`AccountStore.getCurrent`、`Account.rememberedDevices()` | `withContext(IO)`；纯解析，无网络 | —（无效/未登录放在 `DeviceInspection.valid/error`） |
| B-013 | `addDevice(String rawDeviceId) → void` | `lib/features/device_add/add_device_controller.dart:153`、`lib/features/home/home_controller.dart:347`（撤销删除） | `DeviceApiImpl.addDevice`（`DeviceApiImpl.kt:79`） | `AccountStore.getCurrent`、`DeviceIdParser.normalize`、`Account.selectDevice`、`AccountStore.updateCurrent`、`WidgetRefresh.request` | `withContext(IO)` | `INVALID_INPUT`（未登录/设备号无效） |
| B-014 | `editDeviceAlias(String deviceId, String alias) → void` | `lib/features/home/home_controller.dart:276`、`:353` | `DeviceApiImpl.editDeviceAlias`（`DeviceApiImpl.kt:90`） | `AccountStore.getCurrent`、`Account.setDeviceAlias`、`AccountStore.updateCurrent` | `withContext(IO)` | —（账号或设备号为空时静默返回） |
| B-015 | `removeDevice(String deviceId) → String` | `lib/features/home/home_controller.dart:312` | `DeviceApiImpl.removeDevice`（`DeviceApiImpl.kt:98`） | `WaterControlState.state`、`Account.forgetDevice`、`AccountStore.updateCurrent`、`WidgetRefresh.request`、`IlifeApi.deviceFavorite(remove=true)` | `withContext(IO)`；服务器取消收藏在 `IlifeApi` 线程 | `INVALID_INPUT`（该设备正在接水）；成功/失败用返回字符串表达 |
| B-016 | `selectControlCenterDevice(String deviceId) → void` | `lib/features/home/home_controller.dart:249`、`:358` | `DeviceApiImpl.selectControlCenterDevice`（`DeviceApiImpl.kt:113`） | `AccountStore.getCurrent`、`Account.selectedDeviceId`、`Account.selectDevice`、`AccountStore.updateCurrent`、`WidgetRefresh.request` | `withContext(IO)` | `INVALID_INPUT`（已是默认设备） |
| B-017 | `startDevice(String deviceId) → DeviceStartResult` | `lib/features/home/home_controller.dart:206`（`home_page.dart:210` 触发） | `DeviceApiImpl.startDevice`（`DeviceApiImpl.kt:123`） | `AccountStore.getCurrent`、`Account.hasAppToken`、`WaterService.start(context, deviceId, INVALID_APPWIDGET_ID)`、`BridgePermissions.requestNotificationsIfNeeded` | Pigeon 回调用 `Dispatchers.Main`，方法未切 IO；`WaterService.start` 与权限申请显式 `withContext(Main)`；Service 内部 `mainHandler` 轮询 | —（FAILED/ALREADY_RUNNING 用 `DeviceStartResult.message`） |
| B-018 | `stopDevice(String deviceId) → String` | `lib/features/home/home_controller.dart:228`（`home_page.dart:218` 触发） | `DeviceApiImpl.stopDevice`（`DeviceApiImpl.kt:148`） | `WaterService.isStarting`、`WaterControlState.state`、`IlifeApi.devEndWithToken`、`WaterService.queryAfterManualStop` | `withContext(IO)`；`devEndWithToken` 在 `IlifeApi` 线程；停止后 `queryAfterManualStop` 切 `Dispatchers.Main` | `INVALID_INPUT`（未登录/设备号空/正在启动） |
| B-059 | `reconcileWaterSession() → bool` | `lib/features/home/home_controller.dart` `reconcileWaterSession()`（首页启动/回前台） | `DeviceApiImpl.reconcileWaterSession`（`DeviceApiImpl.kt`） | `WaterControlState.state`（含 startedAtMillis）、`AccountStore.getCurrent`、`IlifeApi.billListWithToken`、`WaterBillParser.candidateIds(status=3)`、`WaterService.ACTION_STOP_MONITORING` | `withContext(IO)`；账单只读；发现完成账单后发 STOP_MONITORING intent（不清除设备出水） | —（无会话/无 token/网络失败返回 false，不抛） |

### 2.4 ScanApi（B-019~B-020）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-019 | `scanDevice() → ScanResult` | `lib/features/device_add/add_device_controller.dart:97`（`add_device_page.dart` 扫码按钮触发） | `ScanApiImpl.scanDevice`（`ScanApiImpl.kt:85`） | Quickie `ScanCustomCode`（Activity Result）、`DeviceIdParser.normalize` | `suspendCancellableCoroutine`；`runOnUiThread` 内启动扫码/相机权限；结果在 ActivityResult 主线程回调 `resume` | —（失败/取消/权限拒绝都放 `ScanResult` 字段） |
| B-020 | `openAppSettings() → void` | `lib/features/device_add/add_device_controller.dart:114`（`add_device_page.dart:269` 权限引导） | `ScanApiImpl.openAppSettings`（`ScanApiImpl.kt:97`） | 系统 `Settings.ACTION_APPLICATION_DETAILS_SETTINGS`（无核心调用） | `withContext(Dispatchers.Main)` | —（`ActivityNotFoundException` 未捕获，Pigeon 以异常类名为 code → Dart 归为 `unknown`） |

### 2.5 WalletApi（B-021~B-028）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-021 | `loadWallets() → List<WalletInfo>` | `lib/features/quota/wallet_controller.dart:102`、`:346` | `WalletApiImpl.loadWallets`（`WalletApiImpl.kt:31`） | `AccountStore.getCurrent`、`IlifeApi.walletOwnerWithToken`、`WalletResponseParser.parseWallets`、`BridgeSupport.money()` | `withContext(IO)`；`IlifeApi` 线程 | `INVALID_INPUT`（无 appToken）、`NETWORK`（response==null）、`UNKNOWN`（解析异常） |
| B-022 | `loadRechargeProducts(String endpointId) → List<RechargeProductInfo>` | `lib/features/quota/wallet_controller.dart:187` | `WalletApiImpl.loadRechargeProducts`（`WalletApiImpl.kt:44`） | `IlifeApi.rechargeProductsWithToken`、`WalletResponseParser.parseProducts`、`money()` | `withContext(IO)`；`IlifeApi` 线程 | `INVALID_INPUT`、`NETWORK`、`UNKNOWN`（解析异常） |
| B-023 | `loadAvailableScore() → int` | **无 UI 调用方（保留契约）**；仅被 Kotlin `WalletApiImpl.loadExchangeOptions` 内部调用；契约测试 `repositories_contract_test.dart:257` | `WalletApiImpl.loadAvailableScore`（`WalletApiImpl.kt:67`） | `IlifeApi.accountScoreWithToken`、`ScoreExchangeParser.availableScore`、`TokenValidity.expiredMessage` | `withContext(IO)`；`IlifeApi` 线程 | `INVALID_INPUT`（无 appToken）、`AUTH_EXPIRED`（expiredMessage 非空）、`UNKNOWN`（积分解析失败） |
| B-024 | `loadExchangeOptions() → ExchangeOptions` | `lib/features/quota/wallet_controller.dart:105`、`:349` | `WalletApiImpl.loadExchangeOptions`（`WalletApiImpl.kt:83`） | `loadAvailableScore()`、`ScoreExchangeParser.amounts`、`money()` | `withContext(IO)`；内层 `loadAvailableScore` 再切 IO | 同 B-023 |
| B-025 | `exchangeQuote(int unitScore, int quantity, int availableScore) → ExchangeQuote` | `lib/features/quota/wallet_controller.dart:381` `WalletController.quote()` | `WalletApiImpl.exchangeQuote`（`WalletApiImpl.kt:98`） | `ScoreExchangeParser.totalScore`、`money()` | Pigeon 主线程（方法未切 IO，纯计算） | —（非法份数返回 `valid=false` + error 文案） |
| B-026 | `exchangeScore(String endpointId, int score) → ExchangeResult` | `lib/features/quota/wallet_controller.dart:405` `WalletController.exchange()` | `WalletApiImpl.exchangeScore`（`WalletApiImpl.kt:112`） | `IlifeApi.accountScoreWithToken`、`ScoreExchangeParser.availableScore`、`loadWallets()`、`IlifeApi.exchangeScoreWithToken`、`ScoreExchangeParser.billId`、`IlifeApi.exchangeBillWithToken`、`ScoreExchangeParser.isCompleted` | `withContext(IO)`；多次 `awaitJson` 串行，各自 `IlifeApi` 线程 | `INVALID_INPUT`（非 100 倍数/超可用/钱包不可用）、`UNKNOWN`（可用积分或账单核对失败）；未完成用 `completed=false` 表达 |
| B-027 | `startRecharge(String endpointId, String ownerId, String productId) → AlipayResultData` | `lib/features/quota/wallet_controller.dart:224`（`quota_page.dart:184` 触发） | `WalletApiImpl.startRecharge`（`WalletApiImpl.kt:151`） | `AccountStore.getCurrent`、`loadWallets()`、`IlifeApi.createRechargeOrderWithToken`、`WalletResponseParser.parseOrderId`、`IlifeApi.prepayAlipayWithToken`、`WalletResponseParser.parsePaymentString`、`PayTask.payV2`、`AlipayResultParser.parse`、`doCheckRecharge`（`IlifeApi.exchangeBillWithToken`、`WalletResponseParser.rechargeStatus`） | Pigeon 主线程做建单/预支付；`PayTask.payV2` 显式 `withContext(IO)`（阻塞调用）；核对网络回 IO | —（失败以 `AlipayResultData.kind/message/orderId` 表达；核对中的 `FlutterError` 被捕获转 `PROCESSING` 并保留 orderId） |
| B-028 | `checkRecharge(String orderId) → RechargeCheckResult` | `lib/features/quota/wallet_controller.dart:294` `checkPendingOrder()` | `WalletApiImpl.checkRecharge`（`WalletApiImpl.kt:222`） | `doCheckRecharge()` → `IlifeApi.exchangeBillWithToken`、`WalletResponseParser.rechargeStatus` | `withContext(IO)`；`IlifeApi` 线程 | `INVALID_INPUT`（无 appToken）、`UNKNOWN`（响应格式错误）；状态 3/4/9/其它 → paid/failed/cancelled/pending |

### 2.6 ScoreApi（B-029）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-029 | `loadScoreOverview() → List<ScoreAccountOverview>` | `lib/features/quota/score_controller.dart:48` | `ScoreApiImpl.loadScoreOverview`（`ScoreApiImpl.kt:21`） | `AccountStore.list`、`AccountStore.getCurrent`、`IlifeApi.missionLstWithToken`、`IlifeApi.scoreLstWithToken`、`TokenValidity.expiredMessage`、`ScoreUiStateFactory.from` | `withContext(IO)`；每个账号 2 个请求串行，各自 `IlifeApi` 线程 | —（逐账号失败写入 `message` 字段，不抛） |

### 2.7 TaskApi（B-030~B-034、B-058）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-030 | `isRiskConfirmed() → bool` | `lib/features/tasks/tasks_controller.dart:90` | `TaskApiImpl.isRiskConfirmed`（`TaskApiImpl.kt:25`） | `TaskRiskConsent.isConfirmed` | `withContext(IO)`；读 SharedPreferences | — |
| B-031 | `confirmRisk() → void` | `lib/features/tasks/tasks_controller.dart:121`（`tasks_page.dart:287` 弹窗确认） | `TaskApiImpl.confirmRisk`（`TaskApiImpl.kt:29`） | `TaskRiskConsent.confirm` | `withContext(IO)` | — |
| B-032 | `startTasks() → TaskStartResult` | `lib/features/tasks/tasks_controller.dart:145` `TasksController.run()` | `TaskApiImpl.startTasks`（`TaskApiImpl.kt:34`） | `TaskMissionPlanner.dailyPoints`（先读今日完成度）、`TaskForegroundService.start(context, skipPhones)`、`BridgePermissions.requestNotificationsIfNeeded` | Pigeon 主线程；`start` 与权限 `withContext(Main)`。Service 的 `onStartCommand` 在主线程，账号通道由 `IlifeApi` 线程回调、`mainHandler.postDelayed` 串行推进 | `ALREADY_COMPLETED` 表示今日已领完，不启动服务 |
| B-033 | `currentTaskRun() → TaskRunSnapshot` | `lib/features/tasks/tasks_controller.dart:82`、`:194` | `TaskApiImpl.currentTaskRun`（`TaskApiImpl.kt:57`） | `TaskRunRepository.state.value`、`snapshotOf()` → `TaskRunTimeline.observe/snapshot`、`TaskLogFormatter.readableText` | `withContext(IO)`；快照读取与脱敏在 IO | — |
| B-034 | `taskOverview() → TaskOverview` | `lib/features/tasks/tasks_controller.dart:75`、`:202` | `TaskApiImpl.taskOverview`（`TaskApiImpl.kt:62`） | `TaskUiStateFactory.from`、`AccountStore.list`、`TaskRunRepository.state.value`、`TaskMissionPlanner.dailyPoints`（并行读取 mission+acc-score） | `withContext(IO)`；每平台 7 秒超时，返回 dailyKnown/dailyTotalPoints/dailyEarnedPoints/dailyComplete 等 | — |
| B-058 | `clearTaskRunHistory() → void` | `lib/features/tasks/tasks_controller.dart` 的 `clearRecords()`（任务页「清空」） | `TaskApiImpl.clearTaskRunHistory`（`TaskApiImpl.kt`） | `TaskRunTimeline.clear` → `TaskRunHistoryStore.clear`；运行中直接拒绝，不触碰核心任务状态 | `withContext(IO)` | `INVALID_INPUT`（任务运行中） |

### 2.8 StatsApi（B-035~B-037）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-035 | `refreshRecentWaterBills() → String` | **无 UI 调用方（保留契约）**；仅契约测试 `repositories_contract_test.dart:369` | `StatsApiImpl.refreshRecentWaterBills`（`StatsApiImpl.kt:19`） | `AccountStore.getCurrent`、`IlifeApi.billListWithToken`、`WaterBillUiStateFactory.records`、`IlifeApi.exchangeBillWithToken`、`WaterBillUiStateFactory.consumption`、`UsageHistoryStore.record` | `withContext(IO)`；账单列表 1 次 + 每笔明细各 1 次 `IlifeApi` 线程 | —（失败/部分失败转提示字符串，不抛） |
| B-036 | `loadBills(String accountId, int page) → BillPage` | `lib/features/consumption/consumption_controller.dart:121` | `StatsApiImpl.loadBills`（`StatsApiImpl.kt:45`） | `accountById()`、`IlifeApi.billListWithToken`、`TokenValidity.from`、`TokenValidity.expiredMessage`、`WaterBillUiStateFactory.records` | `withContext(IO)`；`IlifeApi` 线程 | `INVALID_INPUT`（账号不存在/无 appToken）、`UNKNOWN`（过期或请求/解析失败，继承核心 `require` 文案） |
| B-037 | `loadBillPayment(String accountId, String billId) → BillRecord` | `lib/features/consumption/consumption_controller.dart:178` | `StatsApiImpl.loadBillPayment`（`StatsApiImpl.kt:85`） | `accountById()`、`IlifeApi.exchangeBillWithToken`、`WaterBillUiStateFactory.payment`、`WaterBillUiStateFactory.consumption`、`WaterUsageSettings.read`、`WaterEstimate.waterText` | `withContext(IO)`；`IlifeApi` 线程 | `INVALID_INPUT`、`UNKNOWN`（支付明细失败，核心 `require` 文案） |

### 2.9 SettingsApi（B-038~B-047、B-060~B-061）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-038 | `readWaterUsageSettings() → WaterUsageSettingsData` | `lib/features/me/me_controller.dart:67`、`:212`；`lib/features/me/water_usage_controller.dart:97` | `SettingsApiImpl.readWaterUsageSettings`（`SettingsApiImpl.kt:27`） | `WaterUsageSettings.read` | `withContext(IO)` | — |
| B-039 | `saveWaterUsageSettings(String amountYuan, String volumeMl, bool visible) → void` | `lib/features/me/water_usage_controller.dart:139` | `SettingsApiImpl.saveWaterUsageSettings`（`SettingsApiImpl.kt:36`） | `WaterUsageSettings.save`（`WaterEstimate`） | `withContext(IO)` | `INVALID_INPUT`（金额/水量非正或比例非法；message 逐字沿用核心校验文案） |
| B-040 | `readAppearanceSettings() → AppearanceSettings` | **无 UI 调用方（保留契约）**；仅契约测试 `repositories_contract_test.dart:459`。Flutter 主题改用 `flutter.theme.*`（`lib/theme/theme_settings.dart:67-71`），不读旧 `appearance_settings` | `SettingsApiImpl.readAppearanceSettings`（`SettingsApiImpl.kt:52`） | `ThemeSettings.mode`、`ThemeSettings.dynamicColor`、`ThemeSettings.isDark` | `withContext(IO)` | — |
| B-041 | `setThemeMode(AppThemeModeEnum mode) → void` | **无 UI 调用方（保留契约）**；仅契约测试 `repositories_contract_test.dart:464` | `SettingsApiImpl.setThemeMode`（`SettingsApiImpl.kt:60`） | `ThemeSettings.setMode` | `withContext(IO)` | — |
| B-042 | `setDynamicColor(bool enabled) → void` | **无 UI 调用方（保留契约）**；仅契约测试 `repositories_contract_test.dart:469` | `SettingsApiImpl.setDynamicColor`（`SettingsApiImpl.kt:64`） | `ThemeSettings.setDynamicColor` | `withContext(IO)` | — |
| B-043 | `readAutoTaskSettings() → AutoTaskSettingsData` | `lib/features/me/me_controller.dart:76`、`:214`；`lib/features/me/auto_task_controller.dart:89`、`:115` | `SettingsApiImpl.readAutoTaskSettings`（`SettingsApiImpl.kt:68`） | `AutoTasks.time`、`AutoTasks.enabled`、`AutoTasks.permitted`、`PowerManager.isIgnoringBatteryOptimizations` | `withContext(IO)` | — |
| B-044 | `setAutoTaskEnabled(bool enabled) → void` | `lib/features/me/auto_task_controller.dart:132` | `SettingsApiImpl.setAutoTaskEnabled`（`SettingsApiImpl.kt:81`） | `AutoTasks.setEnabled`、`BridgePermissions.requestNotificationsIfNeeded` | `withContext(IO)` 写设置与调度；开启时权限申请 `withContext(Main)` | — |
| B-045 | `setAutoTaskTime(int hour, int minute) → void` | `lib/features/me/auto_task_controller.dart:155` | `SettingsApiImpl.setAutoTaskTime`（`SettingsApiImpl.kt:89`） | `AutoTasks.setTime(LocalTime)` | `withContext(IO)` | —（`LocalTime.of` 对非法时分抛 `DateTimeException`，未捕获 → Pigeon 以异常类名为 code → Dart `unknown`） |
| B-046 | `openExactAlarmSettings() → void` | `lib/features/me/auto_task_controller.dart:177`（`auto_task_page.dart:150`） | `SettingsApiImpl.openExactAlarmSettings`（`SettingsApiImpl.kt:94`） | 系统 `Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM`（无核心调用） | `withContext(Dispatchers.Main)` | —（`ActivityNotFoundException` 未捕获 → Dart `unknown`） |
| B-047 | `openBatteryOptimizationSettings() → void` | `lib/features/me/auto_task_controller.dart:191`（`auto_task_page.dart:177`） | `SettingsApiImpl.openBatteryOptimizationSettings`（`SettingsApiImpl.kt:103`） | 系统 `Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`（无核心调用） | `withContext(Dispatchers.Main)` | —（同上） |
| B-060 | `requestNotificationPermission() → void` | `lib/app/app_shell.dart`（启动时） | `SettingsApiImpl.requestNotificationPermission` | `BridgePermissions.requestNotificationsIfNeeded`（Android 13+ runtime；已授权/请求中短路） | `withContext(Dispatchers.Main)` | — |
| B-061 | `openNotificationSettings() → void` | `lib/features/me/me_page.dart`「通知与实时更新」 | `SettingsApiImpl.openNotificationSettings` | 系统 `Settings.ACTION_APP_NOTIFICATION_SETTINGS`（动态岛/实时更新由系统控制） | `withContext(Dispatchers.Main)` | `INVALID_INPUT`（无法打开） |

### 2.10 UpdateApi（B-048~B-053）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-048 | `checkUpdate() → UpdateCheckResult` | `lib/features/me/update_controller.dart:111` `UpdateController.check()` | `UpdateApiImpl.checkUpdate`（`UpdateApiImpl.kt:25`） | `AppUpdateClient.latest`、`AppRelease.isNewerThan`、`UpdateStatusBus.emit` | `withContext(IO)`；`AppUpdateClient.latest` 为同步网络调用，因此不占主线程 | `NETWORK`（IOException）、`UNKNOWN`（JSONException） |
| B-049 | `checkUpdateIfDue() → AutoCheckResult` | `lib/features/me/update_controller.dart:133` | `UpdateApiImpl.checkUpdateIfDue`（`UpdateApiImpl.kt:30`） | `AutoUpdateCheck.isDue`、`performCheck()`（`AppUpdateClient.latest`）、`UpdateStatusBus.emit` | `withContext(IO)`；到期判断与网络都在 IO | —（未到期返回 `checked=false`；检查抛 `FlutterError` 被吞，返回 `result=null`） |
| B-050 | `readUpdatePolicy() → AutoUpdateCheckEnum` | `lib/features/me/update_controller.dart:95` | `UpdateApiImpl.readUpdatePolicy`（`UpdateApiImpl.kt:45`） | 直接读 SharedPreferences `app_updates.policy`（`AutoUpdateCheck.entries`） | `withContext(IO)` | — |
| B-051 | `setUpdatePolicy(AutoUpdateCheckEnum policy) → void` | `lib/features/me/update_controller.dart:156` | `UpdateApiImpl.setUpdatePolicy`（`UpdateApiImpl.kt:49`） | 直接写 SharedPreferences `app_updates.policy` | `withContext(IO)` | — |
| B-052 | `appVersion() → String` | `lib/features/me/update_controller.dart:94` | `UpdateApiImpl.appVersion`（`UpdateApiImpl.kt:54`） | `BuildConfig.VERSION_NAME`（无核心调用） | Pigeon 主线程（无切换，读取常量） | — |
| B-053 | `openExternalUrl(String url) → void` | `lib/features/me/update_controller.dart:171` `openUrl()` | `UpdateApiImpl.openExternalUrl`（`UpdateApiImpl.kt:56`） | 系统 `Intent.ACTION_VIEW`（无核心调用） | `withContext(Dispatchers.Main)` | `INVALID_INPUT`（非 http/https）、`UNKNOWN`（`ActivityNotFoundException`，已显式捕获） |

### 2.11 EventChannel（B-054~B-057）

| 编号 | 通道方法（签名） | Dart 调用方（页面/provider，文件路径） | Kotlin 适配类.方法（文件:行） | 所调用的核心类.方法 | 线程模型 | 错误码 |
|---|---|---|---|---|---|---|
| B-054 | `watchDeviceState() → Stream<DeviceControlState>` | `lib/features/home/home_controller.dart:29` `DeviceStateRepository.watch()` | `DeviceStateStreamHandler.onListen`（`EventStreams.kt:39`） | `WaterControlState.state.collect` | `CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)`；`StateFlow` 订阅即发当前值（等效 replay=1）；`onCancel` 取消 job | —（无错误载荷） |
| B-055 | `watchTaskRun() → Stream<TaskRunSnapshot>` | `lib/features/tasks/tasks_controller.dart:28`、`lib/features/tasks/task_activity.dart` `TaskActivityController` | `TaskRunStreamHandler.onListen`（`EventStreams.kt:71`） | `TaskRunRepository.state.collect`、`snapshotOf()`（脱敏 + `TaskRunTimeline`）；记录由 `TaskRunHistoryStore` 持久化 | `Dispatchers.Main.immediate`；核心写入经 `TaskRunRepository` 的 `mainHandler` 归一主线程；`StateFlow` 订阅即发当前值；`onCancel` 取消 | — |
| B-056 | `watchLoginStatus() → Stream<List<AccountLoginStatus>>` | `lib/features/me/me_controller.dart:31` `LoginStatusRepository.watch()` | `LoginStatusStreamHandler.onListen`（`EventStreams.kt:77`） | `LoginStatusStore.changes.collect`、`AccountStore.list`、`LoginStatusStore.status` | `Dispatchers.Main.immediate`；每次 `LoginStatusStore.record` 推全量账号状态；`StateFlow(revision)` 订阅即发一次；`onCancel` 取消 | — |
| B-057 | `watchUpdateStatus() → Stream<UpdateCheckResult>` | `lib/features/me/update_controller.dart:75` `UpdateRepository.watchStatus()` | `UpdateStatusStreamHandler.onListen`（`EventStreams.kt:101`） | `UpdateStatusBus.events.collect`（由 `UpdateApiImpl.performCheck` emit） | `Dispatchers.Main.immediate`；`tryEmit` 来自 IO；`replay=1`、`extraBufferCapacity=1`；`onCancel` 取消 | — |

---

## 3. 事件流小节

### 3.1 `watchDeviceState`（B-054）

- **数据源**：`WaterControlState.state`（`WaterControlState.kt:12`，`MutableStateFlow<WaterControlSession?>`）。
- **推送时机**：`WaterService` 在 `begin/started/clear` 时更新（`WaterService.java:77`、`:108` 等）；只映射 `active/deviceId/starting`，不含 `accountKey`。
- **replay**：无显式 replay；`StateFlow` 在订阅时立即推送当前值，随后只在变化时推送。
- **取消**：Dart 取消订阅 → Pigeon `onCancel` → `job.cancel()`；`HomeController` 在 provider dispose 时 `subscription.cancel()`。

### 3.2 `watchTaskRun`（B-055）

- **数据源**：`TaskRunRepository.state`（`TaskRunRepository.kt:139`，`StateFlow<TaskRunState>`）。
- **推送时机**：`start/appendLog/updateLane/completeLane/finish/cancel/fail` 经 `mutate` 写入；非主线程写入会 `mainHandler.post`（`TaskRunRepository.kt:174-180`）。
- **内容适配**：每条事件都经 `snapshotOf` 脱敏手机号，并用 `TaskRunTimeline` 补记录时间；P14 起记录写入 `task_run_history`（新键），重启后保留，`clearTaskRunHistory()` 可清空；不重算积分。
- **replay**：无显式 replay；`StateFlow` 订阅即发当前快照。
- **取消**：`onCancel` 取消收集 job；Dart `TasksController` dispose 时取消订阅。

### 3.3 `watchLoginStatus`（B-056）

- **数据源**：`LoginStatusStore.changes`（`LoginStatusStore.kt:10`，`StateFlow<Long>` 版本号）。
- **推送时机**：`LoginStatusStore.record` 自增 revision（`LoginStatusStore.kt:20`）后触发；处理器重新读取 `AccountStore.list`，推送全部账户的 `accountId + 两个状态枚举`。
- **replay**：无显式 replay；`StateFlow` 订阅时先推一次当前 revision，即立刻发送一次全量状态。
- **取消**：`onCancel` 取消 job；`MeController` 收到后 120ms 去抖刷新账号列表。

### 3.4 `watchUpdateStatus`（B-057）

- **数据源**：`UpdateStatusBus`（`EventStreams.kt:26`），由 `UpdateApiImpl.performCheck` 在检查后 `emit`（手动 `checkUpdate` 与 `checkUpdateIfDue` 共用）。
- **推送时机**：每次 `AppUpdateClient.latest` 成功完成并构造结果后。
- **replay**：`MutableSharedFlow(replay = 1, extraBufferCapacity = 1)`；自动检查早于「我的」页创建时，后订阅仍能拿到最近一次结果。
- **取消**：`onCancel` 取消收集 job；`UpdateController` dispose 时取消订阅。

---

## 4. 非 Pigeon 的原生桥

| 桥 | 位置 | 方向 / 方法 | 触发与行为 | 线程与错误 |
|---|---|---|---|---|
| `com.dayu.zhishui/native_entry` MethodChannel | Kotlin `MainActivity.kt:31-43`、`:50-75`、`NativeRoutes.kt:25-43`；Dart `lib/app/native_entry_source.dart:29-31` | 冷启动 Dart→Kotlin `takeInitialEntry`；热启动 Kotlin→Dart `open` | 通知/磁贴/小部件点击改开 `MainActivity`，只带 `EXTRA_ROUTE`（当前仅 `home`）与 `EXTRA_OPEN_WATER_RECOVERY`；路由映射、未知路由兜底首页、「出水失败」提示在 Dart（`lib/app/native_entry.dart`、`app_shell.dart`） | Kotlin 在 `configureFlutterEngine`/`onNewIntent` 主线程；引擎未就绪时参数留在 `pendingEntry`。错误：Dart 捕获 `MissingPluginException`/`PlatformException` 返回 null |
| `WidgetRefresh`（无 Dart 方法） | `bridge/WidgetRefresh.kt:19-35` | Kotlin 内部调用 | `addDevice`（`DeviceApiImpl.kt:87`）、`removeDevice`（`:107`）、`selectControlCenterDevice`（`:120`）成功后向 `WaterWidgetProvider` 发标准 `APPWIDGET_UPDATE`；无小部件实例时直接返回 | 调用线程即调用方（IO）；`RuntimeException` 被吞，不影响设备写入。无 Dart 入口 |
| `BridgePermissions`（通知权限） | `bridge/BridgePermissions.kt:18-47` | Kotlin 内部调用 | `POST_NOTIFICATIONS` 运行时权限：`startDevice` 的 STARTED/ALREADY_RUNNING（`DeviceApiImpl.kt:137`）、`startTasks` 的 STARTED/ALREADY_RUNNING（`TaskApiImpl.kt:41`）、`setAutoTaskEnabled(true)`（`SettingsApiImpl.kt:85`）；拒绝时 Toast 原文「未开启通知权限，功能仍会运行，但通知栏不会显示进度」 | 必须在主线程调用（`ActivityResultLauncher.launch`）；内部 `requestInFlight` 去重。无 Dart 方法 |
| `BridgeRegistrar`（注册入口） | `bridge/BridgeRegistrar.kt:17-36`；`MainActivity.kt:25` | Kotlin 内部 | 在 `FlutterEngine` 就绪时注册 10 个 HostApi 与 4 个事件流，并 `TaskRunTimeline.start()`；构造 `BridgePermissions` 注入 Device/Task/Settings | 主线程（`configureFlutterEngine`）。无 Dart 方法 |

---

## 5. 线程 / 错误码约定

### 5.1 线程模型总览

- Pigeon 生成代码对每个 HostApi 方法使用 `CoroutineScope(Dispatchers.Main).launch`（`bridge/pigeon/BridgeApi.g.kt:2964` 等）：**未显式切线程的方法就在主线程执行**，包括 `DeviceApi.startDevice` 的前置校验、`WalletApi.exchangeQuote`、`WalletApi.startRecharge` 的建单/预支付、`UpdateApi.appVersion`（`DeviceApi.stopDevice` 整体包在 `withContext(IO)`，前置校验也在 IO）。
- 所有网络能力来自 `IlifeApi`：每个方法内部 `new Thread` 发起请求，回调在**该后台线程**触发；`BridgeSupport.awaitJson/awaitText/awaitImage` 用 `suspendCancellableCoroutine` 把回调 resume 回调用方 dispatcher（通常是 `Dispatchers.IO`）。`IlifeApi` 不保证回调在主线程（仅 `scoreSend` 里有一处显式 `Handler(Looper.getMainLooper()).post` 写 uid，与 bridge 无关）。
- 启动 Service、申请权限、打开系统页面、调用 `PayTask.payV2` 等要求特定线程的动作，适配层显式 `withContext(Dispatchers.Main)` 或 `withContext(Dispatchers.IO)`。
- 事件流使用 `CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)` 收集，Pigeon sink 回调在主线程；核心 `TaskRunRepository` 的写入统一经 `mainHandler` 归一到主线程（`TaskRunRepository.kt:174-180`）。
- 任务执行：`TaskForegroundService.onStartCommand` 在主线程；账号通道由 `IlifeApi` 回调驱动，用 `mainHandler.postDelayed` 串行推进（`TaskForegroundService.kt:145-219`）。

### 5.2 `BridgeError` → code 全表

| code | 生成方法（`BridgeSupport.kt`） | message 来源 | 触发点（实际） | 是否预留 |
|---|---|---|---|---|
| `NETWORK` | `BridgeError.network` | 适配层前缀 + 核心错误串（`IlifeApi` 的 `err`、`IOException.message`），部分场景为纯适配层文案 | `LoginApi` 图形码/短信/登录返回 null；`DeviceApi.syncFavoriteDevices` 返回 null；`WalletApi` 钱包/产品/积分请求为 null；`UpdateApi.checkUpdate` 的 `IOException` | 否 |
| `AUTH_EXPIRED` | `BridgeError.authExpired` | **直接使用核心文案**：`TokenValidity.expiredMessage(...)`，为空时用「登录状态已失效」 | `DeviceApi.syncFavoriteDevices` code==-99；`WalletApi.loadAvailableScore` 积分响应过期 | 否 |
| `RISK_CONSENT_REQUIRED` | `BridgeError.riskConsentRequired` | — | **无调用点**；核心用 `TaskStartResult.RISK_NOT_CONFIRMED` 表达，Dart `TasksController._runError` 也处理该 code 以兼容 | **是** |
| `RATE_LIMITED` | `BridgeError.rateLimited` | — | **无调用点**；核心限流表现为等待/跳过日志，Dart 已备好提示分支 | **是** |
| `INVALID_INPUT` | `BridgeError.invalid` | 适配层校验文案；多数逐字沿用原 Compose UI（如「请输入正确的手机号」「请先停止接水，再移除设备」） | 手机号/图形码/短信码校验、设备号无效、账号不存在、未登录、积分份数非法、设置比例非法、URL 非 http(s) | 否 |
| `UNKNOWN` | `BridgeError.unknown` | 多为服务端 `msg`、核心 `require` 文案或异常 `message`；少量适配层兜底文案 | 业务 code!=0、登录无 token、解析异常、剪贴板不可用、无浏览器、更新信息格式异常 | 否 |

> 非 `FlutterError` 的异常（如 `DateTimeException`、`ActivityNotFoundException`）由 Pigeon `wrapError` 以**异常类名**作为 code（`BridgeApi.g.kt:28-42`），Dart `AppError._mapCode` 未命中，统一落到 `unknown`。

### 5.3 Dart `AppError` 映射

| 通道 code | `AppErrorCode` | 展示行为 |
|---|---|---|
| `NETWORK` | `network` | 页面直接显示 `AppError.message`（可能含核心错误串） |
| `AUTH_EXPIRED` | `authExpired` | 首页进入 `HomeStatus.authExpired`；其它页展示文案并提示重新登录 |
| `RISK_CONSENT_REQUIRED` | `riskConsentRequired` | 任务页重新弹风险提示并禁止运行（当前核心走结果枚举，通道码为兼容预留） |
| `RATE_LIMITED` | `rateLimited` | 任务页展示通道原文 + 「频率限制由核心控制」说明 |
| `INVALID_INPUT` | `invalidInput` | 表单/操作错误提示，可直接重试 |
| `UNKNOWN`、其它任意 code | `unknown` | 通用失败提示；`guard` 还会把非 `PlatformException` 异常也归为 `unknown`（`lib/data/result.dart:40-68`） |

### 5.4 预留 code

- `RISK_CONSENT_REQUIRED`：仅 `BridgeSupport.kt:27` 定义，全仓无调用点。
- `RATE_LIMITED`：仅 `BridgeSupport.kt:28` 定义，全仓无调用点。

---

## 6. 取证命令

以下命令均在 `<仓库根目录>` 下实际执行（PowerShell；`grep` 可执行文件不在 PATH，内容检索改用 DSH `grep` 工具与 `Select-String`）：

```powershell
# 工作区状态与文件存在性
git status --porcelain
Get-ChildItem docs | Select-Object Name,Length
Get-ChildItem flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/bridge | Select-Object Name,Length

# 57 条 = 53 HostApi + 4 onListen（实测 57 行）
Set-Location flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/bridge
Select-String -Path *.kt -Pattern 'override suspend fun|override fun onListen' | Measure-Object -Line

# 每个适配方法声明行（主表“文件:行”来源）
Select-String -Path *.kt -Pattern 'override suspend fun|override fun onListen' |
  ForEach-Object { "{0}:{1}: {2}" -f $_.Filename,$_.LineNumber,$_.Line.Trim() }

# 错误码实际使用点（确认 RISK_CONSENT_REQUIRED/RATE_LIMITED 无调用）
Select-String -Path *.kt -Pattern 'BridgeError\.|FlutterError\('

# Pigeon 生成端调度器（确认每个 HostApi 在 Dispatchers.Main 启动）
Select-String -Path pigeon\BridgeApi.g.kt -Pattern 'CoroutineScope\(Dispatchers\.Main\)|fun wrapError'

# 核心类/方法存在性（工作区根目录执行）
Select-String -Path flutter_app\android\app\src\main\kotlin\com\water\widget\ui\*.kt `
  -Pattern 'object DashboardUiStateFactory|fun from\(|fun records\(|fun payment\(|fun consumption\('
Select-String -Path flutter_app\android\app\src\main\kotlin\com\water\widget\WalletModels.kt `
  -Pattern 'object (WalletResponseParser|ScoreExchangeParser)|fun (parseWallets|parseProducts|availableScore|totalScore|billId|isCompleted|rechargeStatus)'
Select-String -Path flutter_app\android\app\src\main\java\com\water\widget\AccountStore.java -Pattern 'public static .*\('
Select-String -Path flutter_app\android\app\src\main\java\com\water\widget\IlifeApi.java -Pattern 'new Thread'
Select-String -Path flutter_app\android\app\src\main\java\com\water\widget\WaterService.java -Pattern 'public static .*\('

# Dart 调用方与行号（DSH grep 工具，pattern 示例，路径 flutter_app\lib）
#   \.(dashboardSummary|listAccounts|setCurrentAccount|checkLoginStatus|deleteAccount|copyTokenToClipboard)\(
#   \.(syncFavoriteDevices|inspectDevice|addDevice|editDeviceAlias|removeDevice|selectControlCenterDevice|startDevice|stopDevice|scanDevice|openAppSettings)\(
#   \.(loadWallets|loadRechargeProducts|loadAvailableScore|loadExchangeOptions|exchangeQuote|exchangeScore|startRecharge|checkRecharge|loadScoreOverview)\(
#   \.(isRiskConfirmed|confirmRisk|startTasks|currentTaskRun|taskOverview|refreshRecentWaterBills|loadBills|loadBillPayment)\(
#   \.(readWaterUsageSettings|saveWaterUsageSettings|readAppearanceSettings|setThemeMode|setDynamicColor|readAutoTaskSettings|setAutoTaskEnabled|setAutoTaskTime|openExactAlarmSettings|openBatteryOptimizationSettings)\(
#   \.(checkUpdate|checkUpdateIfDue|readUpdatePolicy|setUpdatePolicy|appVersion|openExternalUrl)\(
#   watch(DeviceState|TaskRun|LoginStatus|UpdateStatus)

# 无 UI 调用方复核（结果只命中契约测试与 Kotlin 内部调用）
Get-ChildItem flutter_app\test -Recurse -Filter *.dart |
  Select-String -Pattern 'inspectToken|readAppearanceSettings|loadAvailableScore|refreshRecentWaterBills'
```

**结论摘要**：

1. 适配层 override 声明共 57 处，与 53 个 HostApi + 4 个事件流一一对应。
2. `BridgeError.riskConsentRequired`/`rateLimited` 只有定义、无调用，确认为预留码。
3. Pigeon 生成代码统一 `CoroutineScope(Dispatchers.Main).launch`，未写 `withContext` 的方法确实跑在主线程。
4. `IlifeApi` 全部网络方法内部 `new Thread`，回调不在主线程；bridge 用 `suspendCancellableCoroutine` 转挂起。
5. `refreshRecentWaterBills`、`loadAvailableScore`、`inspectToken`、`readAppearanceSettings`、`setThemeMode`、`setDynamicColor` 在 `lib/features/**` 中无调用，仅存在于 repository/契约测试或 Kotlin 内部调用。

---

## 7. 附录：旧编号对照

旧 `docs/bridge-coverage.md` 的 B-001~B-032 是按 UI 动作聚合的清单（例如旧 B-005 同时覆盖 `listAccounts`、`setCurrentAccount`、`checkLoginStatus`、`deleteAccount`、`copyTokenToClipboard` 五个方法），**整体已被本文按通道方法重建，不再逐条沿用**。旧 B-033~B-049 对照如下：

| 旧编号 | 旧条目（UI 动作/聚合） | 新编号 |
|---|---|---|
| B-033 | `UpdateApi.checkUpdateIfDue()` | **B-049** |
| B-034 | `UpdateApi.appVersion()` | **B-052** |
| B-035 | `UpdateApi.openExternalUrl(url)` | **B-053** |
| B-036 | `TaskApi.taskOverview()` | **B-034** |
| B-037 | `TaskRunSnapshot.records`（`TaskRunRecord`） | **B-033**（快照）+ **B-055**（事件流） |
| B-038 | `DeviceApi.inspectDevice(rawDeviceId)` | **B-012** |
| B-039 | `ScanApi.openAppSettings()` + `ScanResult.permissionDenied` | **B-020** + **B-019** |
| B-040 | `WalletApi.loadExchangeOptions()` / `WalletApi.exchangeQuote(...)` | **B-024** / **B-025** |
| B-041 | `AlipayResultData.orderId` / `WalletApi.checkRecharge` → `RechargeCheckResult` | **B-027** / **B-028** |
| B-042 | `ScoreApi.loadScoreOverview()` + `ScoreAccountOverview`/`ScoreLogEntry` | **B-029** |
| B-043 | `BillRecord.waterText` / `BillRecord.parts` | **B-037** |
| B-044 | `AccountSummary.hasAppToken` | **B-005** |
| B-045 | `com.dayu.zhishui/native_entry` MethodChannel | **第 4 节**（非 Pigeon） |
| B-046 | `WidgetRefresh.request(context)`（无 Dart 方法） | **第 4 节**（非 Pigeon） |
| B-047 | `SettingsApi.openExactAlarmSettings()` / `openBatteryOptimizationSettings()` | **B-046** / **B-047** |
| B-048 | 通知运行时权限（`BridgePermissions`，无 Dart 方法） | **第 4 节**；触发点 **B-017**、**B-032**、**B-044** |
| B-049 | 自动任务调度（`AutoTasks.setEnabled/setTime`） | **B-044** / **B-045** |

---

## 8. 存疑清单

1. **`StatsApi.refreshRecentWaterBills` 无生产 UI 调用方**：`lib/features/**` 未调用，只有 `flutter_app/test/data/repositories_contract_test.dart:369` 的契约测试。旧 `bridge-coverage.md` B-023 记为「已实现」，但当前首页的历史用量由 `AccountApi.dashboardSummary` 内的 `UsageHistoryStore.mergeAndRead` 直接读取，不经过该通道。是否保留待产品确认。
2. **`WalletApi.loadAvailableScore` 无 Dart 调用方**：仅作为 `loadExchangeOptions` 的 Kotlin 内部实现被调用；`WalletRepository.loadAvailableScore` 与契约测试保留。
3. **外观三通道无 UI 调用方**：`readAppearanceSettings`/`setThemeMode`/`setDynamicColor` 在会话 3 后由 Flutter 侧 `flutter.theme.*` 取代（D14），当前只在契约测试中出现。旧 `appearance_settings` 键保持不动，属有意保留。
4. **异常型 code 未稳定**：`SettingsApi.setAutoTaskTime` 的 `DateTimeException`、两个打开系统设置页的 `ActivityNotFoundException` 会被 Pigeon 用异常类名当 code，Dart 归为 `unknown`。是否需要在 bridge 内捕获并映射为稳定 `UNKNOWN`，本文按现状记录，未改代码。
5. **`PROGRESS.md` 第 367 行写「9 个 @HostApi」**：实际为 10 个（含 `ScoreApi`，会话 7 新增）。本文按源码计 10 个类、53 个方法；旧记录未同步。
6. **`DeviceApi.syncFavoriteDevices` 的内部契约与旧注释不一致（仅记录）**：`DeviceApiImpl.kt:31` 用 `useApp = captured.hasAppToken()`，而旧 `bridge-coverage.md` 只写「`masterWithToken` + 收藏设备合并」。属 CORE 行为，不在本次改动范围。
