# bridge 适配清单（会话 0 勘察产物）

> bridge 包（`com.water.widget.bridge`）是 Kotlin 核心与 Dart 之间的唯一适配层。本文按界面逐条编号（B-001…）记录「用户动作 → 核心调用 → 数据/副作用/线程/失败文案」，并盘点 Manifest 与构建配置、共享状态。会话 2 据此实现 Pigeon 通道。

## 1. 逐屏 bridge 清单（B-00X）

### 1.1 短信登录与图形验证码

**B-001 加载图形验证码**
- 用户动作：LoginScreen 点「刷新图形验证码」。
- 调用：`LoginActivity.loadCaptcha()` → `IlifeApi.newCaptchaKey(): String`、`IlifeApi.captcha(String s, ImgCallback cb)`（`onResult(byte[] bytes, String err)`）。
- 展示数据：captcha 字节 → `BitmapFactory.decodeByteArray` → LoginScreen 显示。
- 副作用：无持久化，`captchaKey` 存 Activity 字段。
- 逻辑位置：UI 层（LoginActivity L78-103）。
- 线程：`IlifeApi.captcha` 内部 `new Thread`，回调 `runOnUiThread`。
- 失败文案：`bytes==null`→「获取图形码失败: …」；解析失败→「图形码解析失败」；手机号非法→「请输入正确的手机号」。

**B-002 发送短信验证码**
- 用户动作：输入手机号+图形码，点「发送短信验证码」。
- 调用：`IlifeApi.sendSms(String phone, String graphCode, String s, boolean asApp, JsonCallback cb)`（asApp=true，走 1,1）。
- 副作用：无持久化；`smsSent` 存字段。
- 逻辑位置：UI 层（LoginActivity L105-134）。线程：后台 `new Thread` + `runOnUiThread`。
- 失败文案：`json==null`→「发送出错: …」；`code!=0`→「发送失败: …」；成功→「短信已发送，请查收」。

**B-003 短信登录并写入账户**
- 用户动作：输入验证码，点「完成用水登录/完成积分登录」。
- 调用：`IlifeApi.login(String phone, String smsCode, boolean asApp, JsonCallback cb)`（asApp=true）。
- 展示数据：登录响应 `data.al.token`/`uid`/`eid`。
- 副作用：`AccountStore.addOrUpdate`（写 `accounts_cfg`）；`IlifeApi.viewInfoWithToken`→`AccountStore.updateUid`；`setResult+finish`。
- 逻辑位置：UI 层（LoginActivity L136-204）。线程：后台线程 + `runOnUiThread`。
- 失败文案：`json==null`→「登录出错: …」；`code!=0`→「登录失败: …」；token 空→「登录返回异常：无 token」；成功按入口分别提示。

### 1.2 Token 导入

**B-004 Token 导入（核心已存在、UI 未接线）**
- 现状：`TokenImportResolver.inspect/resolve` 仅被单元测试调用；生产 UI 未接入手动导入流程。
- 调用：`IlifeApi.probeToken(String token, JsonCallback cb)`、`TokenImportResolver.inspect/resolve(...)`。
- 副作用：无（未写 AccountStore）。逻辑位置：CORE。线程：`probeToken` 内部 `new Thread`。
- 失败文案（resolve 返回 error）：空候选「请至少填写一条登录信息」；失效「有登录信息已失效或无法验证」；uid/eid 不一致「两条登录信息属于不同账户，未保存」；手机号不一致「登录信息与填写的手机号不一致，未保存」；用途不可确认「部分登录信息的用途无法确认，不能自动调整，请核对填写位置后重试」。

### 1.3 登录状态检测

**B-005 账户管理页检测登录状态**
- 用户动作：AccountsActivity 打开/onResume 或点「检查登录状态」。
- 调用：`IlifeApi.accountStatWithToken(String appToken, String uid, JsonCallback cb)`、`IlifeApi.missionLstWithToken(String token, boolean useApp, JsonCallback cb)`、`LoginStatusStore.record(account, app, status)`。
- 展示数据：`TokenValidity.from(json)` → `appStatus/alipayStatus` → `label`。
- 副作用：LoginStatusStore 内存态。逻辑位置：UI 层（AccountsActivity L112-133）。
- 失败文案：FAILED→「检测失败，请重试」；EXPIRED→「需重新验证」。

**B-006 主页检测登录状态（积分/钱包刷新时）**
- 用户动作：主页刷新。调用：`LoginStatusStore.record`、`TokenValidity.expiredMessage(json, useApp)`。
- 逻辑位置：UI 层（ConfigActivity L272-303）。线程：`runOnUiThread`。
- 失败文案：`expiredMessage` →「用水登录（App）未通过验证…」/「积分登录（支付宝）…」。

### 1.4 设备增删改 / 默认设备 / 同步名称

**B-007 同步收藏设备列表**
- 调用：`IlifeApi.masterWithToken(String token, boolean useApp, JsonCallback cb)`。
- 副作用：`AccountStore.addOrUpdateKeepingCurrent`（`accounts_cfg`）、`updateWidgets()`。
- 逻辑位置：UI 层（ConfigActivity L431-508）。
- 失败文案：「同步失败：…」/`code==-99`→`expiredMessage`/「暂无已收藏设备」。

**B-008 添加设备（手动/扫码保存）**
- 调用：`DeviceIdParser.normalize(String raw)`、`AccountStore.getCurrent/updateCurrent`（仅本地，不调收藏接口）。
- 副作用：写 `accounts_cfg`。逻辑位置：UI（DeviceAddActivity L72-88）+ CORE（DeviceIdParser）。
- 失败文案：未登录「请先登录账户后再添加设备」；无效「请输入有效的设备编号」。

**B-009 编辑设备别名**：`account.setDeviceAlias` + `AccountStore.updateCurrent`（`accounts_cfg`），成功「设备名称已保存」。

**B-010 移除设备（本地 + 服务器收藏取消）**：`account.forgetDevice` + `IlifeApi.deviceFavorite(ctx, did, remove=true, TextCallback)`；接水中「请先停止接水，再移除设备」；服务器失败「本地已移除，服务器收藏未同步」。

**B-011 设为控制中心默认设备**：`account.selectDevice` + `updateCurrent`；「已是控制中心默认设备」/「已设为控制中心默认设备」。

### 1.5 设备启动停止与状态轮询

**B-012 启动设备**
- 用户动作：主页设备卡片点「启动」。调用：`WaterService.start(Context, String did, int widgetId): StartResult`。
- 展示数据：`WaterControlState.state` → `DashboardViewModel.publish` → DeviceCard。
- 副作用：`startForegroundService(WaterService)`、`WaterControlState.begin`、通知 `waterProgress`；轮询 `billListWithToken`/`exchangeBillWithToken`/`scoreLstWithToken` → `UsageHistoryStore.record/mergeAndRead`。
- 逻辑位置：核心（WaterService L65-93 + 轮询）+ UI（ConfigActivity L510-543 前置校验）。
- 失败文案：未登录「请先登录」/无 appToken「请用同一手机号再次短信登录，并选择用水登录」/设备空「请先选择设备」/ALREADY_RUNNING「已有接水会话正在监测，请勿重复启动」/FAILED「设备启动失败，请稍后重试」。

**B-013 停止设备 + 手动停止后查询账单**
- 调用：`DashboardViewModel.stopDevice` → `IlifeApi.devEndWithToken(String appToken, String did, TextCallback)`；成功后 `WaterService.queryAfterManualStop(ctx, reservationId)`。
- 副作用：前台服务 `ACTION_QUERY_AFTER_STOP`；结算后 `UsageHistoryStore.notifyWaterSettled` → 刷新。
- 逻辑位置：UI（DashboardViewModel L107-135）+ 核心（WaterService）。
- 失败文案：网络失败「未能确认停止结果，请检查设备状态后再操作」/token 过期 `expiredMessage`/其他「停止失败（code）」。

### 1.6 扫码与 DeviceIdParser

**B-014 扫码添加设备**
- 调用：Quickie `ScanCustomCode()` + `DeviceIdParser.normalize`。
- 副作用：请求 `CAMERA` 权限；ScannerConfig 仅 QR_CODE。
- 逻辑位置：UI（DeviceAddActivity）+ CORE（DeviceIdParser）。
- 失败文案：未找到「二维码中未找到有效设备编号」；错误「扫码失败：…」；无权限「需要相机权限才能扫码，可改为手动输入设备编号」。

### 1.7 钱包余额与支付宝充值及订单核对

**B-015 加载钱包余额**：`IlifeApi.walletOwnerWithToken(appToken, cb)` → `WalletResponseParser.parseWallets`。「加载钱包失败：…」。

**B-016 加载充值产品**：`IlifeApi.rechargeProductsWithToken(appToken, endpointId, cb)` → `parseProducts`。「加载充值金额失败：…」。

**B-017 创建充值订单 + 支付宝支付**：`createRechargeOrderWithToken` → `parseOrderId` → `prepayAlipayWithToken` → `parsePaymentString` → `PayTask.payV2` → `AlipayResultParser.parse`。副作用：调起支付宝 SDK；`pendingRechargeOrderId` 经 `onSaveInstanceState`（键 `rechargeAccountKey`/`rechargeOrderId`）。失败文案：9000「充值成功」/8000、6004「支付结果确认中，请稍后刷新余额」/6001「已取消支付」/其它「支付失败：…」。

**B-018 充值订单核对**：`IlifeApi.exchangeBillWithToken(appToken, billId, cb)` → `WalletResponseParser.rechargeStatus`。status 3「充值订单已付款」/4「付款失败」/9「已取消」/其它「充值订单尚未确认付款…」。

**B-019 积分兑换**：`IlifeApi.exchangeScoreWithToken(appToken, endpointId, score, cb)` + `ScoreExchangeParser` + 核对 `exchangeBillWithToken`。「份数无效或积分不足…」/「兑换未成功：…」/「兑换已完成…」/「兑换结果待确认…」。

### 1.8 积分任务与风险确认与进度通知

**B-020 风险确认**：`TaskRiskConsent.isConfirmed/confirm(ctx)`，写 `task_risk_consent` 键 `confirmed=true`。

**B-021 启动积分任务**：`TaskForegroundService.start(ctx): StartResult`（STARTED/ALREADY_RUNNING/RISK_NOT_CONFIRMED/NO_ACCOUNTS/FAILED）。副作用：前台服务 + `TaskRunRepository.start` + 通知 + WAKE_LOCK + POST_NOTIFICATIONS。失败文案见对应 StartResult。

**B-022 任务执行与进度通知（核心链路）**：`AccountExecutionPlanner.plan`、`TaskMissionPlanner.progress/merge/buildWork`、`DailySignInPlanner.plan`、`IlifeApi.taskDataWithToken/accountScoreWithToken/scoreSendSignIn/scoreSendWithToken`、`TaskRunRepository.*`（内部 TaskRunReducer）。通知 `TASK_PROGRESS_ID`/`TASK_RESULT_ID`；`TaskNotificationTextFormatter.format`。失败文案（写日志）：「任务列表获取失败」「签到频率限制，60秒后重试一次」「到账核验失败，保留此前已核验积分」等。

### 1.9 消费统计与账单翻页

**B-023 主页消费统计（近期账单补齐）**：`IlifeApi.billListWithToken`（page 0/size 20）→ 逐笔 `exchangeBillWithToken` → `WaterBillUiStateFactory.consumption` → `UsageHistoryStore.record`（写 `usage_history_v1`）。失败文案「部分记录未同步，下拉可重试」。

**B-024 账单翻页**：`IlifeApi.billListWithToken(token, page, cb)`（翻页 page+1，size 20）→ `WaterBillUiStateFactory.records`；`hasMore = data.length()==20`。「接水记录获取失败，请重试」/「接水记录格式异常，请稍后重试」。

**B-025 账单支付明细**：`exchangeBillWithToken` → `WaterBillUiStateFactory.payment`。「支付明细获取失败/暂不可用/金额异常，请重试」。

### 1.10 水量比例设置

**B-026 预估水量设置**：`WaterUsageSettings.read/save` + `WaterEstimate.waterText`。写 `water_usage_settings` 键 `visible`/`amount_yuan`/`volume_ml`。失败文案：「请输入大于 0 的有效金额/水量」「换算比例过大或过小，请调整金额或水量。」。

### 1.11 应用更新

**B-027 检查更新**：`AppUpdateViewModel.check` → `AppUpdateClient.latest()`。写 `app_updates` 键 `last_attempt`。失败文案：「网络连接失败，请稍后重试」「更新信息格式异常…」「无法获取更新（HTTP $status）…」「暂无可用的正式更新」「新版本安装包尚未就绪…」等。**注意：下载/安装不在 App 内**，仅「前往下载」跳 GitHub release 页。

**B-028 更新设置**：`AppUpdateViewModel.setPolicy`，写 `app_updates` 键 `policy`。

### 1.12 主题设置

**B-029 外观设置**：`ThemeSettings.setMode/setDynamicColor` + 读取 `mode/dynamicColor/isDark`。写 `appearance_settings` 键 `theme_mode`/`dynamic_color`；`UI.applySystemBarAppearance` + `recreate()`。

### 1.13 小部件 / 磁贴 / App 共享状态

**B-030 桌面小部件启动设备**：`WaterWidgetProvider.onReceive` → `WaterService.start(ctx, did, widgetId)`；`buildViews` 用 `widget_water` 布局。STARTED「设备启动中…」/ALREADY_RUNNING「已有接水会话正在监测」/FAILED「启动失败，请稍后重试」。

**B-031 快捷设置磁贴**：`WaterTileService.onClick` → `WaterApi.getDid/isConfigured` → `WaterService.start(...)`。未配置「请先在 App 中登录并选择设备」并 `openConfig` 打开 ConfigActivity。

**B-032 共享状态键名与 Intent 清单（汇总）**
- SharedPreferences 文件 → 键：
  - `accounts_cfg`（AccountStore）：`accounts`、`current_phone`、`migrated_v3`；旧文件 `water_cfg`（`token`/`hot_did`/`cold_did`）一次性迁移。
  - `water_usage_settings`：`visible`、`amount_yuan`、`volume_ml`。
  - `usage_history_v1`：每账号 `account_<SHA-256(accountKey)>`（JSON `{seen[],days{},bills{},localThrough}`）。
  - `appearance_settings`：`theme_mode`、`dynamic_color`。
  - `task_risk_consent`：`confirmed`。
  - `app_updates`：`policy`、`last_attempt`。
  - `auto_tasks`：`enabled`、`minute`。
- Widget/Tile 经 Intent 与 App 共享：`ACTION_START="com.water.widget.ACTION_START"`、`EXTRA_DID="extra_did"`、`EXTRA_APPWIDGET_ID`；WaterService `ACTION_QUERY_AFTER_STOP`/`ACTION_STOP_MONITORING` 及 extras；`TaskForegroundService.ACTION_RUN_TASKS`；`AutoTasks.ACTION_RUN`；`ConfigActivity.EXTRA_OPEN_WATER_RECOVERY`。
- 关键结论：Widget/Tile 不直接读 SharedPreferences，统一经 `AccountStore.getCurrent` + `WaterApi.isConfigured`（`hasAppToken() && hasDevices()`）读取当前账户设备，交给 `WaterService.start`。

## 2. Manifest 与构建配置

### 2.1 标识与版本
applicationId/namespace `com.water.widget`；versionCode 23；versionName 5.5.0；minSdk 33；targetSdk 35；compileSdk 37；abiFilters 仅 `arm64-v8a`。

### 2.2 权限（9 项 + 1 uses-feature）
RECEIVE_BOOT_COMPLETED、SCHEDULE_EXACT_ALARM、REQUEST_IGNORE_BATTERY_OPTIMIZATIONS、INTERNET、WAKE_LOCK、CAMERA、POST_NOTIFICATIONS、FOREGROUND_SERVICE、FOREGROUND_SERVICE_DATA_SYNC；`uses-feature android.hardware.camera required=false`。

### 2.3 组件
| 组件 | 类 | exported | 关键属性 |
|---|---|---|---|
| Activity（启动） | ConfigActivity（原 Compose 主页） | true（LAUNCHER） | singleTop |
| Activity | DeviceAddActivity / LoginActivity / AccountsActivity / ScoreActivity / WalletActivity | false | 各带 label |
| Activity | Quickie `io.github.g00fy2.quickie.QRScannerActivity` | false | 竖屏（tools:replace） |
| Receiver | `.AutoTaskReceiver`（AutoTasks.kt） | false | BOOT_COMPLETED/MY_PACKAGE_REPLACED/TIME_SET/TIMEZONE_CHANGED/SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED |
| Receiver | `.WaterWidgetProvider` | false | APPWIDGET_UPDATE + ACTION_START；meta-data `@xml/widget_info` |
| Service | `.WaterService` | false | `foregroundServiceType="dataSync"` |
| Service | `.TaskForegroundService` | false | `foregroundServiceType="dataSync"` |
| Service（Tile） | `.WaterTileService` | true | `BIND_QUICK_SETTINGS_TILE`；QS_TILE；label「启动设备」；icon `@drawable/ic_water_drop` |

无 deep link（无 `android:scheme` intent-filter）。

### 2.4 queries
`<package android:name="com.eg.android.AlipayGphone" />`。

### 2.5 通知渠道（AppNotifications 代码级）
`water_session`（接水提醒，LOW）、`water_result`（接水完成，DEFAULT）、`task_progress`（积分任务进度，LOW）；通知 ID 2201/2202/2301/2302。

### 2.6 BuildConfig 字段（secrets.properties 注入，缺失时为空字符串仍可编译）
API_GATEWAY、SIGN_SALT、APP_SIGN_SALT、MINI_SIGN_SALT、API_CID；另有 Gradle 自动的 VERSION_NAME。

### 2.7 签名环境变量
ANDROID_KEYSTORE_PATH / ANDROID_KEYSTORE_PASSWORD / ANDROID_KEY_ALIAS / ANDROID_KEY_PASSWORD（四者齐全才启用 release 签名）。

### 2.8 混淆规则
`app/proguard-rules.pro`：仅 `-keep class com.google.mlkit.**`、`com.google.android.gms.internal.mlkit_**`（Quickie/ML Kit 专用，属 UI 依赖）。

### 2.9 依赖划分

**核心需要（迁移到 Flutter 时保留）**
- `androidx.core:core-ktx`（ContextCompat、`core.content.edit`）
- `org.jetbrains.kotlinx:kotlinx-coroutines`（WaterControlState/WaterUsageSettings/UsageHistoryStore/LoginStatusStore 的 flow）
- `com.android.tools:desugar_jdk_libs`（java.time 等）
- 测试：`junit:junit`、`org.json:json`

**仅 UI 需要（迁移时移除）**
- Compose BOM + material3 + material-icons-extended + animation + ui + ui-tooling(-preview)
- androidx.activity:activity-compose、lifecycle（runtime/viewmodel/runtime-compose/viewmodel-compose）
- miuix-ui-android（下拉刷新）
- alipaysdk-android（钱包支付）
- quickie-bundled（扫码）
- espresso、ui-test-junit4（androidTest）
