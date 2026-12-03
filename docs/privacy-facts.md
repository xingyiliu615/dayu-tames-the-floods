# 隐私与联网事实清单（F2 查证）

> 用途：`flutter_app/assets/legal/` 下的《免责声明与使用条款》《隐私说明》《开源许可》只能引用本文已核实的事实，不得扩写。
>
> 查证时间：2026-12-03。查证范围：`flutter_app/lib/**`（Dart）、`flutter_app/android/app/src/main/**`（Kotlin/Java、manifest、资源）、`flutter_app/android/app/build.gradle.kts`、`flutter_app/pubspec.yaml`、`flutter_app/android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`。`legacy/`（旧 Compose 工程）不作为当前应用的运行事实来源。
>
> 路径记号：`bridge/` = `flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/bridge/`；`core/` = `flutter_app/android/app/src/main/{java,kotlin}/com/dayu/zhishui/`。

---

## 1. 应用访问的外部地址

### 1.1 服务网关（唯一的功能性联网目标）

| 事实 | 证据 |
|---|---|
| 应用的全部业务请求走同一个网关地址（`GATEWAY`），该地址由构建参数 `API_GATEWAY` 注入 `BuildConfig`，**仓库中不含真实域名**（`secrets.properties` 已 gitignore，模板值 `https://example.com/api/v1`）。 | `core/IlifeApi.java:27` `static final String GATEWAY = BuildConfig.API_GATEWAY;`；`secrets.properties.example:6` |
| 所有请求由 `IlifeApi` 用 `HttpURLConnection` 发起，每个请求自建线程；全工程只有它做网络 I/O。 | `core/IlifeApi.java:76-100`、`:742-760`；`grep openConnection` 仅命中 `IlifeApi.java:81,744` |
| 使用的路径（按功能归类）：`/captcha/`（图形验证码图片）、`/acc/login/code`（发送短信）、`/acc/login`（登录）、`/acc/view-info`、`/acc/stat`、`/acc/score/mission-lst`、`/acc/score/score-lst`、`/acc/score/acc-score`、`/acc/score/score-use`、`/acc/score/score-send`、`/acc/wallet/owner`、`/bill/lst-owner`、`/bill/view-full`、`/bill/save`、`/prd/lst`、`/trans/prepay/21`、`/ui/app/master`、`/dev/start`、`/dev/end`、`/dev/favo`。 | `core/IlifeApi.java:79,112-113,132,152-363,472-477,501,523-527,572-576,619,647` |
| 请求携带的内容：登录/短信时是手机号、图形码、短信码；其余请求带 `Authorization: <token>` 与设备号/账单号/页码等参数；请求头含客户端类型（`ApplicationType`）与版本号、`User-Agent: DayuZhishui/<版本> (Android)`。 | `core/IlifeApi.java:21-31`、`:104-114`、`:125-140` |
| 明文 HTTP 被禁止（`android:usesCleartextTraffic="false"`）。 | `AndroidManifest.xml:34` |

### 1.2 更新检查（GitHub）

| 事实 | 证据 |
|---|---|
| 检查新版本会请求 GitHub 的发布接口 `https://api.github.com/repos/<上游仓库>/releases/latest`；接口被限流（HTTP 403/429）时改为对 `https://github.com/<上游仓库>/releases/latest` 与对应 `releases/download/...` 发 `HEAD` 请求。 | `core/AppUpdates.kt:8-9,54-99`；`bridge/UpdateApiImpl.kt:77-96` |
| 仓库路径写死在代码中（R1 起的占位仓库 `dayu-zhishui/dayu-zhishui`，F9 校正）；更新检查在 R1–F9 暂停，恢复后请求头为 `User-Agent: DayuZhishui/<版本>`、`Accept: application/vnd.github+json`。 | `core/AppUpdates.kt:8-9,59-60` |
| 检查时机：应用启动与每次回到前台时按「自动检查更新」策略（关闭/每次打开/每天一次/每周一次）判断是否到期，到期才请求；用户也可在「我的 → 应用更新」手动检查。**应用内不下载、不安装 APK**，只把发布页交给系统浏览器。 | `lib/app/app_shell.dart:43,56-58,94-124`；`core/AppUpdates.kt:11-19`；`bridge/UpdateApiImpl.kt:56-70` |

### 1.3 由用户主动打开的外部页面（应用自身不发请求）

| 地址 | 何时 | 证据 |
|---|---|---|
| 上游项目地址（关于页「上游项目」行） | 「我的 → 关于 → 上游项目」 | `lib/l10n/strings_me.dart:164`；`lib/features/me/about_page.dart:211-217` |
| `https://afdian.com/a/liaoruo`（支持开发者） | 「我的 → 关于 → 支持开发者」 | `lib/l10n/strings_me.dart:173`；`lib/features/me/about_page.dart:147-153` |
| 新版本发布页 `https://github.com/<上游仓库>/releases/tag/<版本>` | 检查到新版本后点「前往下载」 | `core/AppUpdates.kt:48`；`bridge/UpdateApiImpl.kt:56-70` |
| 任意 `http(s)` 链接 | 上述三个入口都走 `openExternalUrl`，由系统浏览器打开 | `bridge/UpdateApiImpl.kt:56-70` |

这些链接打开后访问的是 GitHub / 爱发电，其内容与请求由浏览器发起，不属于本应用的联网行为。

### 1.4 不会发生的联网

| 事实 | 证据 |
|---|---|
| 不访问任何图片、字体、图标 CDN：Dart 无 `NetworkImage`/`Image.network`/`FontLoader`，`pubspec.yaml` 未声明任何静态资源或字体，图标来自 Material Icons（随包内置）。 | `grep 'https?://|NetworkImage|FontLoader' lib/` 仅命中注释与两个关于页链接；`pubspec.yaml:61-97` 资源与字体段全部注释 |
| Dart 层不使用 `dart:io` / `dart:html`，不存在绕过通道的直连。 | `grep "^import 'dart:(io|html|js|isolate)"` 在 `lib/` 无命中 |
| 扫码（Quickie）使用随包内置的 ML Kit 条码模型（`quickie-bundled`），不下载模型、不上传图片。 | `android/app/build.gradle.kts:133`；APK 内含 `libbarhopper_v3.so`（会话 9 记录） |
| 工程中不存在 WebView 组件或其依赖。 | `AndroidManifest.xml` 无 WebView 相关组件；`lib/` 无 `webview` 依赖（`pubspec.yaml:30-42`） |

---

## 2. 本地保存的数据与位置

全部数据位于应用私有存储（`/data/data/com.dayu.zhishui/`，不可被其他应用读取），未启用系统备份（`android:allowBackup="false"`，`AndroidManifest.xml:33`）。

### 2.1 原生 SharedPreferences（Kotlin/Java 核心）

| 存储文件 | 内容 | 证据 |
|---|---|---|
| `accounts_cfg` | 账号列表（键 `accounts`，JSON）：每个账号的手机号（完整）、`token`（历史登录凭据，若有）、`appToken`（设备控制登录凭据）、`uid`、`eid`、`name`、当前设备号、记住的设备号列表、服务器返回的设备名称、用户设置的设备别名；键 `current_phone`：当前账号；键 `migrated_v3`：迁移标记。 | `core/AccountStore.java:18-21`、`core/Account.java:18-30,38-53` |
| `water_cfg` | 旧版单账号配置（仅用于一次性迁移到 `accounts_cfg`；迁移后不再写入）。 | `core/AccountStore.java:23,109-133`；`core/WaterApi.java:10`（同名字符串常量，无读写） |
| `usage_history_v1` | 每个账号的本地用水账本（按天汇总金额、去重后的账单指纹、最近同步水位），键名 `account_<账号摘要>`；账号摘要为不可逆散列。 | `core/ui/UsageHistoryStore.kt:24,38-59,170-205` |
| `water_usage_settings` | 是否显示预估水量（`visible`）、金额与水量兑换比例（`amount_yuan`、`volume_ml`，默认 0.16 元 / 500 ml）。 | `core/WaterUsageSettings.kt:9-23` |
| `auto_tasks` | 自动积分任务开关（`enabled`）与每日执行时间（`minute`）。 | `core/AutoTasks.kt:15-27` |
| `task_risk_consent` | 积分任务风险提示是否已确认（`confirmed`）。 | `core/TaskRiskConsent.kt:8-11` |
| `app_updates` | 自动检查更新策略（`policy`）与上次尝试时间（`last_attempt`）。 | `bridge/UpdateApiImpl.kt:23,33,51,74,78` |
| `appearance_settings` | 旧版主题偏好（`theme_mode`、`dynamic_color`）；Flutter 界面已不读取，但键保持不动以免覆盖安装丢数据。 | `core/ThemeSettings.kt:18-20`；PROGRESS D14 |

### 2.2 Flutter SharedPreferences（`shared_preferences` 插件，宿主的 Flutter 数据目录内）

| 键 | 内容 | 证据 |
|---|---|---|
| `flutter.theme.mode` / `flutter.theme.dynamic_color` / `flutter.theme.seed_color` | 界面外观：深浅色模式、是否动态取色、种子色。 | `lib/theme/theme_settings.dart:67-71,78-93` |
| `flutter.wallet.pending_recharge.<账号摘要>` | 待核对的充值订单号（仅在本机记录，付款核对完成或失败后清除）。 | `lib/data/pending_recharge_store.dart`；PROGRESS D41 |
| `flutter.legal.consent_version` / `flutter.legal.consent_at` | 使用须知同意记录：已同意的条款版本与同意时间（本次 F2 新增，仅存本机）。 | `lib/features/legal/consent_store.dart` |

### 2.3 不落盘的数据

| 事实 | 证据 |
|---|---|
| 登录状态（有效/已失效/未检测）只在进程内保存，退出应用即丢失，下次启动重新检查。 | `core/LoginStatusStore.kt`（内存 `StateFlow`，无 SharedPreferences） |
| 任务运行进度与运行记录只在进程内保存，进程结束即清空。 | `core/TaskRunRepository.kt` |
| Dart 不持久化手机号、短信验证码、token；复制登录信息只在用户二次确认后写入系统剪贴板，不写日志、不写入本地文件。 | `lib/features/me/me_controller.dart:158`；`bridge/AccountApiImpl.kt:120-130`；`grep Clipboard` 仅此一处调用 |
| 短信验证码、图形码、密码没有专门存储；图形验证码图片只用于本次显示。 | `bridge/LoginApiImpl.kt:21-40` |

---

## 3. 统计、崩溃上报与第三方 SDK

| 项目 | 结论 | 证据 |
|---|---|---|
| 行为统计 / 埋点 | **无**。代码中不存在统计 SDK 或上报调用。 | `grep 'analytics|tracking|umeng|bugly|firebase|sentry'`（Dart 与 Kotlin）无命中；依赖清单见 `android/app/build.gradle.kts:122-136`、`pubspec.yaml:30-55` |
| 崩溃上报 | **无**。未集成崩溃采集服务；崩溃信息仅由 Android 系统在本机记录（用户可自行查看/上报），应用不上传。 | 同上 |
| 广告 | **无**。 | 依赖清单无广告 SDK |
| Flutter 插件（`GeneratedPluginRegistrant.java`） | 仅 3 个：`dynamic_color`（读取系统壁纸色调，本地）、`jni`（Java 互操作）、`shared_preferences_android`（本地存储）。三者都不联网。 | `flutter_app/android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`；`pubspec.yaml:30-42` |
| Android 依赖 | `androidx.core`、`kotlinx-coroutines-android`、`desugar_jdk_libs`（核心）；`alipaysdk-android`（支付宝支付，见下）；`quickie-bundled`（扫码，见下）。 | `android/app/build.gradle.kts:122-136` |
| 支付宝 SDK | 仅用于用户主动发起的「充值」：拉起支付宝完成支付。应用向服务网关创建订单并获取支付串，支付过程发生在支付宝客户端/H5，余额与订单状态由网关返回。**不涉及登录信息外泄到开发者**。 | `bridge/WalletApiImpl.kt:151-231`；`AndroidManifest.xml:19-20`（包可见性声明） |
| 扫码 SDK（Quickie + ML Kit 条码模型，随包内置） | 只用相机识别二维码，不下载模型、不上传图像。 | `bridge/ScanApiImpl.kt:26-129`；`android/app/build.gradle.kts:133` |

---

## 4. 申请的权限与用途

来源：`AndroidManifest.xml:5-16`（与旧版一致，F2 未新增权限）。系统设置中能看到、或安装时会展示的运行时/特殊权限见"用户是否会看到"列。

| 权限 | 用途（代码依据） | 用户是否会看到申请 |
|---|---|---|
| `INTERNET` | 访问服务网关与 GitHub 更新接口。 | 否（安装时自动授予） |
| `CAMERA` | 「添加设备 → 扫码添加」拍摄二维码。只在点扫码时申请。 | 是 |
| `POST_NOTIFICATIONS` | 接水进度/结果、积分任务进度的通知栏提示。在启动设备、运行任务、开启自动任务时申请（Android 13+）。 | 是 |
| `FOREGROUND_SERVICE`、`FOREGROUND_SERVICE_DATA_SYNC` | 接水监测（`WaterService`）与积分任务（`TaskForegroundService`）以前台服务运行，接水中退到后台仍继续。 | 否（安装时授予，系统状态栏显示进行中） |
| `RECEIVE_BOOT_COMPLETED` | 「自动任务」开启后，开机/应用更新/时间变更时恢复每日闹钟；只恢复计划，不立即执行任务。 | 否 |
| `SCHEDULE_EXACT_ALARM` | 自动任务在设定时间精确触发。 | 是（跳转系统「闹钟与提醒」页授权） |
| `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | 自动任务在省电策略下按计划触发。 | 是（跳转系统电池优化页授权） |
| `WAKE_LOCK` | 前台服务与闹钟在锁屏/休眠时完成请求。 | 否 |
| `android.hardware.camera`（`required="false"`） | 声明相机为可选硬件，不阻止无相机设备安装。 | 否 |
| `BIND_QUICK_SETTINGS_TILE` | 快捷设置磁贴（`WaterTileService`）由系统绑定。 | 否 |

补充事实：

- 不申请定位、读取相册/文件、读取通讯录、读取短信、无障碍、设备管理员、安装未知应用等权限。
- 扫码页 `QRScannerActivity` 无导出（`exported="false"`）；磁贴服务是唯一导出的组件，并受系统权限保护（`AndroidManifest.xml:94-104`）。
- 不使用 `QUERY_ALL_PACKAGES`，只声明查询支付宝包名（用于拉起支付宝）。

---

## 5. 是否向开发者的任何服务器发送数据

**没有。** 应用不向本项目开发者（以及任何第三方统计/推送/崩溃服务）发送任何数据。

- 应用发起的所有网络请求只到达两类地址：① 用户所使用服务提供方的网关（地址由构建参数注入）；② 用于检查更新的 GitHub 发布接口/发布页。二者都不是开发者自建服务器。
- 「支持开发者」只提供一个爱发电主页链接，由用户在浏览器自行打开；应用不写入、不上报任何数据。
- 开发者的唯一接触点：应用内的 GitHub「开源地址」与「前往下载」链接，由用户手动点击后在浏览器中打开。

---

## 6. 安装包与签名

- 仅发布 `arm64-v8a`（Android 13 / API 33 及以上），`applicationId` 为 `com.dayu.zhishui`。
- APK 使用发布方持有的签名证书签名；应用不使用该签名做任何联网校验之外的事情。

---

## 7. 结论摘要（供协议正文引用）

1. 联网目标：服务提供方网关（业务）、GitHub（更新检查）；主动打开的外部页面：GitHub 项目页/发布页、爱发电主页。
2. 数据保存：全部在本机应用私有目录，无系统备份；账号、凭据、设备、统计、设置、同意记录。
3. 不上传：不向开发者或其选择的任何第三方统计/崩溃服务上传数据。
4. 权限 9 项 + 相机可选特性；其中相机、通知、精确闹钟、忽略电池优化四项需要用户授权。
5. 第三方 SDK 仅支付宝（用户主动支付）与扫码模型（随包内置，不联网）。
