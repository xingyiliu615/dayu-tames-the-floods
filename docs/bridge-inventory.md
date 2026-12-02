# bridge 适配清单（会话 0 勘察产物）

> bridge 包（`com.water.widget.bridge`）是 Kotlin 核心与 Dart 之间的唯一适配层。本文记录：核心的 Manifest 与构建配置、以及核心对外暴露给 Dart 的入口点。会话 2（Pigeon 通道层）将据此实现。

## 1. Manifest 与构建配置（会话 1 需按此迁移）

### 1.1 标识与版本

| 项 | 值 | 备注 |
|---|---|---|
| applicationId | `com.water.widget` | 覆盖安装兼容，禁止修改 |
| namespace | `com.water.widget` | |
| versionCode | `23` | 与原工程一致 |
| versionName | `5.5.0` | 与原工程一致 |
| minSdk | `33` | |
| targetSdk | `35` | |
| compileSdk | `37` | |
| abiFilters | `arm64-v8a`（仅） | 原工程已移除 32 位 ARM 与 x86 |

### 1.2 权限（9 项 + 1 uses-feature）

```
RECEIVE_BOOT_COMPLETED
SCHEDULE_EXACT_ALARM
REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
INTERNET
WAKE_LOCK
CAMERA
POST_NOTIFICATIONS
FOREGROUND_SERVICE
FOREGROUND_SERVICE_DATA_SYNC
```
`<uses-feature android:name="android.hardware.camera" android:required="false"/>`

### 1.3 queries

```
<package android:name="com.eg.android.AlipayGphone" />
```

### 1.4 组件（manifest 中需要保留的声明）

| 组件 | 类 | exported | 关键属性 |
|---|---|---|---|
| Activity（启动） | Flutter `MainActivity`（继承 FlutterActivity） | true（LAUNCHER） | 会话 1 用 Flutter 模板自带的，替换原 `ConfigActivity` |
| Receiver | `.AutoTaskReceiver`（在 AutoTasks.kt 内） | false | BOOT_COMPLETED / MY_PACKAGE_REPLACED / TIME_SET / TIMEZONE_CHANGED / SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED |
| Receiver | `.WaterWidgetProvider` | false | APPWIDGET_UPDATE + `com.water.widget.ACTION_START`；meta-data `@xml/widget_info` |
| Service | `.WaterService` | false | `foregroundServiceType="dataSync"` |
| Service | `.TaskForegroundService` | false | `foregroundServiceType="dataSync"` |
| Service（Tile） | `.WaterTileService` | true | `BIND_QUICK_SETTINGS_TILE`；action `android.service.quicksettings.action.QS_TILE`；label「启动设备」；icon `@drawable/ic_water_drop` |

**不保留**（原 Compose Activity 声明，会话 1 暂不带入）：ConfigActivity（原 LAUNCHER）、DeviceAddActivity、LoginActivity、AccountsActivity、ScoreActivity、WalletActivity、Quickie 的 `QRScannerActivity`。

> ⚠️ 「小部件/磁贴/通知点击后原本打开哪个 Activity」登记：**均为 `com.water.widget.ConfigActivity`**（见 core-vs-ui.md §4.2）。会话 8 需把这三类点击目标重定向到 Flutter 页面。

### 1.5 通知渠道（AppNotifications.java 内定义，代码级，非 manifest）

| Channel id | 名称 | 重要性 |
|---|---|---|
| `water_session` | 接水提醒 | LOW |
| `water_result` | 接水完成 | DEFAULT |
| `task_progress` | 积分任务进度 | LOW |

### 1.6 secrets.properties → BuildConfig

| BuildConfig 字段 | 来源键 | 缺失时 |
|---|---|---|
| API_GATEWAY | API_GATEWAY | 空字符串，仍可编译 |
| SIGN_SALT | SIGN_SALT | 空字符串 |
| APP_SIGN_SALT | APP_SIGN_SALT | 空字符串 |
| MINI_SIGN_SALT | MINI_SIGN_SALT | 空字符串 |
| API_CID | API_CID | 空字符串 |

> 另有 `BuildConfig.VERSION_NAME` 被 `IlifeApi`（UA 头）、`AppUpdates`、`AppUpdateViewModel` 引用；由 Gradle 自动注入，无需 secrets。

### 1.7 签名配置（覆盖安装兼容，必须保持一致）

- 环境变量：`ANDROID_KEYSTORE_PATH` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS` / `ANDROID_KEY_PASSWORD`。
- 仅当四个变量齐全时启用 release 签名；缺任一则 release 不配置签名。
- keystore 与真实账号数据禁止提交。

### 1.8 核心所需非 UI 依赖（会话 1 只带这些，不带 Compose/miuix/Quickie）

| 依赖 | 用途 | 说明 |
|---|---|---|
| `androidx.core:core-ktx` | `ContextCompat.startForegroundService`、`androidx.core.content.edit` | 必需 |
| `org.jetbrains.kotlinx:kotlinx-coroutines-android` | CORE 多处 `flow`（WaterControlState、WaterUsageSettings、UsageHistoryStore、LoginStatusStore） | 必需 |
| `com.android.tools:desugar_jdk_libs` | `java.time` 等（AutoTaskSchedule）；minSdk 33 下 `java.time` 已原生可用，**待构建时确认是否需要** | 按需 |
| `junit:junit` + `org.json:json` | 单元测试 | 仅 test |

**明确不迁移**：Compose BOM / material3 / material-icons / activity-compose / miuix / alipay sdk / quickie（仅 UI 使用）。

## 2. 核心对外入口（供 Dart 调用的公开面，会话 2 细化）

> 这是 bridge 需要封装的「原生能力」清单。会话 2 会逐个确认签名/线程/异常后再生成 Pigeon DTO；本节仅为勘察级登记，不代表最终 API。

| 领域 | 关键入口（类/方法） |
|---|---|
| 账户 | `AccountStore`（list/getCurrent/addOrUpdate/remove/setCurrent）、`Account` 模型、`LoginStatusStore` |
| 登录 | `IlifeApi`（captcha/sendSms/login/viewInfo/probeToken） |
| 设备 | `IlifeApi`（masterWithToken/devStart/devEnd/deviceFavorite）、`DeviceIdParser` |
| 任务 | `IlifeApi`（missionLst/scoreSend/scoreSendSignIn）、`TaskExecutionCoordinator`、`TaskForegroundService`、`AutoTasks`、`DailySignInPlanner`、`AccountExecutionPlanner`、`TaskMissionPlanner` |
| 积分/钱包 | `IlifeApi`（accountScore/exchangeScore/recharge/prepayAlipay）、`WalletModels`/`ScoreExchangeParser` |
| 用水 | `WaterApi`、`WaterService`、`WaterConsumptionParser`、`WaterUsageSettings`、`UsageHistoryStore` |
| 小部件/磁贴/通知 | `WaterWidgetProvider`、`WaterTileService`、`AppNotifications`（会话 8 才接通 UI 路由） |
| 更新 | `AppUpdates`、`AppUpdateViewModel` |

## 3. 安全约束（bridge 必须遵守）

- 通道 DTO 只带**脱敏手机号**与**不透明 accountId**，禁止完整手机号、token、cookie、盐值、API 地址进入 Dart 或日志。
- 所有签名/网络凭据只留在 Kotlin（`IlifeApi`/`Signer`/`BuildConfig`）。
- 不新增权限、导出组件、网络域名；确有需要必须先写 PROGRESS.md 并说明理由。
