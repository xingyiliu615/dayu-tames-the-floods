# 进度与交接

## 总览
- [x] 会话0 基线与勘察
- [x] 会话1 Flutter 宿主骨架
- [x] 会话2 Pigeon 通道层
- [x] 会话3 设计系统与主题
- [x] 会话4 应用外壳 + 首页
- [x] 会话5 我的 + 账号 + 登录
- [x] 会话6 任务页
- [x] 会话7 设备添加、额度详情（钱包/积分）、消费记录
- [x] 会话8 原生周边（小部件/磁贴/通知/图标/启动页）
- [x] 会话9 清理、回归、发布构建
- [x] F0（阶段二）CORE/UI 划分文档与功能对等审计（只写 docs/，不改源码）
- [x] F1（阶段二）去掉「积分登录」，统一为单一「登录」
- [x] F2（阶段二）首次启动免责声明与协议 + 可跳过的登录引导
- [x] F3（阶段二）悬浮底栏 + 页面切换动画
- [x] F4（阶段二）Material 3 动效体系（按钮形变、波浪进度、刷新指示器、状态过渡）
- [x] F5（阶段二）系统级实时状态展示（Android 16 Live Updates + 低版本降级）
- [x] F6（阶段二）品牌标识：碗 + 水滴、自适应图标/启动页/通知/磁贴/小部件/README/关于页
- [x] F8（阶段二）许可证、归属与合规：上游 MIT 保留、GPL-3.0 主许可、第三方声明、应用内许可页、权利方联系

## 已确认的环境与命令

### 版本基线（会话 0 记录）
- JDK 21（`C:\Users\xingy\.jdks\jdk-21.0.13.1+2`）；系统默认 Java 26 不用于构建。
- 原工程：Gradle 9.9.3（腾讯云镜像）、AGP 9.5.3、Kotlin（Compose 插件）2.4.0、Compose BOM 2026.05.01、compileSdk 37 / targetSdk 35 / minSdk 33。
- Flutter 侧：Gradle 9.5.0、AGP 9.3.1、Kotlin 2.4.20（Flutter 模板自带）。
- flutter --version：3.50.1 stable / Dart 3.14.0 / DevTools 2.61.0。
- flutter doctor：Android SDK 36.0.0（platform android-37）；cmdline-tools 缺失；license 状态未知（基础 license 文件已在）；模拟器 x86_64（ABI 含 arm64-v8a 转译）；`maven.google.com` 网络超时（已走镜像）。
- 原工程基线 `./gradlew testDebugUnitTest assembleDebug`：**BUILD SUCCESSFUL**（35s，46 tasks，含全部单测；使用当前工作区的未提交改动版源码）。

- Flutter 3.50.1 stable / Dart 3.14.0，位于 `C:\flutter`（因 github 连接被重置，改用 gitee 镜像 `https://gitee.com/mirrors/Flutter.git` 克隆）。
- JDK：`C:\Users\xingy\.jdks\jdk-21.0.13.1+2`（构建前需 `JAVA_HOME` 指向它；系统默认 Java 26 不用于构建）。
- Android SDK：`C:\Users\xingy\AppData\Local\Android\Sdk`（platform android-37、build-tools 36.0.0；NDK 28.2.13676358 由构建自动安装）。
- 镜像（本环境 `maven.google.com` 被阻断）：Gradle 分发用腾讯云 `mirrors.cloud.tencent.com`；Maven 的 google/central/gradle-plugin 用阿里云 `maven.aliyun.com`。
- 验证命令（实际）：
  - `cd flutter_app && flutter pub get && flutter analyze && flutter test && flutter build apk --debug --target-platform android-arm64`
  - `cd flutter_app && flutter build apk --release --target-platform android-arm64`（需签名环境变量）
  - CORE 单元测试：`cd flutter_app/android && ./gradlew testDebugUnitTest`（需 `JAVA_HOME=JDK21`）
  - 核心一致性：`bash flutter_app/tool/check_core_unchanged.sh` + `bash flutter_app/tool/check_core_vs_tag.sh`（本机 bash 位于 `C:\Program Files\Git\bin\bash.exe`）
  - 原工程基线（会话 9 起在 legacy/）：`cd legacy && ./gradlew testDebugUnitTest assembleDebug`
  - 密钥检查：`git check-ignore -v secrets.properties` 有输出，且 `git log --all -- secrets.properties` 为空
  - 本机执行提示：`flutter` 需先把 `C:\flutter\bin` 加入 PATH，`JAVA_HOME` 指向 JDK 21；Gradle 用 `flutter_app/android/gradlew.bat`（F2 实测）。
  - F5 新增模拟器：`Medium_Phone_API_35`（android-35，Android 15 降级验证）、`Medium_Phone_API_36`（android-36 google_apis，36.0）、`Medium_Phone_API_36_1`（android-36.1 google_apis，16 QPR）、`Medium_Phone_API_37.0`（API 37）。置顶断言命令：
    `adb -s <serial> shell am instrument -w -e class com.dayu.zhishui.LiveUpdateNotificationTest com.dayu.zhishui.test/androidx.test.runner.AndroidJUnitRunner`
    （先 `adb install -r` 应用与 `dayu-zhishui-debug-androidTest.apk`，并 `pm grant com.dayu.zhishui android.permission.POST_NOTIFICATIONS`）。

## 决定记录（编号：决定 + 理由 + 日期）
- D1：`ui` 包的 `TaskLogFormatter.kt`/`UsageHistoryStore.kt`/`DashboardUiState.kt` 虽在 ui 包但零 Compose 依赖、且被 CORE 硬引用，当作「CORE 依赖」原样复制（保持 `com.water.widget.ui` 包名）。（2026-12-02）
- D2：CORE 的 `AppNotifications`/`WaterTileService`/`WaterWidgetProvider` 直接引用 Compose 的 `ConfigActivity`，新增最小占位 `com.water.widget.ConfigActivity`（空 Activity + 同名 `EXTRA_OPEN_WATER_RECOVERY` 常量，不进 manifest）；真实点击路由留会话 8。（2026-12-02）
- D3：使用 Flutter 模板自带的 AGP 9.3.1 / Kotlin 2.4.20 / Gradle 9.5.0，不沿用原工程 AGP 9.5.3 / Kotlin 2.4.0 / Gradle 9.9.3。（2026-12-02）
- D4：为通过离线/受限网络构建，Gradle 分发与 Maven 仓库改为腾讯云/阿里云镜像（仅下载源，版本号不变）。（2026-12-02）
- D5：不复制过期 UI 测试 `DashboardUiStateFactoryTest.kt`（其引用的 `DashboardUiState` 类已在原仓库更名为 `DashboardSummaryUiState`，属非 CORE 对应的 UI 层测试）。（2026-12-02）
- D6：采用 Pigeon 30.0.4（pub.dev 当前稳定版）。`@async` 生成 Kotlin `suspend` 函数；`@EventChannelApi` 生成事件流；pigeon 约束所有事件流方法必须集中在同一个 `@EventChannelApi` 类，故 `BridgeEventStream` 含 4 个方法。（2026-12-02）
- D7：bridge 需在 Kotlin 侧完成支付宝充值（B-017）与扫码（B-014），新增 `com.alipay.sdk:alipaysdk-android:15.8.16` + `com.github.T8RIN.QuickieExtended:quickie-bundled:1.18.1`（原工程 UI 依赖，迁移到 bridge）+ JitPack 仓库；构建配置同步更新。（2026-12-02）
- D8：`MainActivity` 改为继承 `FlutterFragmentActivity`（=FragmentActivity=ComponentActivity），以获得 `registerForActivityResult`（ActivityResultRegistryOwner）供扫码与相机权限；业务入口仍是同一 Flutter Activity。（2026-12-02）
- D9：通道 DTO 的 `accountId` 用 SHA-256(手机号)（不透明、不可逆、跨重启稳定）；手机号脱敏为 `138****8000`。token/盐值/完整手机号一律不进入 DTO。（2026-12-02）
- D10：金额沿用核心单位与精度：积分用 `int`（积分），元用 `String`（`String.format("%.2f")`），不自行换算为分。（2026-12-02）
- D11：B-004 Token 导入仅暴露只读探测 `LoginApi.inspectToken`（probeToken + `TokenImportResolver.inspect`）；`resolve` 写回 `AccountStore` 的入口按风险 #4 由会话 5 决定。（2026-12-02）
- D12：应用更新无进程内下载（仅「前往下载」跳浏览器），故 `UpdateStatusStream` 只推检查结果（非下载进度）。（2026-12-02）
- D13：许可证选择 [A]：复用/改写 FlClash 组件，项目整体改为 GPL-3.0。`LICENSE` 替换为 GPL-3.0 全文，新增 `NOTICE`（版权、FlClash 来源、派生文件清单），每个派生文件头保留来源注释；README 增加 GPL-3.0 与来源说明。（2026-12-03）
- D14：主题设置只在 Flutter 侧持久化（`shared_preferences`，键 `flutter.theme.*`）。理由：查阅 `docs/core-vs-ui.md`、`bridge-inventory.md` 与源码，`ThemeSettings` 只被旧 Compose Activity 读取，CORE/Service/Tile/Widget 均不读取；Flutter 已是唯一 UI，故不同步 `SettingsApi`，旧 `appearance_settings` 键保持不动（覆盖安装不丢旧数据；旧主题偏好不迁移）。（2026-12-03）
- D15：默认种子色取青蓝 `#0097A7`；动态取色默认关闭（开关可开）；纯黑是独立的 `AppThemeMode.black`，映射为 `ThemeMode.dark` + 纯黑 surface。（2026-12-03）
- D16：连续圆角使用 Flutter 3.50 内置 `RoundedSuperellipseBorder`（与 FlClash/prism_ui 同构），不引入第三方圆角包。圆角/间距/动效全部集中在 `lib/theme/app_tokens.dart`。（2026-12-03）
- D17：通用组件采用任务给定命名（CommonCard/InfoHeader/SectionTitle/ListItem/ListItemGroup/StatusChip/EmptyState/LoadingSkeleton/CommonBottomSheet/CommonDialog/SwitchListItem/MetricCard/AmountText）；数值取 FlClash v0.9.5 + prism_ui，`CommonCard`/`InfoHeader` 的 API 参考 v0.8.19。（2026-12-03）
- D18：字体使用 MD3 2021 type scale + 系统字体回退（不打包中文）；金额/指标统一 `FontFeature.tabularFigures()`。（2026-12-03）
- D19：debug 启动页改为「调试入口」（组件画廊 + Bridge Playground + 外观快速切换）；release 仍为占位页，会话 4 起由正式外壳替换。（2026-12-03）
- D20：Flutter 插件（如 `shared_preferences_android`）的 `buildscript` 硬编码 `google()/mavenCentral()`，会绕过工程镜像并卡在 `maven.google.com`。在 `flutter_app/android/build.gradle.kts` 的 `allprojects.buildscript.repositories` 先注入阿里云镜像；离线构建仅作应急，不写入常规命令。（2026-12-03）
- D21：路由不引入 `go_router`：与 FlClash 一致用 `MaterialApp(home: AppShell)` + 命名路由表 + `MaterialPageRoute`；预测性返回用 `PredictiveBackPageTransitionsBuilder`（Android）+ manifest 的 `enableOnBackInvokedCallback=true`。理由：FlClash v0.9.5 就是 `MaterialApp` + `Navigator`，不新增依赖；命名路由表为会话 8 的通知/磁贴深链留入口。（2026-12-03）
- D22：首页设备项不显示冷/热图标。核心 `Account`/`DeviceInfo`/收藏设备接口只提供设备号与名称，冷/热仅是旧版全局 `hot_did`/`cold_did`（早已迁移合并），逐台设备的冷热属性不存在；为避免猜测，每台设备统一用中性水滴图标，待核心提供字段再区分冷热。（2026-12-03）
- D23：删除设备可撤销，但只恢复本地记录：原生 `removeDevice` 同时取消服务器收藏，且没有恢复收藏的接口；撤销按「重新加入本地 → 恢复别名 → 恢复原默认设备」执行，Snackbar 明确写「仅恢复本地记录」。（2026-12-03）
- D24：设备状态事件新增 `DeviceStateRepository`（Pigeon 事件通道 + Fake），`HomeController` 订阅 `WaterControlState`；启停进行中由本地 pending 集合禁用按钮，事件确认后切换运行态。Fake 模式下 `FakeDeviceRepository` 与 `FakeDeviceStateRepository` 共享，启停会推送事件。（2026-12-03）
- D25：增加 `--dart-define=FAKE_SCENARIO=empty|error|slow`（配合 `USE_FAKE_DATA=true`）用于开发期手动验证首页状态；`FakeDeviceRepository` 新增 `stateful` 开关（默认关闭），保持会话 2 契约测试的无状态语义，debug 打开以模拟增删改。（2026-12-03）
- D26：首页账号标签优先取 `AccountApi.listAccounts` 中当前账号的 `maskedPhone`（只读），取不到时退回 `DashboardSummary.accountTitle`；额度/统计/设备仍以 `dashboardSummary` + `syncFavoriteDevices` 为准，设备同步失败时回退到 `dashboard.devices` 并显示可重试提示。（2026-12-03）
- D27：账号切换只放在「我的」页。切换/删除/登录成功后自增 `accountRevisionProvider`，首页 `HomeController` 监听后重新经 `AccountApi.dashboardSummary` 拉取；Dart 不缓存 token、不做账号逻辑。任务页（会话 6）与桌面小部件/磁贴由原生 `AccountStore` 保持一致。（2026-12-03）
- D28：重新登录入口按「用水登录 / 积分登录」区分，但只显示脱敏手机号（不把完整手机号从原生传进 Dart）；原 `LoginActivity` 会预填完整手机号，这里改为要求用户重新输入，以满足 AGENTS 的隐私约束。（2026-12-03）
- D29：Token 导入：原 Compose UI 没有导入入口（`AccountsActivity` 只有「复制登录信息」）。本次保留 `AccountApi.copyTokenToClipboard`（加二次确认），不新增导入 UI；`TokenImportResolver.resolve` 写回 `AccountStore` 的入口继续不暴露，B-004 保持只读探测。（2026-12-03）
- D30：动态取色可用性以 `DynamicColorBuilder` 是否返回 scheme 判断；不可用时开关禁用并显示「需要 Android 12 及以上」。种子色用 `CommonBottomSheet` 色板；深色三档映射 system/light/dark，纯黑开关映射 `AppThemeMode.black`（深色行仍显示为选中）。（2026-12-03）
- D31：水量设置的数值校验只在 Kotlin（`SettingsApi.saveWaterUsageSettings`）；Dart 不复制规则，保存失败直接展示桥返回文案。恢复默认 0.16 元 / 500 ml 沿用原 `WaterUsageSettingsDialog` 的按钮值。（2026-12-03）
- D32：应用更新新增 bridge 方法 `UpdateApi.checkUpdateIfDue`（把 `AppUpdateViewModel.checkAutomatically` 的到期判断留在 Kotlin）、`appVersion`、`openExternalUrl`；仍无进程内下载/安装，沿用「前往下载」跳系统浏览器（D12）。自动检查在 `AppShell` 启动/回前台触发，结果经 `watchUpdateStatus` 事件流（改为 replay=1）与返回值呈现。（2026-12-03）
- D33：debug/FAKE 数据新增内存账号状态（`FakeAccountStore`）与有状态 `FakeSettingsRepository`，便于在没有真实账号时手动验证登录、切换、删除、水量保存；正式构建仍全部走原生。（2026-12-03）
- D34：任务页「可运行账号数 / canRun / 摘要」全部沿用核心：bridge 新增 `TaskApi.taskOverview()` 复用 `TaskUiStateFactory.from`；Dart 不根据登录状态自行推断，也不计算积分。（2026-12-03）
- D35：运行记录在 bridge 侧结构化：`TaskRunTimeline` 观察核心 `TaskRunRepository.state.logs`，为每行补「首次出现时间」，并复用 `TaskLogFormatter.groupByAccount / isFailure / readableText` 生成 `TaskRunRecord`（脱敏账号、时间、结果、已核验积分）。Dart 不解析日志、不计算积分；时间只保留在进程内，日志清空即随批次清空。（2026-12-03）
- D36：风险提示完全沿用原 `TaskRiskDialog` + `TaskRiskConsent`：未确认时进入任务页即弹出；只能点「我已阅读并确认」；返回键/点外部不关闭；确认写入原生 `task_risk_consent`。Dart 在 `run()` 与通道 `RISK_CONSENT_REQUIRED` 两处防御，未确认绝不调用 `startTasks`。（2026-12-03）
- D37：任务页按「首次激活 + 回前台」加载/拉取：事件流由 `TasksController` 常驻订阅，回前台调用 `refresh()` 拉取 `currentTaskRun` 兜底（不依赖后台事件是否送达）；账号切换经 `accountRevisionProvider` 重新拉统计；`IndexedStack` 隐藏页用 `TickerMode` 关闭骨架动画，避免后台 Ticker 常驻。（2026-12-03）
- D38：debug/FAKE 新增 `FakeTaskRunRepository.simulateRun()`（运行中 → 频控等待 → 部分失败）与 `FakeTaskRepository(run:)`，仅在 `USE_FAKE_DATA=true` 时使用，便于无真实账号手动验收任务页；正式构建全部走原生。（2026-12-03）
- D39：额度详情采用「钱包 / 积分」分段合并，不保留两个独立 Activity 页面。理由：WalletActivity 的余额/产品/充值/订单核对/兑换与 ScoreActivity 的积分概览/明细可以按域拆开，入口仍是首页额度卡；原 ScoreActivity 的「接水消费」按任务 3 独立成消费记录页（首页统计卡入口），不构成功能丢失。积分兑换放在积分段（兑换目标仍选钱包），充值仍在钱包段。
- D40：会话 7 只扩展 bridge 适配层，不改 CORE：`DeviceApi.inspectDevice`（DeviceIdParser + 本地重复判断）、`ScanResult.permissionDenied` + `ScanApi.openAppSettings`、`AlipayResultData.orderId`、`RechargeCheckResult`、`WalletApi.loadExchangeOptions/exchangeQuote`、`ScoreApi.loadScoreOverview`、`BillRecord.waterText/parts`、`AccountSummary.hasAppToken`。Dart 只展示原生结果。
- D41：待核对充值订单持久化到新键 `flutter.wallet.pending_recharge.<accountId>`（仅 Flutter，独立键，不改任何旧 Kotlin SharedPreferences 键）；用于支付返回但核对失败/进程回收后仍能「查询本次充值结果」。清空时机与原文一致：付款成功、失败、取消或查询为终态时清除。
- D42：不引入 mobile_scanner / permission_handler：扫码继续复用 Quickie（B-014），相机权限被拒（含永久拒绝）由 `ScanResult.permissionDenied` 标记，页面给「去系统设置 / 重新尝试 / 改为手动输入」三选项；`openAppSettings` 用原生 Intent，不新增权限。
- D43：充值金额仍只来自服务端产品（原 WalletActivity 没有自由金额输入），Dart 不做金额换算；兑换档位、最大份数、合计积分与金额由 Kotlin `ScoreExchangeParser` / `money()` 计算，Dart 只展示与提交最终积分。
- D44：原代码没有「未安装支付宝」专属文案；支付宝 SDK 在未安装时会回退 H5 收银台。会话 7 不阻断该回退，失败时展示原生失败文案并补充「若未安装支付宝…已付款可查询订单」的操作提示；支付成功但核对失败时 bridge 返回 PROCESSING + 订单号，页面保留待核对按钮。
- D45：通知/磁贴/小部件的点击改为「带路由参数打开 MainActivity」，删除会话 1 的 `ConfigActivity` 占位类。用户确认走「直接改 3 个 CORE 文件的 Intent 目标」（选项 B），因此 `check_core_unchanged.sh` 对这 3 个文件改为**归一化后逐字节一致**：只抹掉 `MainActivity`/`ConfigActivity` 类名、`NativeRoutes.EXTRA_OPEN_WATER_RECOVERY` 归属、`.putExtra(NativeRoutes.EXTRA_ROUTE, NativeRoutes.ROUTE_HOME)` 与通知颜色行，其余任何逻辑改动仍会失败；脚本另加「CORE 中不得再有 `ConfigActivity.class/EXTRA_`」检查。冷启动由 Flutter `takeInitialEntry` 取走、热启动由 `onNewIntent` 经 `MethodChannel("com.dayu.zhishui/native_entry")` 推送；页面映射、未知路由兜底首页、回根页与恢复提示都在 Dart，提示文案逐字沿用 `ConfigActivity.kt:136`。（2026-12-03）
- D46：原生周边只在「样式 + 点击目标」层改动，文案与数据来源不变：小部件文本仍由 `WaterWidgetProvider.buildViews` 设置；通知渠道 ID/名称/重要性、`TaskNotificationTextFormatter` 输出、磁贴标签与状态机均未改。样式落点见 `docs/design-spec.md` §4。（2026-12-03）
- D47：小部件配色用三层资源：`values`/`values-night` 静态种子色兜底，`values-v31`/`values-night-v31` 用系统 Material You 色调（`system_neutral1_*`/`system_accent1_*`）。minSdk 33 使 v31 始终生效，静态层仅作预览/回退。卡片圆角 24dp、按钮胶囊、标题 15sp medium、状态 12sp，内容垂直居中。（2026-12-03）
- D48：通知统一 `smallIcon=ic_water_drop` + `setColor(@color/notification_accent)`；任务通知的颜色行加在 `TaskForegroundService.buildNotification`（第 4 个 CORE 文件，仅样式一行，已纳入 check 脚本白名单）。渠道文案与强度不变：改渠道名会改变用户已有渠道设置，且属「文案逻辑」。（2026-12-03）
- D49：新增 bridge `WidgetRefresh`：设备新增/删除/设为默认成功后发送标准 `APPWIDGET_UPDATE` 广播，补回原 `ConfigActivity.updateWidgets()` 的刷新时机（原 onResume 与 L381-423）；小部件触发条件、文案与数据来源均未改。仅发广播、不调用包内私有 `buildViews`，因此无需改 CORE。（2026-12-03）
- D50：应用图标改 Adaptive Icon（`mipmap-anydpi-v33`，含 Android 13+ `monochrome`），启动页用 Android 12+ SplashScreen API（`windowSplashScreenBackground/AnimatedIcon/IconBackgroundColor`）。framework 没有 `android:postSplashScreenTheme`（首次构建即报错），首帧后切 `NormalTheme` 仍由 Flutter embedding 的 meta-data 负责。（2026-12-03）
- D51：会话 9 完整性核对发现原 `MineTab` 的「自动任务」分组没有迁入 Flutter（仅 debug Playground 可调用）。补齐为二级页「我的 → 自动任务」（开关 / 每日时间 / 精确闹钟授权 / 忽略电池优化），读写与调度仍走核心 `AutoTasks`，新增 `SettingsApi.openExactAlarmSettings/openBatteryOptimizationSettings`。（2026-12-03）
- D52：补回原 `TaskScreen` 的「仅看失败」筛选（FilterChip + 「N 条失败记录」/「没有失败记录」文案），筛选只在页面内对 bridge 已结构化的 `TaskRunRecord.failure` 生效，不重新解析日志。（2026-12-03）
- D53：补回原 `WalletActivity` 缺用水登录时的「前往账户管理」按钮：额度详情页通过 `onOpenAccounts` 回调回外壳并切到「我的」页签；未从首页进入（深链）时不显示，避免凭空多一个入口。（2026-12-03）
- D54：补回 Android 13+ 通知运行时权限：新增 bridge `BridgePermissions`，在启动设备/任务成功（STARTED 或 ALREADY_RUNNING）后与开启自动任务时申请 `POST_NOTIFICATIONS`；拒绝时 Toast 逐字沿用 `ConfigActivity.kt:60`。原来只声明权限不申请，release 下任务/接水通知不会出现。（2026-12-03）
- D55：补回原 `ConfigActivity.onResume` 与 `observeTaskCompletion` 的刷新时机：首页监听生命周期，回前台且已有数据时静默刷新（2 秒去抖）；任务运行结束后自增 `accountRevisionProvider`，让首页/额度/钱包/消费记录重新拉取。仍不新增任何刷新按钮。（2026-12-03）
- D56：按用户确认，把原 Compose 工程整体 `git mv` 到 `legacy/`（app、src、根 Gradle 脚本与 wrapper、local.properties）；`check_core_unchanged.sh` 基线改为 `legacy/src/main`，新增 `check_core_vs_tag.sh` 对比 `pre-flutter` tag。CI 只构建 Flutter；`legacy/` 可单独 `./gradlew` 构建，但需自行放 `legacy/secrets.properties`。（2026-12-03）
- D57：删除 debug 专属的 Bridge Playground、组件画廊、debug 入口页、`placeholder_detail_page.dart` 与对应文案；release/debug 都不再有调试入口（不是靠 `kDebugMode` 隐藏）。`USE_FAKE_DATA` 仅保留为开发期 `--dart-define`，release 不设置时相关代码被常量折叠/裁剪。（2026-12-03）
- D58：Release R8 规则补回原工程的 ML Kit keep 规则（Quickie/CameraX），并在注释中记录 Pigeon（直接调用 + StandardMessageCodec，无反射/序列化）、CORE（无反射）、manifest 组件（AGP 自动 keep）、支付宝 SDK（自带 consumer 规则）的审查结论。（2026-12-03）
- D59：本机没有官方 release keystore，发布构建用临时测试 keystore 验证「可签名、可安装、R8 产物完整」；applicationId/versionCode/versionName/ABI/签名方式与原工程逐项一致，但「覆盖安装官方旧版」只能在 CI（固定证书 SHA-256 校验）或你本机用官方 keystore 验证。（2026-12-03）
- D60：CI PR 验证改为 Flutter（示例 secrets、`flutter analyze/test`、Kotlin CORE 测试、debug APK）；标签发布保持原触发规则、Secrets 名称、证书校验、R8 mapping、Release 附件命名与「已存在则不覆盖」逻辑，只把构建入口换成 `flutter build apk --release --target-platform android-arm64`。（2026-12-03）
- D61：「支持开发者」迁到关于页，只保留爱发电主页链接；原二维码海报 `reward_afdian.jpg` 未复制（`core-vs-ui.md:139` 已列为不复制的 UI 资源），不为了一个静态图新增打包资源。（2026-12-03）
- D62：中文本地化使用 `material_ui` 自带的 `GlobalMaterialLocalizations`（不新增 `flutter_localizations` 依赖），固定 `zh_CN`，时间选择器/返回语义等系统组件不再显示英文。（2026-12-03）
- D63：清理未使用依赖与资源：移除 `cupertino_icons`、模板占位 README、默认 launcher PNG（minSdk 33 下由 `mipmap-anydpi-v33` 自适应图标提供）与旧占位页文案。（2026-12-03）
- D65：F0 重建 `core-vs-ui.md`/`bridge-inventory.md` 时，字节比对基线取 `legacy/src/main`（原工作树内容，= 改造时实际复制的代码），`pre-flutter` tag 仅作参考。理由：tag 是提交态，比工作树少 1 个文件（`ui/WaterAdaptive.kt`）且有 17 个文件不同（其中 3 个 CORE 属会话 0 前既有改动），直接用 tag 会把既有改动误记为迁移引入。（2026-12-03）
- D66：bridge 清单改为「每个通道方法一条」编号 B-001~B-057（53 个 `@HostApi` 方法 + 4 个事件流），取代旧 B-001~B-049 的「按 UI 动作聚合」编号；旧 B-033~B-049 的逐条映射见 `docs/bridge-inventory.md` 附录，`bridge-coverage.md` 保留旧编号仅作历史记录。（2026-12-03）
- D64：AGP 9 下 `defaultConfig.ndk.abiFilters` 只过滤 Flutter 自身的 `libflutter.so/libapp.so`，不会过滤依赖 AAR 自带的 `jniLibs`（Quickie/ML Kit 会带入 v7a/x86_64）。release 在 `buildTypes.release.packaging.jniLibs.excludes` 显式排除非 arm64 目录：APK 从 36.9 MB 降到 27.8 MB，`lib/` 只剩 `arm64-v8a`。debug 不排除，保留 fat APK 供 x86_64 模拟器验证。（2026-12-03）
- D67：F0 结论：迁移对等性「无 UNACCOUNTED、无 P0」，但发现 2 条 P1 接线缺口（`StatsApi.refreshRecentWaterBills` 无页面调用；`WidgetRefresh` 缺少回前台/切换账号/改名/设备同步后的刷新时机）。本会话按任务要求只记文档、不修复；留待 F1 处理。（2026-12-03）
- D68（F1）：任务给的三条已知结论逐条核对源码后**全部成立**：① 两个旧入口都调用 `IlifeApi.login(..., asApp = true)`（`legacy/.../LoginActivity.kt:116,145`、`bridge/LoginApiImpl.kt:36,46`），且只写入 `account.appToken`（`LoginActivity.kt:173-175`、`LoginApiImpl.kt:62-64`）；② 积分接口只校验 Authorization（`LoginActivity.kt:17-22,115,144` 注释 + `ConfigActivity.kt:295` 的 `hasAppToken() || !hasToken()`），App token 已足够，积分登录只影响成功提示；③ 核心仍保留 `Account.token`（1,5 通道），任务侧 `TaskForegroundService.kt:265` 用 `useApp = !account.hasToken()`，`:359,:435` 同样在有 `token` 时优先用它。据此只改 UI/文案/展示映射。（2026-12-03）
- D69（F1）：账号卡只显示一个登录状态，Dart 把 CORE 的 `TokenValidity.label`（未检测/检测中…/有效/需重新验证/检测失败，请重试）映射为「有效 / 已失效 / 未登录」三种可操作语义，并保留「未检测」作为中性过渡态。理由：`LoginStatusStore` 是进程内状态，首次进入账号页必然先「未检测」再由自动检查落定；把未检测显示成「有效」会误导。CORE 的 `TokenValidity.kt` 不改。（2026-12-03）
- D70（F1）：Pigeon 契约**不动**：`AccountSummary.appLoginStatus/alipayLoginStatus`、`AccountLoginStatus.appStatus/alipayStatus`、`DashboardSummary.appLoginStatusText/alipayLoginStatusText`、`LoginPlatformEnum`、`LoginApi.login(platform)` 全部保留（登录请求参数/签名/通道标识禁止改动）；Dart UI 停止读取 `alipay*` 字段，Kotlin 适配层照旧映射。移除这些字段会牵动 Pigeon 生成代码、`AccountApiImpl`/`EventStreams`/Fake/契约测试，收益为零。（2026-12-03）
- D71（F1）：`bridge/LoginUiState.kt`（内含「用水登录/积分登录」文案）是会话 2 从 `ui/LoginUiState.kt` 逐字搬运的 BOUNDARY 纯逻辑，运行时无任何调用（只有 `LoginUiStateFactoryTest` 引用）。按 F1 范围不删不改，只在清单里标注为「不可见的死代码」，避免破坏 `core-vs-ui.md` 的逐字复制审计；如需清理应在专门会话连同文档一起处理。（2026-12-03）
- D72（F1）：账号菜单只保留一个「复制登录信息」，固定复制 App 凭据（原生 `copyTokenToClipboard(accountId, app=true)`，契约不变）。删除「复制积分登录信息」：历史 1,5 凭据 UI 不展示，也不应提供复制入口。（2026-12-03）
- D73（F1）：其它页面的「用水登录」文案一并统一为「登录」（首页未登录提示、额度详情缺凭据提示、消费记录空态/账号卡、bridge 的失败与摘要消息）；`ConfigActivity.kt:136` 的恢复提示改为「检查登录信息」，触发条件与行为不变。CORE 内的同类文案按禁令不改，列在「已知问题与风险」。（2026-12-03）
- D74（F2）：协议文本的事实来源固定为 `docs/privacy-facts.md`（逐条带文件:行证据）。文本放 `flutter_app/assets/legal/{disclaimer,privacy,licenses}.md`，文首写「条款版本」与「更新日期」，版本号 `2026-12-03-1` 同时是代码里的 `kLegalVersion`；`test/features/legal/legal_texts_test.dart` 校验两者一致、正文非空、并禁止「完全免责/已获授权」等表述与疑似 token/手机号。免责声明明确写「法律规定不得免除或限制的责任不受本条款限制」并强化积分任务风险（沿用 README 的「积分冻结/提示成功但未到账仍未解决」）。（2026-12-03）
- D75（F2）：未同意前不发任何请求的实现方式是**启动门禁**：`AppGate` 只在 `LegalStage.agreed` 时构建 `AppShell`，使用须知页与欢迎页阶段不创建首页/任务/我的页的任何 provider，因此 `checkUpdateIfDue`、`dashboardSummary`、`syncFavoriteDevices`、`checkLoginStatus` 等全部不会发生。没有在 Kotlin `AppUpdateClient`/`IlifeApi` 层加开关（那需要改 CORE，且会让「已同意」状态的判断散落在两处）。测试用 `NetworkSpy` 装饰 12 个 repository，断言同意前后两屏 `calls` 为空。（2026-12-03）
- D76（F2）：同意记录（`flutter.legal.consent_version` + `flutter.legal.consent_at`）用 shared_preferences 保存，判定为「无记录或版本不一致即需重新同意」（降级安装时记录版本更新也算需要同意）。读取与删除都同时尝试「完整键」与「去掉 `flutter.` 的键」：shared_preferences 写入时保留调用方键名、读取时再去掉一层前缀，两种写法在真实设备与测试内存实现的组合下都可能出现，双写/双删可避免「读不到 → 重复同意」或「撤回后仍读到旧记录」。**F2 未迁移**（现有 F2 之前安装的用户没有记录，会再走一次须知，这是刻意的）。（2026-12-03）
- D77（F2）：欢迎/登录引导页复用正式 `LoginForm`（短信全流程），「暂不登录，先看看」固定在底部、不随表单滚动；跳过与登录**互不绑定**（首页仍是未登录空态，「我的」页随时可登录）。登录成功也进入外壳，但不会自动切换任何账号规则（仍由原生 `AccountStore` 决定当前账号）。（2026-12-03）
- D78（F2）：「不同意并退出」的关闭方式是 Flutter `SystemNavigator.pop()`（结束当前 Activity），经 `AppExit` 接口注入，测试可断言调用次数；不需要新增权限或原生桥。返回键/AppBar 返回箭头都走同一个「不同意 → 二次确认 → 退出」流程，取消则留在本页继续阅读。（2026-12-03）
- D79（F2）：「撤回同意」= 删除本机同意记录 + 退出应用（`AboutPage` 的法律信息分组，二次确认，破坏性样式）。**不删除账号与设备数据**（与「清除数据」区分，文案已写明）；撤回后 `AppGate` 立即回到使用须知页。（2026-12-03）
- D80（F2）：法律文本用自带的极简 Markdown 渲染（`lib/features/legal/legal_markdown.dart`，支持标题/列表/引用/分隔线/粗体/代码以及把链接显示为「文字（网址）」），不引入第三方 Markdown 包：只有三份静态文档，可控排版更利于读屏；链接在未同意阶段不可点击（不打开任何外部页面）。（2026-12-03）
- D81（F2）：原生入口在「未同意」时仍可能联网的路径已审计并**按用户决定（选项 C）不在本会话修**：需要改 CORE（`TaskForegroundService.start`、`WaterService.start`）才能拦截，详见「已知问题与风险」F2 第 1 条与手动清单。F2 的承诺限定在「Dart 侧未同意前零请求」。（2026-12-03）
- D82（F2）：需求中的「删除账号」在 F2 前已存在（「我的 → 账号 → 删除账号」二次确认，原生 `AccountStore.remove`），F2 只在隐私说明里如实描述，未新增功能；未登录首页/各页空状态与「我的」页原有的登录入口即可满足「跳过后仍可登录」。（2026-12-03）
- D83（F3）：许可证与复用：浅克隆 PiliPlus（commit `217fb54f51f6764176319bbdedab2a7522d75401`，Release 2.2.1）到本机临时目录确认 `LICENSE` 为 GPL-3.0；虽与项目整体许可兼容，但其 `floating_navigation_bar.dart` 文件头声明派生自 Flutter `NavigationBar`（BSD-3-Clause），且尺寸/指示器/默认色均为其自有取舍，因此**不复制代码**，只按视觉思路用官方 `NavigationBar` 重写。登记见 `docs/THIRD_PARTY_REUSE.md`。（2026-12-03）
- D84（F3）：底栏用 M3 `NavigationBar` + 外层 `SafeArea`/`Padding(16dp)`/`ClipPath(ShapeBorderClipper(AppShape.floatingNav))` 实现：栏高 64dp、圆角 28dp 连续圆角、外边距 16dp、底色 `surfaceContainer`、零阴影、无 surfaceTint；选中指示器 `secondaryContainer` 胶囊（`StadiumBorder`），`animationDuration` 200ms，图标 filled/outlined 按目标状态即时切换。M3 `NavigationBar` 没有 shape 参数，圆角只能靠裁剪（不用模糊/毛玻璃）。token 见 `docs/design-spec.md` §5。（2026-12-03）
- D85（F3）：内容不被遮挡的实现：`Scaffold.extendBody: true`，外壳把页面的底部 `MediaQuery.padding/viewPadding` 替换为「栏高 64 + 外边距 16 + 手势区 + 8dp」，并通过 `NavBarScope`（InheritedWidget）把同一数值给三个页签的 `ListView`/`CustomScrollView`；三个骨架屏同步，避免加载态与数据态底部错位。这样做而不是用 `bottomNavigationBar` 的自动 inset，是因为底栏是悬浮的、且要保证「滚到底时最后一项距栏上沿 8dp」。（2026-12-03）
- D86（F3）：页签转场用 `animations` 包（3.0.0，flutter/packages 官方）的 `FadeThroughTransition`，但**不**用其 `PageTransitionSwitcher`：后者按 key 替换子树，切换会重建页面、丢 State 并触发重新请求。改为自写 `TabFadeThrough`（`lib/app/tab_fade_through.dart`）：旧内容淡出到 0 → 中点换 `IndexedStack` 下标 → 新内容淡入并放大，总时长 300ms；`MediaQuery.disableAnimations` 时 0ms 直接切换。不用左右滑 `PageView`，避免与页面内手势冲突；返回栈与预测性返回不受影响（仍走 `MaterialPageRoute`/`PopScope`）。（2026-12-03）
- D87（F3）：无障碍直接复用 M3 的语义，不自造一套：`NavigationBar` 已给每个目的地 `role: tab` + 选中状态，位置说明由 `MaterialLocalizations.tabLabel` 生成（zh_CN 为「第 1 个标签，共 3 个」）。先前自写的 `Semantics(value: 「第 x 个，共 N 个」)` 会被合并语义覆盖、还会与官方文案不一致，已删除；`AppStrings.navBarLabel`/`navTabPosition` 随之移除。宽屏 `NavigationRail` 用 `NavigationRailLabelType.all`。（2026-12-03）
- D88（F3）：实现过程中发现本机 `flutter test` 曾用**过期的增量 dill**（`build/test_cache/**/*.cache.dill.track.dill`）编译，导致「改了源码但测试仍按旧代码跑」。确认方法是临时写入未定义符号（立即报编译错）与改名副本对照；清理 `build/`、`.dart_tool/` 后恢复。后续若遇到「改动不生效」先删这两个目录，再怀疑代码。另：Flutter 的 Vulkan/Impeller 渲染不走 Android hwui，`dumpsys gfxinfo` 统计为 0 帧，帧耗时只能靠 VM Service timeline / DevTools 读取。（2026-12-03）
- D89（F4/SDK 查证）：Flutter 3.50.1 的 Material 库由 `material_ui` 1.12.0（flutter/packages 官方包）提供。**已有** M3 Expressive 的动效 token（`lib/src/generated/motion_defaults_m3e.g.dart`、`Springs`）、形状 morph（`MaterialShapeBorder` + `MaterialShapes`，`material_shape_border.dart:16-130`）、M3E 按钮样式（`button_style.dart` 的 `StyleVariant.material3Expressive`，`elevated_button_defaults_m3e.g.dart:247-305` 给出胶囊↔12/16dp 的选中形状）；**没有**波浪进度指示器和 M3E loading 指示器（`progress_indicator.dart` 只有 Classic，跟踪 issue：https://github.com/flutter/flutter/issues/184945 、https://github.com/flutter/flutter/issues/184089 、https://github.com/flutter/flutter/issues/168813）；`RefreshIndicator` 仍是官方当前形态（M3 配色/尺寸，尚未变成 M3E loading 形状）。结论：形状变形用 SDK 官方 token（1000dp 胶囊 ↔ 16dp 连续圆角），波浪进度自写；刷新继续用官方 `RefreshIndicator`。（2026-12-03）
- D90（F4/波浪实现选型）：按要求评估 pub.dev 候选（2026-12-03 查询 pub.dev API）：`material3_expressive_loading_indicator` 0.1.2（MIT，1,245 下载/30 天，3 版本，依赖 `material_new_shapes`，**发布包 28.6 MB**）；`m3e_core` 1.1.6（MIT，4,383 下载，19 版本，但依赖 7 个：meta/motor/material_ui/vector_math/path_drawing/material_color_utilities，体积与职责都超出「一个小进度条」）；`m3e_progress_indicator` 1.0.1（MIT，275 下载，5 版本，依赖 `material_ui`，0.09 MB）；`progress_indicator_m3e` 0.1.1（MIT，1,900 下载，2 版本，依赖 `m3e_design`）；`expressive_loading_indicator` 0.0.1（MIT，13,829 下载，但单版本 0.0.1、无仓库地址）；其余 `expressive_m3`/`expressive_wavy_progress`/`m3xpressive_indicators` 均 <60 下载、单人维护。没有同时满足「维护活跃、成熟、体积小、许可证宽松」的候选（按用户优先级：SDK > Flutter 团队 > 成熟第三方 > 自写）。故自写 `WavyProgressIndicator`（约 300 行含语义与省电），**未复制任何第三方代码**；规格取 Material Design 3 Progress indicators（https://m3.material.io/components/progress-indicators/overview）与 Compose `LinearWavyProgressIndicator` 的行为描述。（2026-12-03）
- D91（F4/token）：动效时长、曲线、降级规则统一到 `lib/theme/motion.dart` 的 `AppMotion`；`AppDurations`/`AppCurves` 保留为转发别名，`app_tokens.dart` 用 `export` 继续暴露，避免改 20 处 import。页面/组件不得写死 `Duration`/`Curve`。`AppMotion.resolve(context, token)` 在 `MediaQuery.disableAnimations` 时返回 0；`AppMotion.enabled` 同时要求 `TickerMode` 开启。（2026-12-03）
- D92（F4/按钮形变）：设备主按钮用显式 `TweenAnimationBuilder`，胶囊（`AppCorner.full`）↔ 16dp（`AppCorner.md`，取自 SDK M3E 中等按钮选中态形状），300ms、`AppMotion.emphasized`；请求进行中只在图标位换成同尺寸加载圈，可见文案始终两字（启动/停止），`minimumSize 104×48`，因此形变与状态切换都不改变按钮宽度、不挤动同一行控件；进行中的「启动中/停止中」只进无障碍标签（`Semantics.label`），不改变可见文案。动画期间不禁用点击，防重复点击仍由 HomeController 的 pending 集合决定（D24）。（2026-12-03）
- D93（F4/设备运行进度）：原生 `DeviceControlState`/`WaterControlSession` 只有 active/starting/deviceId，没有可用的进度或 ETA（已读 `WaterControlState.kt`、`bridge/EventStreams.kt`、`DeviceApiImpl.kt`），故设备运行用**不确定波浪进度**，放在设备号同一行的下方；行高由右侧 48dp 按钮决定（文案/进度总高 <48dp），进度出现或消失不会移动按钮。故意不做「已运行时长」计时：会引入每秒定时器，违反 AGENTS §F「静止页面无定时器」且收益低。（2026-12-03）
- D94（F4/任务进度）：任务页原来的 `LinearProgressIndicator` 换成不确定波浪进度，语义 label=「任务执行进度」、value=「进行中」。`WavyProgressIndicator` 支持确定模式（传入 value 即静态波形 + `n%` 语义），但当前通道没有可信的总量字段（`TaskLaneSnapshot.accountIndex/accountCount` 的语义未经核心确认，不猜测），因此应用内暂无确定进度调用点。（2026-12-03）
- D95（F4/刷新）：保留首页「下拉刷新」唯一入口，按 M3 当前形态配置 `RefreshIndicator`（primary / surfaceContainerHigh / 2.5dp / elevation 0 / 无按钮）；测试断言首页无 `Icons.refresh` 且下拉会触发一次 `dashboardSummary`。任务页的刷新保持不变，不与首页共用入口。（2026-12-03）
- D96（F4/二级页转场）：用官方 `animations` 3.0.0 的 `SharedAxisTransition`（horizontal，300ms）包成 `AppSharedAxisPageTransitionsBuilder` 注册到 Android 的 `PageTransitionsTheme`。预测性返回**不丢**：Flutter 的跟手预览只由 `PredictiveBackPageTransitionsBuilder` 的私有 observer 提供，这里用**公开 API**（`WidgetsBindingObserver.handleStartBackGesture/handleUpdateBackGestureProgress/handleCancelBackGesture/handleCommitBackGesture` → `PageRoute.handle*`，见 `flutter/lib/src/widgets/binding.dart:1162-1250` 与 `routes.dart:566-600`）写了一个 60 行的转发器，让 route.animation 跟手，从而 SharedAxis 跟手滑动；**未复制 framework 私有代码**。代价：跟手视觉是 SharedAxis 而非 Android 16 的 shared-element 规范（已在 widget 测试覆盖 start/update/cancel/commit）。（2026-12-03）
- D97（F4/其余动效）：设备增删用 `AnimatedList`（按 id 差分，插入展开/移除收起，250ms）；默认设备切换与选中态用 `CommonCard` 的隐式颜色+连续圆角动画（200ms）；额度/统计数字只在数值变化时播放一次 250ms 过渡（`AmountText`，非数值文案与首次出现不播）；任务状态图标用 200ms 缩放+淡入+底色过渡；骨架屏仍只在 loading 时脉冲，native OkHttp 15s 超时保证错误态替换骨架；二级页/弹窗/菜单等既有动画不变。（2026-12-03）
- D98（F4/触觉）：新增 `AppHaptics`（selection/lightImpact）；设备启动/停止成功与失败各一次 lightImpact，账号切换一次 selectionClick；通过平台 `HapticFeedback` 发送，系统关闭触觉时由平台忽略，不新增权限，也不额外读系统设置（Flutter 无跨平台查询 API，F3 风险 5）。（2026-12-03）
- D99（F4/性能取证）：按要求做了 profile 取证：`flutter build apk --profile --dart-define=USE_FAKE_DATA=true`（arm64，安装在 x86_64 模拟器的 native-bridge 上），用 VM Service timeline 的 `Frame` begin/end 取 UI 帧耗时、`PipelineItem` b→e 取 raster 帧耗时、`ext.flutter.profileWidgetBuilds/profileUserWidgetBuilds` 取重建次数（与 DevTools 帧图/重建统计同一数据源，DevTools UI 未在无头环境打开）。结果见 F4 第 5 节；**raster 在模拟器上 p50≈19–21ms，不能代表真机**，真机需另测。3 秒静止首页：0 帧、0 次重建；设备运行中退后台 3 秒：0 帧。（2026-12-03）
- D100（F5/Live Updates API 查证）：以官方文档为准（[Create live update notifications](https://developer.android.com/develop/ui/views/notifications/live-update)、[Notification.ProgressStyle](https://developer.android.com/reference/android/app/Notification.ProgressStyle)、[Builder#setRequestPromotedOngoing](https://developer.android.com/reference/android/app/Notification.Builder#setRequestPromotedOngoing(boolean))）。结论：置顶条件 = 标准样式（含 ProgressStyle）/ `POST_PROMOTED_NOTIFICATIONS` 普通权限 / `setRequestPromotedOngoing(true)`（或 `EXTRA_REQUEST_PROMOTED_ONGOING`）/ ongoing / 有 title / 无 RemoteViews / 非 group summary / 非 colorized / 渠道重要性 > MIN；运行时可用 `canPostPromotedNotifications()` 与 `hasPromotableCharacteristics()` 判断，`FLAG_PROMOTED_ONGOING` 表示已置顶；状态栏芯片短文本 <7 字符才完整显示，用户可在系统设置里按应用关闭实时更新。实现用 `NotificationCompat` 1.17.0（已随 `core-ktx` 引入）。(2026-12-03)
- D101（F5/版本结论）：`compileSdk` 已是 37（≥36），**无需升级**；`targetSdk` 保持 35。依据：AOSP `NotificationManagerService` 的置顶路径只检查 `POST_PROMOTED_NOTIFICATIONS`、`canBePromoted`、`hasPromotableCharacteristics()` 与渠道重要性，**不检查 targetSdk**；升到 36 会引入 Android 16 的 edge-to-edge 等行为变更，而 Live Updates 无额外收益。Flutter/AGP 无需变动。另据 AOSP 与本地 `android-36` SDK 核对：API 36.0 的 `android.jar` 没有 `POST_PROMOTED_NOTIFICATIONS` 常量与 `Builder#setRequestPromotedOngoing`，36.1 才补齐；故代码在 36.0 上静默降级，36.1+/37 走完整实时更新。AOSP 证据：[android-16.0.0_r1 Notification.java](https://android.googlesource.com/platform/frameworks/base/+/android-16.0.0_r1/core/java/android/app/Notification.java)（原型要求 colorized）与 [android-17.0.0_r1](https://android.googlesource.com/platform/frameworks/base/+/android-17.0.0_r1/core/java/android/app/Notification.java)（现行文档一致）。(2026-12-03)
- D102（F5/厂商方案）：**均不实现**。小米超级岛：官方指南存在，但需邮件申请「焦点通知权限」、联调需加入设备白名单，且查询/发送使用反射与 `miui.focus.param` 私有 extras（[小米开发指南](https://dev.mi.com/xiaomihyperos/documentation/detail?pId=2131)、[常见 Q&A](https://dev.mi.com/xiaomihyperos/documentation/detail?pId=2146)）→ 触碰「无需白名单、不依赖私有 API」红线。OPPO 流体云：需企业认证、联系 OPPO 确认、云侧 client_id/secret 与意图共享接入（[OPPO 接入准备](https://open.oppomobile.com/documentation/page/info?id=13572)）→ 非自助公开 API。三星 Now Bar：One UI 8 起直接读取 Android 16 Live Updates，无需单独 SDK；One UI 7 及更早无公开第三方接口 → 不单独实现，AOSP Live Updates 自动覆盖 One UI 8+。(2026-12-03)
- D103（F5/停止动作）：用户明确选择「真正关设备」。通知「停止」经 `WaterNotificationActions` 调用既有 `DeviceApiImpl.stopDevice`（同一段停止+查询逻辑，不复制判断、不发新请求）；成功后由 `WaterService.queryAfterManualStop` 继续查询账单，失败 Toast 并恢复原通知阶段。属用户批准的业务逻辑改动，已登记 allowlist。(2026-12-03)
- D104（F5/实时字段）：接水进行中服务端还没有本次金额与水量（只有结算后的账单），按用户选择显示「金额待结算」，仅在用户开启「显示预估水量」时追加「预估水量结算后显示」；已接水时长用通知原生 chronometer（`monitoringStartedAt`）展示，不新增每秒定时器/轮询。设备名从 `Account.deviceDisplayName` 只读解析，不使用手机号。(2026-12-03)
- D105（F5/任务进度与脱敏）：第 x/共 y 取 `TaskLaneState.accountIndex/accountCount`（单通道），多通道再补 `laneId/laneCount`；0 值钳到 1。短文本 ≤6 字符（单通道「2/5」、多通道「1/2」）。账号标签对 11 位手机号做脱敏，通知与公开版本都不出现完整号码。(2026-12-03)
- D106（F5/验证）：API 36.0 模拟器（`android-36` google_apis）无公开置顶 API：`pm grant POST_PROMOTED_NOTIFICATIONS` 报 Unknown permission、`canPostPromotedNotifications()` 恒 false，验证为普通通知降级；API 37（Android 17）模拟器用 instrumentation 断言 `hasPromotableCharacteristics()` 与系统实际打上的 `FLAG_PROMOTED_ONGOING`，两条通知均通过。API 36.1 的对照结果见 F5 第 5 节。(2026-12-03)
- D107（F6/选定方案）：用户选定「空碗 + 悬停水珠」作为应用 Logo，不再使用人物/跪地方向。图形全部手写，无文字，不引用学校、慧生活798 或第三方标识；纸色 `#F4EFE3` + 深青 `#00677D` + 种子色水珠 `#0097A7`，水珠上方到碗口留约 35px（1200 画布）表示「即将落下」。1024 源在 `docs/logo/explorations/bowl-drop.svg`，512 展示版在 `docs/logo/logo-512.svg`。(2026-12-03)
- D108（F6/自适应图标）：背景固定 `#00677D`，不再跟随 Material You 动态色；前景为纸色碗 + 深色碗内 + 浅青水珠（108dp，落在 66dp 安全区）；单色层为实心碗 + 水珠。理由：纸色前景在任意动态色上可能失去对比，品牌图标应稳定；`splash_icon_background` 同步固定。启动页底色仍保留浅/深色资源。(2026-12-03)
- D109（F6/小尺寸图标）：通知小图标保留「水滴」单形（`ic_water_drop`），不在 24dp 强塞整只碗；磁贴与小部件标题用 24dp 视口内 20dp 的碗+水珠（`ic_logo_mark`）。小部件预览用 `android:previewImage="@drawable/widget_preview"`（4×2 PNG，标题/按钮/状态与真实布局一致）；`previewLayout` 在 Pixel Launcher 上显示空白格，已移除。PNG 由 `render_widget_preview.py` 生成，不替代可编辑的 `widget_water.xml`。(2026-12-03)
- D110（F6/关于页）：关于页 Logo 徽章 56dp，纸色底，形状用与底部悬浮栏完全相同的 `StadiumBorder`（`app_shell.dart` 的 `_floatingBar`），1dp 种子色 35% 边框；内部 40dp 为 `logo-mark.png`。`StadiumBorder` 在 56dp 方形上呈圆形，与底栏胶囊的圆角语言一致；不是另写一个近似 28dp 的圆角。(2026-12-03)
- D111（F6/资产与边界）：`docs/logo/tools/export_logo.py` 从 `bowl-drop.svg` 生成 512 SVG/PNG、Android 矢量与应用内 PNG，非「位图唯一源」；新增 `flutter_app/assets/logo/` 并在 pubspec 声明。未改 applicationId、签名、存储键或 CORE；README 增加 512 展示图与 SVG 链接。(2026-12-03)
- D112（F6/验证）：`flutter analyze` 0 issue；`flutter test` **319 通过**（新增关于页 Logo 测试）；`flutter build apk --debug --target-platform android-arm64` 成功；Kotlin `testDebugUnitTest` BUILD SUCCESSFUL；`check_core_unchanged.sh` OK（34 个 CORE）；secrets 忽略/历史检查通过。API 37 模拟器核对启动页、桌面图标、最近任务、关于页浅/深色、快捷设置磁贴、小部件选择器预览；通知栏真实通知、系统主题图标开关因无真实设备/无主题图标开关，列入手动清单。(2026-12-03)
- D113（F8/上游核对）：`pre-flutter` 的 `LICENSE` 为 **MIT**，`Copyright (c) 2026 nocookies111`；上游基于 commit `86566185aac1138e80c49ff0267d42a18f3452ec`，日期 2026-10-22（v5.5.0 之后）。上游 README 说明非官方、无隶属/授权关系，致谢 QuickieExtended（MIT）与 miuix（Apache-2.0，旧 Compose 使用），并含「按现状提供」免责声明。上游 MIT 原文逐字节保存为 `LICENSE-MIT`（与 `pre-flutter:LICENSE` 的 Git blob 同为 `aa96fbe...`，`git diff` 为空）。(2026-12-04)
- D114（F8/许可证选项）：沿用 D13 的选项 A：项目整体 **GPL-3.0**，主 `LICENSE` 为 GPL-3.0 全文；上游 MIT 授权继续有效，`NOTICE.md` 说明两层授权。**按用户 2026-12-04 的决定，不新增个人版权行**；上游版权行与 MIT 全文保留、未删改。本节为常规工程实践记录，不构成法律意见；发布前如需要，请律师复核。(2026-12-04)
- D115（F8/第三方声明）：新增 `NOTICE.md`（完整版权/上游/FlClash 来源）与 `THIRD_PARTY_NOTICES.md`（逐项列 Dart、Android 原生、`third_party/material_3_expressive`、Alipay SDK、ML Kit 等许可证类型）；`NOTICE` 保留为兼容入口。`material_3_expressive` 1.2.3 为 MIT（Copyright (c) 2026 Paa Developments），源码在 `flutter_app/third_party/material_3_expressive/`，原样保留。(2026-12-04)
- D116（F8/应用内许可）：`third_party_licenses.dart` 通过 `LicenseRegistry` 登记上游 life-798、FlClash、material_3_expressive、QuickieExtended、Alipay SDK、AndroidX/Kotlin/CameraX、ML Kit、Flutter/Dart 与本项目；关于页「开源许可」打开 Flutter `LicensePage` 汇总 pub 包，另设「许可与来源」打开 `assets/legal/licenses.md` 项目级说明。许可证章节补全但**不提升同意版本**（仍为 `2026-12-03-1`），避免仅因许可说明更新而强制全体用户重新同意；页面更新日期写 2026-12-04。(2026-12-04)
- D117（F8/R1 与联系）：README「与上游项目的关系」、关于页「1.0.0 · 基于 life-798（MIT）修改」、CHANGELOG 起点说明完整；`check_rename.sh` OK。权利方联系按用户选择只放 GitHub Issues（`https://github.com/dayu-zhishui/dayu-zhishui/issues`，仓库占位，F9 校正），不在应用或 README 公开个人邮箱；收到通知后及时核实/处理。README 明确构建需自备 `secrets.properties`（参考示例文件），仓库不提供真实值来源。(2026-12-04)
- D118（F8/秘密审计）：`git ls-files` 无 `secrets.properties`、keystore/jks/p12；`git log --all -- secrets.properties` 与 keystore 历史为空；`-S SIGN_SALT/API_GATEWAY` 只命中构建配置键、`secrets.properties.example` 占位值与历史文档，没有真实值；未改写历史。**风险（仅记 PROGRESS，不写用户文档）**：Release APK 的 `BuildConfig` 内嵌 API 地址/签名盐值等参数可被反编译提取；是否公开发布 APK 由用户决定，发布前应假设参数可被读取并评估轮换/分发策略。(2026-12-04)
- D119（F8/验证）：`flutter analyze` 0 issue；`flutter test` **320 通过**（新增许可证页/许可与来源/联系入口测试）；`flutter build apk --debug --target-platform android-arm64` 成功；`check_core_unchanged.sh` OK（34 个 CORE）；`check_rename.sh` OK；`LICENSE-MIT` 与 `pre-flutter:LICENSE` diff 为空；API 37 模拟器打开关于页、Flutter 许可证页与「许可与来源」页，均正常。当前 Flutter 应用未打包服务方 Logo、服务方截图或第三方字体；`legacy/` 上游基线不参与默认构建。(2026-12-04)
- D120（P1/图标与赞助）：自适应图标前景/单色层的图形外接矩形改为 **50.00 × 48.80dp**（≤52×52dp，居中于 54,54），启动页复用同层时占所在圆直径 **69.44%**（≤70%）；由 `bowl-drop.svg` 的 `data-icon-mark-size="50"` 驱动 `export_logo.py`，不手改生成的 XML。移除关于页「支持开发者」入口、爱发电链接与文案、隐私说明/事实中的对应条目；仓库原本没有 `FUNDING.yml` 与二维码资源。`docs/logo/preview.png` 改为最终图形的圆形/圆角方形/水滴形 × 浅色/深色/单色预览。（2026-12-04）
- D121（P2/第三方提及）：P2 第 1 步判定存在明确声明的 GPL-3.0 派生源码（D13、`NOTICE.md`、`docs/THIRD_PARTY_REUSE.md`）。按用户 2026-12-04 的决定（选项 A）**保留 GPL-3.0 与必要署名**，只清理非必要提及；新增 `check_forbidden_terms.sh` + `docs/forbidden-terms-allowed.txt`（14 个必要声明文件）。不删除/改写历史。（2026-12-04）
- D122（F9/更新链路）：更新源改为 GitHub `xingyiliu615/dayu-tames-the-floods` 与 Gitee `liu-xingyi-starrr/dayu-tames-the-floods`（BuildConfig 注入）；自动模式两源各 8 秒超时、取版本更高者；语义化版本、预发布不提示、ETag 缓存、自动检查最多 24 小时一次。仅 `AppUpdates.kt` 一个 CORE 文件改写（F9 基线独立比对）；新增 bridge `UpdateDownloader`、下载进度事件流与 `UpdateApiImpl` 适配。应用内下载固定资产名 APK + `.sha256`，校验哈希/包名/版本/签名后交系统安装器。新增 `REQUEST_INSTALL_PACKAGES` 与非导出 `FileProvider`（用户 2026-12-04 批准）。（2026-12-04）
- D123（F10/发布流水线）：APK 命名统一为 `DayuZhishui-<version>-arm64-v8a.apk`，校验文件为同名 `.sha256`（内容 `hash  APK 文件名`），F9 与 CI 共用。GitHub Actions 只改名称/产物名/签名校验 Secret 与文档，逻辑保持；第三方 Action 固定到 commit SHA。Gitee 采用「GitHub 主 → Gitee 单向同步 + Release 附件」方案，脚本 `tool/publish_gitee_release.sh` 只用环境变量令牌并支持 `--dry-run`。发布清单、SECURITY、Issue 模板已补。**未生成 keystore、未设置 Secrets、未 push/打 tag/建 Release**。（2026-12-04）
- D124（仓库展示）：README 重排为「简介/功能/截图/下载/更新/上游关系/构建/结构/检查/隐私/许可证/致谢/联系」，补充真实截图、APK 命名与校验命令；CHANGELOG 改为 1.0.0 最终内容；新增 `CONTRIBUTING.md`、PR 模板与 `docs/REPO_METADATA.md`（GitHub/Gitee 简介、Topics、社交预览与改名注意事项）。仅文档，无代码变更。（2026-12-04）
- D125（P11/积分账号结论）：两个真实账号 A/B 只读对照证明，B 的 `/acc/view-info` 缺少 `useScore`、`mission-lst` 无 `accScoreRsp`、`acc-score` 在 1,1/1,5 与 2.0.83/2.0.178/3.1.9 下均返回「用户不存在积分信息」；A 同一套请求正常。结论：B 是账号侧未开通/无积分档案，不是客户端通道或版本问题；1,5 登录不再是待办方向。客户端改为读取 `useScore` 做任务前置检查，并用「未开通积分」文案。（2026-12-04）
- D126（P11/设备名）：A1 服务端可逆测试确认 `/dev/favo?remove=false` 后 `master.favos` 返回 `name`；A2 确认账单**详情**有 `dev.name`、账单列表通常为空，故 `addDevice` 收藏后同步 + `syncFavoriteDevices` 对缺名设备从详情回填；A5 给 `DeviceInfo` 增加 `alias`，撤销删除只恢复真别名，避免把「设备 xxxxxx」固化成别名。A3（二维码名称）未做：现有证据只证明二维码含设备 ID。（2026-12-04）
- D127（P11/停止状态）：运行态是本地监测会话，物理停止只能靠账单轮询。新增 `DeviceStopResult`（B2）区分成功/无会话/服务端拒绝/网络/登录失效；新增 `forceEndMonitoring` 复用 `ACTION_STOP_MONITORING`（B1），只结束本机监测、不发 `/dev/end`，页面二次确认；`DeviceControlState.accountId` + Dart 过滤（B4）修复切号后旧会话显示/静默停止；接水中删除账号被拒绝（B5）；启动遇 `ALREADY_RUNNING` 提供「结束并重试」。（2026-12-04）
- D128（P11/CORE）：`IlifeApi.serverNowMillis()` 用于账单时间窗，避免手机时钟偏差漏单；`scoreLstWithToken` 增加 `useApp` 重载，积分明细与 token 通道一致；`WaterService` 在 STARTING 阶段强制结束也释放 reservation。两个 CORE 文件与 `tool/core-baseline-p11/` 逐字节比较，已登记 allowlist。（2026-12-04）
- D129（P11/未做）：C4 历史 1,5 token 导入涉及敏感凭据与额外 UI，按用户要求单独审批；B3 未改 CORE 的 10 分钟查询窗口，用 B1/B2 兜底；B6 未放宽 `cata=6`，只改服务端时间；自动任务仍由 CORE 直接启动，绕过任务页前置检查；真机 `/dev/start`/`/dev/end` 涉及出水/费用，未执行。（2026-12-04）
- D130（P11/验证）：flutter analyze 0；flutter test 329；Kotlin 单测成功；debug APK 成功；core/tag/rename/forbidden/icon/secrets 检查通过；API 35 模拟器端到端验证 B 的任务禁用与设备名回填、A 的积分/额度显示；测试后 `pm clear` 并删除临时文件/截图。（2026-12-04）
- D131（P11.1/代签到可行）：最初用本机时钟计算 30 秒桶，A/B 直接请求 `/acc/score/score-send` 均返回 `code=-1 验签失败`；改用 HTTP `Date` 的服务端时间桶后，B 的签到返回 `code=0`，`acc-score` 随即返回 `code=0`、`valid=5/total=5`，B 的积分档案被创建。结论：App 内一键签到可行；实现 `ScoreApi.activatePoints()`，先发 1,1/3.1.9 请求校准 `IlifeApi` 时间偏移，再复用 `DailySignInPlanner` + `scoreSendSignIn`。`useScore` 在 B 激活后仍缺失，证明它不是积分档案开关；任务预检已改用 acc-score。（2026-12-04）
- D132（P11.1/引导 UX）：`DashboardSummary.pointsKnown/pointsEnabled` 区分“网络没拿到”与“明确未开通”；首页常驻卡片 + 每账号 7 天最多一次自动底部引导（`flutter.points.prompt.<accountId>`）；底部引导提供一键开启/去官方/我已签到重检/稍后；一键失败可去官方，重检失败可重新登录当前账号；`ScoreApi.openOfficialApp` 只加两个 `<package>` 可见性声明，不新增权限/导出组件。（2026-12-04）
- D133（P11.2/UI 层级）：按 MD3 color roles 把页面设为 `surface`、底栏 `surfaceContainer`、卡片 `surfaceContainerHigh`（原 `surfaceContainerLow`，提高一档；官方 filled card 为 `surfaceContainerHighest`，取 High 避免大面积最高对比），底栏加 `outlineVariant` 1dp 描边；`HomeQuotaCard` 已是 High，`CommonCard` 统一后卡片层级一致。版本升 `1.1.0`（versionCode 3）。依据：MD3 Navigation bar container=`surfaceContainer`、filled card container=`surfaceContainerHighest`；纯黑主题由 `toPureBlack` 保持层级。（2026-12-04）


## 会话 9：完整性核对（原功能 → 新位置）

> 方法：逐条对照 `docs/bridge-inventory.md`（B-001~B-046）、`docs/feature-checklist.md`（13 组）与 `legacy/src/main/kotlin/com/water/widget/` 下的原 Compose 页面，再与实际 Dart 页面/组件核对。「入口数」指用户可点的 UI 入口；`1` 表示全应用唯一。

### A. 首页（原 `ui/DashboardScreen.kt` CONTROL 页签 / `ConfigActivity.kt`）

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 额度卡（额度、构成、未登录文案） | `lib/features/home/widgets/home_quota_card.dart` | 1 | 整卡进额度详情；只读脱敏账号 chip，不可切换（D27） |
| 消费统计 今日/本月/本年 + 水量 + 估算说明 | `lib/features/home/widgets/home_metrics_section.dart` | 3（同一目标页） | 三张卡都进消费记录；说明在信息图标 |
| 设备列表 / 默认设备 / 空态 | `lib/features/home/widgets/home_device_section.dart`、`home_device_tile.dart` | 1 | 默认=选中底色+图钉，无文字标签 |
| 设备启动 / 停止 | `home_device_tile.dart` + `home_controller.dart` | 1 | 进行中禁用+进度；失败原生文案 Snackbar |
| 设备菜单：设为默认 / 改别名 / 删除 | `home_device_tile.dart` 溢出菜单 + `home_page.dart` | 各 1 | 删除二次确认 + 撤销（仅恢复本地，D23） |
| 同步设备名称 | 首页下拉刷新 `home_controller.refresh()` → `DeviceApi.syncFavoriteDevices` | 1 种手势 | 原「同步设备」按钮按 UI_SPEC 移除；刷新同时更新额度/统计/设备 |
| 首页刷新 | 下拉刷新（`RefreshIndicator`） | 1 种手势 | 无刷新按钮 |
| 回前台自动刷新 | `home_page.dart` 生命周期 → `HomeController.refresh()` | 自动 | 本次补回（D55），2 秒去抖 |
| 未登录/未完成用水登录/无设备提示 | `home_notice.dart` + `home_page.dart` | 1 | 未登录为整页空态（刻意简化） |
| 接水失败恢复提示 | `app/app_shell.dart`（`NativeEntry.waterRecovery`） | 1 | 文案逐字沿用 `ConfigActivity.kt:136` |
| 启动/停止/别名/删除反馈 | `home_page.dart` SnackBar | 1 | 文案来自原生结果 |
| 通知权限申请（Android 13+） | `bridge/BridgePermissions.kt` | 自动 | 本次补回（D54），含拒绝 Toast |
| 冷/热图标 | 统一水滴图标 | — | D22：核心无逐设备冷热属性，不猜测 |

### B. 任务（原 `ui/TaskScreen.kt`、`TaskRiskDialog.kt`）

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 风险提示（不可关闭、落盘） | `lib/features/tasks/widgets/task_risk_dialog.dart` + `tasks_page.dart` | 1 | 文案逐字沿用 |
| 运行今日任务 / 进度 / 逐账号状态 | `task_status_card.dart`、`tasks_controller.dart` | 1 | 频率限制说明沿用 |
| 已确认积分 / 未确认提示 | `task_status_card.dart` | 1 | 不暗示必到账 |
| 运行记录按账号分组 + 展开/收起 | `task_record_card.dart` | 1 | 时间+结果+已核验 Chip |
| 仅看失败筛选 | `tasks_page.dart` FilterChip | 1 | 本次补回（D52） |
| 空态 / 加载 / 错误 | `tasks_page.dart` | 1 | 四态齐全 |
| 任务完成刷新首页额度 | `tasks_controller.dart` → `accountRevisionProvider.bump()` | 自动 | 本次补回（D55） |
| 任务运行中的通知 | 原生 `TaskForegroundService` | 原生 | 逻辑不变 |

### C. 我的 / 账号（原 `ui/DashboardScreen.kt` MINE 页签、`AccountsActivity.kt`、`AccountsScreen.kt`）

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 当前账号卡 | `lib/features/me/widgets/current_account_card.dart` | 1（只读） | 头像+脱敏号+两个状态 Chip（F1 起改为 1 个登录状态，见 F1 节） |
| 切换账号 | `me_page.dart` 账号列表单选 | 1 | 全应用唯一；旧版顶栏/卡片/对话框三处已收敛 |
| 添加账号 / 短信登录 | `me_page.dart` → `features/login/login_page.dart` | 1 | 标题按钮与空态按钮互斥 |
| 每个账号的用水/积分状态 + 重新登录 | `account_tile.dart` | 每通道 1 | 只带脱敏号，不预填完整号码（D28） |
| 检查登录状态 | `account_tile.dart` 溢出菜单 | 1 | |
| 复制用水/积分登录信息 | `account_tile.dart` 溢出菜单 | 每通道 1 | 二次确认后复制，不展示明文 |
| 删除账号（二次确认） | `account_tile.dart` + `me_page.dart` | 1 | 删除当前账号由原生回退 |
| 账号设备数摘要 | `account_tile.dart`（`deviceSummary`） | 1 | 本次补显示（原先桥接未渲染） |
| 积分与消费记录入口 | 额度卡→积分段；统计卡→消费记录 | 首页各 1 | 我的页不再重复提供（合并，D39） |
| 钱包与充值入口 | 首页额度卡→钱包段 | 1 | 全应用唯一入口（任务 2 核对） |
| 自动任务 | `lib/features/me/auto_task_page.dart` + `me_settings_section.dart` | 1 | 本次补回（D51） |
| 水量显示与兑换比例 | `features/me/water_usage_page.dart` | 1 | 校验只在 Kotlin |
| 外观（主题色/动态取色/深色/纯黑） | `features/me/appearance_page.dart` | 1 | 旧 `appearance_settings` 不迁移（D14） |
| 检查更新 + 自动检查频率 | `features/me/update_page.dart` | 1 | 启动/回前台按策略检查 |
| 项目地址 / 支持开发者 | `features/me/about_page.dart` | 各 1 | 支持开发者改为爱发电主页链接（D61）；**P1 已移除「支持开发者」入口**（D120） |
| 版本号 | `about_page.dart`、`update_page.dart` | 2 处展示 | 信息重复，非操作入口 |
| 账户与资金分组 | `me_page.dart` 账号列表 + 设置分组 | 1 | 不重复放钱包/积分 |

### D. 登录（原 `LoginActivity.kt`、`ui/LoginScreen.kt`）

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 用水/积分通道 | `login_header.dart` + `login_page.dart` | 1 | 从「我的」进入 |
| 手机号输入/校验 | `login_form.dart` + `login_state.dart` | 1 | 电话键盘、11 位校验 |
| 图形验证码加载/刷新/焦点回填 | `login_form.dart` + `login_controller.dart` | 1 | 刷新后焦点回图形码 |
| 发送短信 + 60 秒倒计时 | `login_controller.dart` | 1 | 防重复发送 |
| 短信验证码登录 | `login_form.dart` + `login_controller.dart` | 1 | 成功按通道提示 |
| 重新登录 | `me_page.dart` → 登录页 | 每通道 1 | 不预填完整手机号（D28） |
| 失败提示/隐私说明 | `login_form.dart`、`login_header.dart` | 1 | 内联错误 + 新增隐私说明 |

### E. 添加设备（原 `DeviceAddActivity.kt`）

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 手动输入 + 保存 | `features/device_add/add_device_page.dart` | 1 | 保存后设默认、回首页刷新 |
| 扫码添加 + 相机权限 | `add_device_controller.dart` + `ScanApi` | 1 | Quickie 仍在 Kotlin |
| 无效/重复设备提示 | `add_device_controller.dart` | 1 | 重复判断走原生 |
| 相机权限被拒引导 | `add_device_page.dart` | 1 | 去系统设置/重试/手动输入 |

### F. 额度详情·钱包（原 `WalletActivity.kt`）

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 钱包余额 / 钱包选择 | `features/quota/widgets/wallet_section.dart` | 1 | |
| 充值产品 / 价格 | `wallet_section.dart` | 1 | |
| 支付宝充值 | `wallet_section.dart` + Kotlin `WalletApi` | 1 | 真实支付由用户决定 |
| 待核对订单查询/恢复 | `wallet_section.dart` + `data/pending_recharge_store.dart` | 1 | 新增独立本地键 |
| 缺用水登录提示 + 前往账户管理 | `wallet_section.dart`（`missingTokenAction`） | 1 | 本次补回按钮（D53） |
| 钱包页当前账号名 | 未展示 | — | 信息级差异：额度详情是账户作用域页，首页额度卡已有脱敏账号；不为一行文字新增账户查询 |
| 积分兑换档位/份数/合计 | `features/quota/widgets/score_section.dart`、`exchange_dialog.dart` | 1 | 规则与金额在 Kotlin |

### G. 积分 / 消费记录（原 `ScoreActivity.kt`、`ui/ScoreDashboardScreen.kt`）

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 积分概览（合计/账号数） | `score_section.dart` | 1 | |
| 每账号可用/累计积分与记录 | `score_section.dart` | 1 | 分页展开 |
| 积分明细 / 接水消费切换 | 额度详情积分段 + 独立消费记录页 | 各 1 | 拆分，D39 |
| 接水消费列表/分页/支付明细/水量 | `features/consumption/consumption_page.dart`、`bill_card.dart` | 1 | 金额/水量由原生计算 |
| 消费记录账号筛选 | `consumption_page.dart` | 1（页内） | 新增能力 |

### H. 设置 / 更新 / 原生周边 / 跨页

| 原功能 | 新位置 | 入口数 | 备注 |
|---|---|---|---|
| 检查更新 / 应用内安装 | `features/me/update_page.dart` | 1 | F9：双源检查、应用内下载、SHA-256/APK 身份校验、系统安装器确认 |
| 自动检查策略 | `update_page.dart` + `app_shell.dart` | 1 | |
| 桌面小部件 | 原生 `WaterWidgetProvider` | 原生 | 点击回 Flutter 首页 |
| 快捷设置磁贴 | 原生 `WaterTileService` | 原生 | 点击回 Flutter 首页 |
| 通知（接水/任务） | 原生 `AppNotifications`/`TaskForegroundService` | 原生 | 渠道/文案/颜色规则不变 |
| 通知/磁贴/小部件点击路由 | `app/app_shell.dart` + `MainActivity` | 1 | 冷/热启动，未知路由回首页 |
| 自动任务广播 | 原生 `AutoTasks`/`AutoTaskReceiver` | 原生 | 调度规则不变 |
| 主题持久化 | `lib/theme/theme_*`（`flutter.theme.*`） | 1 | 不读旧键（D14） |
| 账户变更后全局一致 | `data/account_revision.dart` | 自动 | 首页/任务/额度/消费监听 |

### 结论（完整性）

- 原功能均在新应用有且只有一个用户入口；**本次补齐 5 处**：自动任务页（D51）、仅看失败（D52）、钱包「前往账户管理」（D53）、通知权限申请与拒绝反馈（D54）、设备数摘要。
- 刻意差异（非遗漏）：主题旧键不迁移（D14）、重新登录不预填完整手机号（D28）、冷/热图标不伪造（D22）、钱包页不重复显示账号名、支持开发者只保留链接（D61）、未登录首页为整页空态。
- `bridge-inventory` 的 B-004（Token 导入）在原 Compose 中就没有 UI；会话 9 删除 Playground 后仍无 UI，已注明「无入口」。
- `feature-checklist` 有两处描述与原实现不符（第 12 条「应用内下载 APK/系统安装」、第 2.5 条「触发设备名称同步按钮」）；原实现就是「浏览器下载」与「无同步按钮」，未按错误描述新增功能，也未删改清单条目。

## 会话 9：重复入口与清理核对

### 重复入口核对（全应用）

- 头像/账号切换：无顶栏头像；`CurrentAccountCard` 只读；唯一可切换入口是「我的 → 账号列表」。**不重复**。
- 刷新按钮：首页/任务/我的/额度/消费记录均无刷新 IconButton，只有下拉刷新（额度详情与消费记录也支持下拉）。**不重复**。
- 钱包与积分：只有首页额度卡一个入口（→ 额度详情「钱包/积分」分段）；我的页没有钱包/积分行。**唯一**。
- 添加设备：只有首页设备区标题右侧 `+`。**唯一**。
- 添加账号：标题按钮与空态按钮互斥，不同时出现。
- 同一目标页的多个入口：首页 3 张统计卡都进消费记录（同一功能 3 个入口，按信息卡语义保留）；版本号在关于/更新两处展示（信息，不是操作）。均已在上面标注。
- 重新登录：用水/积分各一个，按通道区分，不是重复。

### 清理清单

- 删除：`lib/features/debug/**`（Bridge Playground、组件画廊、debug 入口）、`lib/app/placeholder_detail_page.dart`、debug/占位文案、`cupertino_icons` 依赖、默认 `mipmap-*dpi/ic_launcher.png`。
- 保留但注明：`LoginApi.inspectToken` 与外观读写通道暂无页面调用（B-004/B-029 已注明，属保留契约而非死代码）。
- TODO 扫描：`lib/` 与 `flutter_app/android/app/src/main` 已无 `TODO/FIXME/会话 9 移除` 等遗留标记。
- release 不含调试入口：删除后源码中不再有 debug 页面；最终 release `libapp.so`/`classes.dex` 亦未出现「Bridge Playground / 组件画廊 / 调试入口」字符串（见发布构建核对）。

### 原 Compose 工程处理（用户确认：移到 legacy/）

- 移动：`legacy/{app,src,gradle/,gradlew,gradlew.bat,build.gradle.kts,settings.gradle.kts,gradle.properties,local.properties}`；Git 用 rename 保留历史。
- 对原仓库构建的影响：`legacy/` 仍可独立 `./gradlew testDebugUnitTest assembleDebug`；`legacy/app/build.gradle.kts` 读取 `legacy/secrets.properties`（需自行复制，未提交）；根目录不再有 `./gradlew`。
- 对 CI 的影响：PR 验证从根 Gradle 改为 Flutter；`legacy/` 不参与 CI；发布流水线仍只产出 Flutter APK。`check_core_unchanged.sh` 基线改为 `legacy/src/main`，并新增 `check_core_vs_tag.sh`。
- 文档影响：`docs/bridge-inventory.md`/`core-vs-ui.md` 中的 `src/main` 路径为历史记录，实际旧源码现在 `legacy/src/main`；README 已写明。

## 会话 9：核心一致性、发布构建、CI 与自检

### 核心一致性

- `bash flutter_app/tool/check_core_unchanged.sh` → `OK（34 个 CORE 文件与原仓库一致；其中 4 个仅允许 Intent 目标/通知颜色差异）`。
- `bash flutter_app/tool/check_core_vs_tag.sh` → `OK（34 个 CORE 文件；与 pre-flutter 的差异仅 3 个基线文件）`。
- 与 `pre-flutter` tag 的全部差异：
  - 4 个会话 8 允许项：`AppNotifications.java`、`WaterTileService.java`、`WaterWidgetProvider.java`、`TaskForegroundService.kt`（仅 Intent 目标 `ConfigActivity→MainActivity` + 路由 extra + 通知颜色；已在 `ALLOWED` 归一化校验）。
  - 3 个会话 0 前就存在的未提交基线（不是迁移引入，legacy 与 tag 同样不同）：`Account.java`（多一个空行）、`ThemeSettings.kt`（既有 `dynamic_color` 读写）、`ui/DashboardUiState.kt`（既有 `alipayLoginStatusText`）。三者 legacy 与 Flutter 副本逐字节一致。
  - 结论：迁移未改动任何 CORE 逻辑；bridge 包为新增。

### 发布构建（本机）

- 命令：`flutter build apk --release --target-platform android-arm64`（签名环境变量四件套，与 CI/原工程同名；本机用临时测试 keystore `%TEMP%\ww-s9-verify.jks`）。
- 产物：`flutter_app/build/app/outputs/flutter-apk/app-release.apk`（27.8 MB，`lib/` 仅 `arm64-v8a`；D64）。
- 核对（本机实测）：`aapt2 dump badging` → `package: name='com.water.widget' versionCode='23' versionName='5.5.0'`、`minSdkVersion:'33'`、`targetSdkVersion:'35'`、`compileSdkVersion='37'`；`unzip -l` → `lib/arm64-v8a/{libapp,libflutter,libbarhopper_v3,libdartjni,...}.so`，无 v7a/x86_64；`apksigner verify` → v2 签名通过、单签名者（本机临时证书，DN=Session9 Verify）；`libapp.so` 中检索「Bridge Playground / 组件画廊 / 调试入口 / 会话 9 移除」均为 false。
- R8：`isMinifyEnabled=true` / `isShrinkResources=true`；`proguard-rules.pro` 已补回 ML Kit keep 规则（D58）。Pigeon 生成代码为直接调用 + StandardMessageCodec，无反射/序列化，R8 可安全重命名；CORE 无反射；manifest 组件由 AGP 自动 keep；支付宝 SDK 自带规则。
- 覆盖安装：本机无官方 keystore，已用临时 key 验证签名配置生效；**「覆盖安装官方 v5.5.0 并保留旧数据」必须用官方 keystore 或由 CI 发布会话验证**（CI 固定证书 SHA-256 校验）。
- 真实登录/启动设备：无账号凭据，未在本会话执行；release 的启动、通道注册、R8 产物在模拟器冒烟通过，登录/启停见手动清单（必须真机）。

### CI

- `.github/workflows/android.yml`：PR `validate` 用 `secrets.properties.example`，跑 `flutter pub get/analyze/test`、Kotlin CORE `testDebugUnitTest`、`flutter build apk --debug --target-platform android-arm64`，上传测试报告与 debug APK。
- Release 保持：`push tags v*` 触发、`contents: write`、五个 API Secrets + `ANDROID_KEYSTORE_BASE64`/密码/别名、版本 tag 校验、签名证书 SHA-256 校验（原常量不变）、R8 mapping artifact、release APK 命名与「已存在则不覆盖」。
- 只把构建入口/产物路径从根 Gradle 换成 `flutter_app` + `flutter build apk`；新增 `subosito/flutter-action` 固定 3.50.1；SDK 安装步骤补 `ndk;28.2.13676358`（Flutter 模板的 `flutter.ndkVersion`）。Flutter 模板默认忽略的 `android/gradlew`、`gradlew.bat`、`gradle-wrapper.jar` 已显式提交（可执行位 100755），因为 CI 需要在 `flutter build` 之前直接跑 `./gradlew testDebugUnitTest/lintDebug`。

### 无障碍与性能自检（本机模拟器 + 自动化）

- 字体 200%：首页/任务/我的/额度/消费/登录/添加设备/自动任务/外观/水量/更新/关于均有 widget test 覆盖不溢出；本会话补自动任务与任务筛选的 200% 测试。模拟器 `font_scale=2.0` 实测首页空态与「我的」页文字换行、按钮完整，`logcat` 无 `RenderFlex overflowed`。
- TalkBack：开启系统 TalkBack 后 `uiautomator dump` 实测朗读顺序——
  - 首页：标题「饮水控制中心」→ 空态合并描述「尚未登录。登录后即可查看额度与消费统计，并控制设备。」→「去『我的』页」→「首页/任务/我的（第 N 个标签，共 3 个，selected）」。
  - 我的：标题「我的」→ 当前账号卡合并语义（「当前账号，尚未完成用水登录」+ 说明）→「账号管理」→ 空态 →「添加账号」→「设置」→ 设置项（如「外观，主题色、动态取色、深色模式与纯黑」）→ 底部页签。
  - 任务：首次进入的风险提示按「标题 → 说明 → 3 条风险 → 免责 → 我已阅读并确认」顺序朗读；对话框外内容不可聚焦。
  - 可点元素均有 Semantics 标签；状态 Chip 同时有文字与图标，不只靠颜色。真机逐条朗读仍需按手动清单复验。
- 冷启动与首帧：同一次 release（真实通道）冷启动 `am start -W` 实测 `TotalTime 1757ms`（模拟器，含系统启动页；真机需复测）。首帧后直接进入首页，无白屏；启动页与自适应图标沿用会话 8。
- 列表滚动：首页/任务/消费记录均为 `ListView`/`CustomScrollView` 惰性构建，无嵌套滚动；消费记录分页，任务记录分组折叠。模拟器滑动目视无卡顿；`dumpsys gfxinfo` 对 Flutter 产物未给出有效帧统计（Total frames 0），因此不据此声称具体帧率，真机流畅度见手动清单。
- Release 冒烟：最终 arm64 release（真实通道）在模拟器安装启动，首页/我的/登录页正常，无 `FATAL EXCEPTION`/`E/flutter`；另用 `--dart-define=USE_FAKE_DATA=true` 的 release 变体验证了已登录首页、启动设备（按钮变「停止」+「已开始接水」Snackbar）、我的页（设备数摘要）与登录页图形码加载，证明 R8 未破坏 Pigeon/Dart 代码（该 fake 包不用于发布）。

## 已知问题与风险
- 本机模拟器为 x86_64（`ro.product.cpu.abilist` 含 arm64-v8a 转译）。会话 3 曾出现「仅 arm64 的 debug APK 启动时 `FlutterLoader` 找不到 `lib/x86_64/libflutter.so` 而崩溃」；会话 9 复验：仅 arm64 的 debug 与 release APK 均可在该模拟器安装并正常启动（native bridge 生效），旧限制不再复现。真机（arm64）仍需最终验证。
- Flutter 插件的 buildscript 会绕过工程镜像直连 `maven.google.com`；已在根 `android/build.gradle.kts` 注入镜像（D20），首次构建若仍慢需检查网络。
- Flutter 模板 `gradle.properties` 自带 `android.newDsl=false` / `android.builtInKotlin=false`，会产生 AGP 弃用警告（模板默认，保留以兼容其 `android {}` DSL）。
- 会话 8 已删除 `ConfigActivity` 占位类，通知/磁贴/小部件点击统一改为 `MainActivity` + 路由参数（`NativeRoutes`），CORE/资源/APK dex 均无 `ConfigActivity` 残留（D45）。
- 会话 2 为 bridge 重新引入支付宝 SDK 与 Quickie（原工程「仅 UI 需要」的依赖），Quickie bundled 含 ML Kit 模型使包体增大；release 混淆/包体在会话 9 复验。debug 构建已验证编译与运行。
- 会话 2 把 `MainActivity` 从 `FlutterActivity` 改为 `FlutterFragmentActivity`（为 ActivityResult API）；行为等价，但需真机复验启动与 insets 无回归。
- 原仓库存在未提交改动（含若干 Compose/测试文件），本次会话未触碰；`src/test/.../ui/DashboardUiStateFactoryTest.kt` 等 UI 测试未随迁移。
- 首页设备项未显示冷/热图标（D22）：核心没有逐台设备的冷热属性，统一水滴图标，不使用猜测值。
- 撤销删除只恢复本地记录（D23）：服务器收藏已取消且无恢复接口；Snackbar 文案已注明。
- 会话 8 已用 bridge `WidgetRefresh` 补回设备新增/删除/设为默认后的桌面小部件刷新（D49）；该路径需登录账号才能触发，尚未真机验证（模拟器仅验证了小部件渲染与点击）。
- 预测性返回只做了配置与路由层验证（`enableOnBackInvokedCallback` + `PredictiveBackPageTransitionsBuilder`），手势动画需真机（Android 14+）确认。
- 真机真实账号的「看到额度与统计、启动并停止一个设备」未由本次会话执行（无账号凭据）；模拟器上已用真实通道验证未登录态，Fake 构建验证了数据/空/错误/纯黑/浅色/200% 字体/宽屏。
- 会话 5：真机真实账号的「添加账号、用水/积分重新登录、切换账号、删除账号」未执行（无账号凭据与短信接收条件）。模拟器上用真实通道验证了：未登录空态、真实 `SettingsApi` 读取/保存/校验（金额 0 被 Kotlin 拒绝）、真实自动检查更新（GitHub API 返回「已是最新正式版」）、真实版本号与关于页；用 `USE_FAKE_DATA=true` 构建验证了完整短信登录（fake 验证码）、新增账号、切换账号后首页刷新、删除二次确认、外观（深色/纯黑/种子色/动态取色）与更新检查对话框。
- 会话 5：应用内仍**没有** APK 下载进度与安装。原实现（`AppUpdateViewModel` / `AppUpdateClient`）只有「检查 + 前往发布页」，故按「完全沿用原有流程」保留浏览器下载/安装（D32）；任务描述里的「下载进度、安装」未新增。
- 会话 5：重新登录不预填完整手机号（D28），需要用户重新输入；这是隐私约束下的刻意差异。
- 会话 5：`MePage` 由 `IndexedStack` 在启动时预构建，因此进入 App 就会读取账号列表并触发一次登录状态检查（每个账号 1–2 个请求）。与原 `AccountsActivity` 打开即检查一致；若后续需要懒加载，可在会话 6 调整外壳。
- 会话 5：任务页仍是占位页（会话 6）。账号一致性目前由「首页监听 `accountRevisionProvider` 刷新 + 原生 `AccountStore` 被任务/小部件共享」保证。
- 会话 6：真机真实账号的「确认风险 → 运行一次任务 → 退到后台再回来 → 查看记录与通知栏进度一致」未执行（无账号凭据）。模拟器真实通道验证了：首次进入风险提示（原文案、返回键不关闭）、确认后持久化、0 账号空态与「去我的页」；`USE_FAKE_DATA=true` 构建验证了运行中进度/逐账号状态/频控等待/部分失败记录/已核验积分/后台恢复/深色/纯黑/横屏 NavigationRail。
- 会话 6：运行记录的时间由 bridge 在应用进程内观察日志时记录；若任务由原生自动任务在应用未打开时启动，应用打开前的日志时间会记为打开时刻（核心日志本身不含时间）。进程被杀后运行状态与记录随进程清空（核心 `TaskRunRepository` 即进程级状态）。
- 会话 6：风险提示与原逻辑一致为「不可关闭」，未确认时停留在任务页无法切走（需先确认）；这是刻意保留的原行为，如需可关闭需产品确认。
- 会话 6：通道 `RISK_CONSENT_REQUIRED` / `RATE_LIMITED` 为预留错误码，当前核心不抛出；实际频控表现为核心的等待/跳过日志与「任务间隔 30 秒；受限后等 60 秒重试一次」说明，Dart 已按原文案展示并对两种错误码做了防御处理。
- 会话 7：真机真实账号的扫码、钱包余额、真实支付宝充值/订单核对、积分兑换与消费记录翻页未执行（无账号、无相机、且不得由代理发起真实支付）；模拟器用 `USE_FAKE_DATA=true` 验证了完整页面与状态机，真实通道验证了启动与未登录空态。
- 会话 7：待核对订单只在原生返回 PROCESSING（支付返回但核对失败/未确认）后写入本地；若用户在支付宝前台期间进程被系统杀死，原生尚未返回订单号，Dart 无法恢复该笔待核对订单（原 `WalletActivity` 用 `onSaveInstanceState` 保存，Flutter 无等价恢复机制）。此场景需用户到官方记录核对，页面不会自动重试支付。
- 会话 7：原代码没有「未安装支付宝」专属文案；当前按 D44 展示原生失败文案 + 安装/订单核对提示，不阻断支付宝 SDK 的 H5 回退。
- 会话 7：消费记录每页（最多 20 条）会自动请求每笔支付明细以显示金额与水量，请求数与旧 `ScoreActivity` 的可见行加载同量级；账号/记录很多时首屏请求偏多，若后续需要可改为懒加载。
- 会话 7：额度详情合并后，钱包段「需要用水登录」只给出文字指引，没有原 `WalletActivity` 的「前往账户管理」直达按钮（需返回后从「我的」进入）；导航入口数量未变，避免为单一提示新增全局 Tab 控制。
- 会话 8：真机真实账号的「添加小部件 → 点击启动设备、磁贴启动真实设备、真实通知点击（冷/热启动各一次）」未执行（无真实账号与实体设备）。模拟器已验证：小部件添加/渲染/点击打开 App（未配置态）、`cmd statusbar click-tile` 打开 App、`am start` + 路由/恢复 extra 的冷启动与热启动、SplashScreen 与自适应图标。通知的点击 Intent 与上述入口同构（同为 `MainActivity` + `EXTRA_ROUTE`），但仍需真机复验一次。
- 会话 8：`AppNotifications`/`WaterTileService`/`WaterWidgetProvider` 三个 CORE 文件只允许「Intent 目标」差异、`TaskForegroundService` 只允许「通知颜色」差异；若后续会话要改这些文件的业务逻辑，必须先把对应条目从 `check_core_unchanged.sh` 的 `ALLOWED` 移除，否则白名单会掩盖真实回归。
- 会话 8：`WidgetRefresh` 依赖设备写操作成功后的显式刷新调用；若后续 bridge 新增其它会改变「当前设备」的入口（例如导入 token 后自动选择设备），需同样补一次刷新。
- 会话 9：本机没有官方 release keystore，release 只验证了「签名配置生效 + 产物可安装」；覆盖安装官方 v5.5.0 与旧数据保留必须用官方 keystore（或 CI）验证。
- 会话 9：真实账号登录、真实充值/扫码、真实设备启停仍未在 release 包上执行（无凭据/无实体设备）；release 冒烟只覆盖启动、页面、通道注册与 R8 产物。
- 会话 9：首页「回前台自动刷新」与「任务完成刷新」已补回，但会增加回前台时的网络请求（与原 `ConfigActivity.onResume` 一致）；弱网下会显示保留旧数据 + 可重试提示。
- 会话 9：通知权限只在「启动设备/任务成功」与「开启自动任务」时申请；若用户在系统设置里再次关闭，应用不会反复弹窗（与原逻辑一致）。
- 会话 9：钱包页不再显示当前账号名（原 `WalletActivity` 标题下有账号名）；额度详情是账户作用域页，首页额度卡已显示脱敏账号，未为一行文字新增账户查询。
- 会话 9：支持开发者只保留爱发电主页链接，原二维码海报与「前往赞助」下单页未迁移（图片资源未复制，D61）；**P1 已把该入口整体移除**（D120）。
- 会话 9：`legacy/` 不参与 CI；若以后要验证旧工程，需要单独 workflow 并补 `legacy/secrets.properties`。
- 会话 9：本机 `lintDebug` 因 Windows 版 `local.properties` 的路径转义（lint `PropertyEscape`）失败，属本机环境文件问题；CI 在 Linux 生成的路径不含反斜杠/盘符，已改为 Flutter 流程。若要在 Windows 本地跑 lint，请使用转义后的 `local.properties` 或 `flutter build` 生成的版本并在 lint 前恢复转义。
- **F1：UI 不再显示，但核心仍可能使用 1,5 token（供 F7 评估）**。`Account.token` 未删除、未迁移、未改变核心行为；`TaskForegroundService.kt:265`（`useApp = !account.hasToken()`）、`:359`、`:435` 在有 `token` 时会优先走 1,5 通道，任务/积分请求的签名与版本头随之切换。新 UI 只展示一个登录状态，**无法看到也无法区分某账号是否仍在用历史 1,5 凭据**；用户只能用「重新登录」覆盖 appToken。F7 需决定是否提供清除历史凭据、是否在诊断信息里明示通道，或保持现状。详见 F1 节 §5。
- **F1：CORE 内仍保留「用水登录/积分登录」文案**：`WaterApi.java:24,44`（设备启动失败提示）、`ui/DashboardUiState.kt:67,165,170`（DTO 仍传 appLoginStatusText/alipayLoginStatusText，Dart 不展示）、`TokenValidity.kt:19-23`（过期提示）、`TokenImportResolver.kt:116`、`TaskForegroundService` 日志里的「App / 支付宝」标签。统一这些文案需走 AGENTS 阶段二 B 的 CORE allowlist 流程，本会话按禁令未改。
- **F1**：`bridge/LoginUiState.kt` 是含旧通道文案的死代码（仅 `LoginUiStateFactoryTest` 引用），刻意未删（D71）；后续 grep「积分登录」仍会命中它。
- **F2-1（需后续会话处理，用户已决定本会话不改）**：**原生入口在「未同意」时仍可能联网**。Dart 侧已保证未同意前零请求，但以下路径绕过 Dart、直接由 Kotlin 服务发起请求：
  1. 用户已同意并开启「自动任务」后，用系统「清除数据」清空 SharedPreferences（同意记录与 `task_risk_consent` 同时丢失）——AlarmManager 闹钟与 PendingIntent 不受影响，次日 `AutoTaskReceiver` 仍触发 `TaskForegroundService.start`。当前 `start()` 在「风险未确认」时返回 `RISK_NOT_CONFIRMED` 不联网，但会弹通知并通过 `AppMain openApp` 打开应用；用户同意后若自动任务仍启用，即会在未确认风险提示的前提下联网。
  2. 同一清除数据场景下点磁贴 / 小部件：`WaterTileService.onClick` 因内存账号为空只给 Toast 并打开应用；小部件 `onReceive(ACTION_START)` 会直接调 `WaterService.start`，若本进程内存里仍是旧账号（例如用户本来就处于已登录状态点过小部件），**在同意前就会用 appToken 发起账单/积分轮询**。
  3. `TIME_SET` / `MY_PACKAGE_REPLACED` 广播同样只恢复计划、不立即执行任务，但会自动重新排定闹钟，构成第 1 条的持续触发条件。
  **修复需要改 2 个 CORE 文件**（`TaskForegroundService.kt:684` 的 `start()` 与 `WaterService.java:65` 的 `start()` 各加「未同意则不启动」的最小判断，并让 CORE 读到同一个 `flutter.legal.*` 同意记录），属 AGENTS 阶段二 B 的 CORE allowlist 流程。按你的选择（选项 C）本会话**未改 CORE**，只在此记录；`check_core_unchanged.sh` 仍为 OK。F2 对外承诺严格限定为「Dart 侧在同意前不发起任何网络请求」，协议与隐私文本没有描述该边界（避免向用户做超出实现的承诺）。
- **F2-2**：`ConsentStore` 的键名与 shared_preferences 自身 `flutter.` 前缀叠加（实际落盘为 `flutter.flutter.legal.*`）。读写/删除都做了双写兼容（D76），但若后续有工具直接读裸键，需要知道这一点。**没有迁移 F2 之前的安装**：老用户升级到本版本会再走一次使用须知，这是刻意行为。
- **F2-3**：使用须知页的摘要卡片在测试里需要滚动才能断言（列表可滚动、卡片区在视口外属正常）；`find.text('使用须知')` 会同时命中 AppBar 标题与「关于」页的列表项，测试已按需使用 `findsWidgets` / `.first`。
- **F2-4**：关于页的「撤回同意并退出」依赖 `LegalGateState.canWithdraw`；本机已有有效记录时初始即为 true（D79 实现里由 `LegalGateState.initial` 依据 `consent.isCurrent` 判定）。欢迎页阶段（本次启动刚同意、尚未进入应用）为 true，使用须知页阶段为 false。

## 新增依赖/权限/组件清单（含理由）
- 依赖（均 CORE 所需，无 Compose/miuix/Quickie）：`androidx.core:core-ktx:1.17.0`、`org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2`、`com.android.tools:desugar_jdk_libs:2.1.5`；测试 `junit:junit:4.13.2`、`org.json:json:20250517`。Flutter 侧 `material_ui:1.12.0`（模板默认，替代已弃用的 `flutter/material`）。
- 依赖（会话 2 新增，bridge 的 Android 能力）：`com.alipay.sdk:alipaysdk-android:15.8.16`（B-017 支付宝充值，Dart 只拿结果）、`com.github.T8RIN.QuickieExtended:quickie-bundled:1.18.1`（B-014 扫码）+ JitPack 仓库（D7）。
- 依赖（会话 2 新增，Flutter）：`pigeon:^30.0.4`（dev，类型安全通道生成）、`flutter_riverpod:^3.0.0`（repository 的 Pigeon/Fake 切换）、`meta:^1.19.0`（Pigeon 生成代码 import meta）。
- 依赖（会话 3 新增，Flutter）：`dynamic_color:^2.1.0`（Android 12+ 动态取色）、`shared_preferences:^2.5.6`（主题设置持久化，独立键）。两者均为 pub.dev 稳定版，无新增权限。
- 会话 5 未新增依赖/权限/导出组件。bridge 仅新增通道方法（非依赖）：`UpdateApi.checkUpdateIfDue / appVersion / openExternalUrl`（`docs/bridge-coverage.md` B-033~B-035）。
- 会话 6 未新增依赖/权限/导出组件。bridge 仅扩展通道契约（非依赖）：`TaskApi.taskOverview()`（B-036）与 `TaskRunSnapshot.records` / `TaskRunRecord`（B-037），并新增 `TaskRunTimeline` 适配类（只观察核心状态，不改任务执行）。
- 会话 7 未新增依赖/权限/导出组件。bridge 仅扩展通道契约（非依赖）：`DeviceApi.inspectDevice`、`ScanApi.openAppSettings` + `ScanResult.permissionDenied`、`WalletApi.loadExchangeOptions/exchangeQuote`、`RechargeCheckResult` + `AlipayResultData.orderId`、`ScoreApi.loadScoreOverview`、账单水量/明细字段、`AccountSummary.hasAppToken`（B-038~B-044）。
- 会话 7 新增 Flutter 本地键：`flutter.wallet.pending_recharge.<accountId>`（待核对充值订单，仅新键；旧 Kotlin 键与存储文件均未改）。
- 会话 8 未新增依赖/权限/导出组件。删除未在 manifest 声明过的 `ConfigActivity` 占位类（无导出变化）；新增 bridge 文件 `WidgetRefresh`（包内工具，非通道方法，B-046）；新增 Flutter 文件 `lib/app/native_entry.dart`、`lib/app/native_entry_source.dart`（MethodChannel `com.dayu.zhishui/native_entry`，B-045）。
- 会话 8 新增资源（均为样式，非组件）：`mipmap-anydpi-v33/ic_launcher.xml`（adaptive + monochrome）、`drawable/ic_launcher_foreground.xml`、`ic_launcher_monochrome.xml`、`widget_button_bg.xml`、`values-v31/colors.xml`、`values-night-v31/colors.xml`、`values-v31/styles.xml`、`values-night-v31/styles.xml`；删除 `drawable/ic_launcher.xml` 与 `drawable/btn_start_gradient.xml`（被替换）。
- 权限：与原工程一致（9 项 + camera uses-feature），未新增权限。会话 9 只是补回 Android 13+ `POST_NOTIFICATIONS` 的**运行时申请**（权限早已声明，不是新权限）。
- 组件：与原工程一致（AutoTaskReceiver、WaterWidgetProvider、WaterService、TaskForegroundService、WaterTileService；MainActivity 为 Flutter 启动 Activity，会话 2 改为继承 FlutterFragmentActivity）。Quickie 的 `QRScannerActivity` 已声明进 manifest（tools:replace 竖屏）。会话 8 删除未声明的 `ConfigActivity` 占位，未新增任何组件。
- 会话 9 未新增依赖/权限/导出组件。bridge 新增：`SettingsApi.openExactAlarmSettings/openBatteryOptimizationSettings`（B-047）、`BridgePermissions` 通知权限适配（B-048）、`BridgePermissions` 注入 Device/Task/Settings 三个 Impl；Pigeon 契约随之重新生成。删除 Flutter 依赖 `cupertino_icons`（未使用）。`flutter_localizations` 未引入（`material_ui` 已自带 `GlobalMaterialLocalizations`）。
- **F2 未新增依赖、权限、组件或 bridge 通道**。新增内容仅为 Dart 代码、l10n 文案、`assets/legal/*.md` 三份静态资源（`pubspec.yaml` 的 `assets: - assets/legal/`），以及 Flutter 本地键 `flutter.legal.consent_version` / `flutter.legal.consent_at`（独立新键，不改任何旧 Kotlin 键名与存储文件名）。
- **F3 新增 1 个 Flutter 依赖**：`animations: 3.0.0`（BSD-3-Clause，flutter/packages 官方；理由与查证见 F3 §4）。未新增权限/组件/bridge 通道。
- **F4 未新增依赖、权限、组件或 bridge 通道**。新增 Dart 文件仅 `lib/theme/motion.dart`、`lib/theme/app_haptics.dart`、`lib/app/shared_axis_page_transitions.dart`、`lib/widgets/{wavy_progress_indicator,morph_action_button,animated_item_list,animated_status_icon}.dart` 与测试；未改 `pubspec.yaml`/`pubspec.lock`/manifest/Gradle 配置（性能取证时的临时 ABI 修改已还原，`git status` 中无该文件）。
- **F5 新增 1 个权限**：`android.permission.POST_PROMOTED_NOTIFICATIONS`（Android 16.1+/17 的普通权限，Live Updates 置顶所需；未授予/36.0 上自动降级，不弹窗）。**未新增导出组件**：通知「停止」走 `PendingIntent.getService` + 既有 `WaterService` 新 action，不新增 Receiver/Activity。新增 Kotlin 呈现层文件：`WaterNotificationTextFormatter.kt`、`WaterNotificationActions.kt`、`TaskNotifications.kt`。
- **F5 新增 2 个 androidTest 依赖**（仅测试 APK，不进正式包）：`androidx.test:runner:1.6.2`、`androidx.test.ext:junit:1.2.1`，并设置 `testInstrumentationRunner`；用途见 F5 §5 的置顶断言。

## 转换的前 10 大风险（按严重程度排序，附缓解）

1. **CORE → UI/Activity 交叉依赖**（WaterService→`ui.UsageHistoryStore`→`WaterUsageUiState`；TaskRunRepository/TaskNotificationTextFormatter→`ui.TaskLogFormatter`；AppNotifications/WaterTileService/WaterWidgetProvider→`ConfigActivity`）。缓解：会话 1 已把 ui 包纯逻辑当作 CORE 依赖原样复制、`ConfigActivity` 用最小占位；会话 8 接回真实路由。
2. **主页 ConfigActivity 承载巨量业务逻辑**（BOUNDARY，L132-549：任务/积分/账单/设备/启停全在内）。缓解：会话 4-7 逐屏迁移，逐字搬运业务逻辑并注释来源，不遗漏。
3. **6 个 Activity 全是 BOUNDARY**（界面夹杂网络/状态/副作用）。缓解：bridge-inventory.md 已逐条列出业务逻辑行号，迁移时逐条核对。
4. **Token 导入核心已有但 UI 未接线**（B-004）。缓解：会话 5 决定补入口或明确放弃，需用户拍板。
5. **钱包/支付宝支付 + 订单核对状态机复杂**（依赖支付宝 SDK、仅 UI 层）。缓解：会话 7 把核对逻辑留在 Kotlin，Dart 只展示状态文案；不引入支付宝 SDK 到 Flutter。
6. **积分任务风险未解决**（README 明示「积分冻结、未到账仍未确认」）。缓解：迁移不改任务执行/核验语义，保持「核验积分变化」行为；异常时如实展示不虚构成功。
7. **覆盖安装兼容**（applicationId/签名/键名不变，否则旧数据丢失）。缓解：会话 1 已确认 applicationId、签名方式、SharedPreferences 键名一致；每会话复验。
8. **网络受限**（`maven.google.com` 阻断、github 被重置）。缓解：腾讯云 Gradle 分发 + 阿里云 Maven 镜像；Flutter 走 gitee 镜像与 flutter-io.cn pub 镜像。
9. **Gradle/AGP/Kotlin 版本差异**（原 9.9.3/9.5.3/2.4.0 vs Flutter 9.5.0/9.3.1/2.4.20）。缓解：会话 1 已用 Flutter 模板版本编译 CORE 通过；若后续 CORE 需要更高特性，按 AGENTS.md 第 5 节停下询问。
10. **敏感信息泄露**（token/盐值/API 地址/完整手机号）。缓解：`secrets.properties` 已 gitignore 且无提交历史；通道 DTO 只带脱敏手机号与不透明 accountId；禁止打印敏感值。

## 各会话交接

### 会话0（基线与勘察）
- 做了什么：打 `pre-flutter` 标签、建 `feature/flutter-hybrid` 分支；记录版本基线（JDK/Gradle/AGP/Kotlin/Compose/flutter/doctor）并跑原工程 `./gradlew testDebugUnitTest assembleDebug`（BUILD SUCCESSFUL）；勘察 `src/main` 下 59 个源文件，产出 `docs/core-vs-ui.md`（CORE/UI/ANDROID-COMPONENT/BOUNDARY 四类 + 业务逻辑行号 + Compose/miuix/Quickie 标注）、`docs/bridge-inventory.md`（B-001~B-032 逐屏清单 + Manifest/构建配置/共享状态）、`docs/feature-checklist.md`（回归清单）；在 PROGRESS.md 记录环境与命令 + 前 10 大风险。
- 改了哪些文件：新增 `docs/core-vs-ui.md`、`docs/bridge-inventory.md`、`docs/feature-checklist.md`；更新 `docs/PROGRESS.md`。

### 会话1（Flutter 宿主骨架）
- 做了什么：`flutter create` 仅 Android 工程；namespace/applicationId 改为 `com.water.widget`；复制 34 个 CORE/CORE 依赖文件与 15 个资源；新增占位 `ConfigActivity`；合并 AndroidManifest（权限/服务/Receiver/Tile/Widget/queries，MainActivity 启动）；迁移构建配置（secrets→BuildConfig、minSdk 33、arm64-v8a、versionCode 23 / versionName 5.5.0、签名环境变量、核心依赖）；复制并跑通 25 个 CORE 单元测试；创建 `flutter_app/tool/check_core_unchanged.sh`；Flutter 静态占位页；验证 `pub get`/`analyze`/`test`/`build apk --debug --target-platform android-arm64` 全通过；aapt/合并 manifest 逐项对照权限与组件一致；模拟器安装启动无崩溃；确认覆盖安装兼容（applicationId/versionCode/versionName/minSdk/targetSdk/ABI/签名方式一致）。
- 改了哪些文件：新增 `flutter_app/`（工程全部）、`docs/core-vs-ui.md`、`docs/bridge-inventory.md`；更新 `docs/PROGRESS.md`。
- 下一会话需知：会话 2 实现 Pigeon 通道层（bridge 包），重点处理 core-vs-ui.md §4 的交叉依赖（ConfigActivity 占位、ui 包纯逻辑 CORE 依赖）；BOUNDARY 文件（AppUpdateViewModel、DashboardViewModel、LoginUiState、ScoreUiState、TaskUiState、WaterBillUiState）届时接入。

### 会话2（Pigeon 通道层）
- 做了什么：加入 pigeon 30.0.4（pub.dev 当前稳定版，确认 Kotlin/`@async` suspend/`@EventChannelApi` 事件流支持）；在 `flutter_app/pigeons/bridge_api.dart` 按领域定义 9 个 `@HostApi`（Login/Account/Device/Scan/Wallet/Task/Stats/Settings/Update）+ 1 个 `@EventChannelApi`（4 事件流），DTO 只带脱敏手机号/不透明 accountId/金额字符串/状态枚举；`flutter_app/tool/gen_pigeon.sh` 一键生成 Dart 与 Kotlin（幂等无 diff 漂移）。Kotlin 适配层 `com.dayu.zhishui.bridge` 覆盖 bridge-inventory.md 全部 B-001~B-032（注释 `// moved from ...:行号`）；BOUNDARY 纯逻辑文件逐字复制到 bridge（LoginUiState/ScoreUiState/TaskUiState/WaterBillUiState）；AppUpdateViewModel 逻辑搬进 UpdateApiImpl；错误统一映射为稳定 code（NETWORK/AUTH_EXPIRED/RISK_CONSENT_REQUIRED/RATE_LIMITED/INVALID_INPUT/UNKNOWN）的 PlatformException。新增支付宝 SDK 与 Quickie 依赖（D7）；MainActivity 改继承 FlutterFragmentActivity（D8）；事件流：设备状态/任务进度/登录状态/更新结果。Dart 侧 `lib/data/` 建 9 个 repository（接口 + Pigeon 实现 + Fake 实现）、`Result`/`AppError`、Riverpod 切换（`--dart-define=USE_FAKE_DATA=true`）、debug 专属 Bridge Playground 页（只读按钮 + 副作用二次确认 + 事件流订阅，标注「会话 9 移除」）。测试：Kotlin 单测（BridgeSupport/EnumMaps/LoginUiStateFactory）+ Dart Fake 契约测试（55 个）。
- 验证：`gen_pigeon.sh` 幂等（两次运行 hash 一致）；`check_core_unchanged.sh` 通过（34 个 CORE 文件逐字节一致）；`flutter analyze` 0 issue；`flutter test` 55 通过；`./gradlew testDebugUnitTest` BUILD SUCCESSFUL；`flutter build apk --debug --target-platform android-arm64` 成功。
- 改了哪些文件：新增 `flutter_app/pigeons/bridge_api.dart`、`flutter_app/tool/gen_pigeon.sh`、`flutter_app/lib/data/**`、`flutter_app/lib/features/debug/bridge_playground.dart`、`flutter_app/lib/data/generated/bridge_api.g.dart`、`flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/bridge/**`（含 pigeon 生成代码）、`flutter_app/android/app/src/test/kotlin/com/water/widget/bridge/**`、`flutter_app/test/data/**`、`docs/bridge-coverage.md`；修改 `flutter_app/pubspec.yaml`、`flutter_app/analysis_options.yaml`、`flutter_app/lib/main.dart`、`flutter_app/android/app/build.gradle.kts`、`flutter_app/android/build.gradle.kts`、`flutter_app/android/app/src/main/AndroidManifest.xml`、`flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/MainActivity.kt`；更新 `docs/PROGRESS.md`。
- 下一会话需知：会话 3 做设计系统与主题（Material You、动态取色、连续圆角、FlClash 风格底部弹窗）；会话 4-7 逐屏用 `lib/data` 的 repository + Playground 已验证的接口做正式页面（登录/账号/设备/任务/钱包/统计/设置/更新/扫码）；B-004 Token 导入写回入口、消费记录按账号翻页的 UI、支付宝/扫码页面状态机在对应会话细化。

### 会话3（设计系统与主题）
- 做了什么：以 FlClash v0.9.5（`lib/views`、`lib/manager/theme_manager.dart`）+ `prism_ui` 子模块为基准（临时目录 shallow clone，不入库），产出 `docs/design-spec.md`（连续圆角/尺寸/间距/卡片/BottomSheet/Dialog/空态/动效/状态管理/动态取色/纯黑的取值与来源文件）；实现 `lib/theme`（`app_tokens`、`app_typography`、`app_color_scheme`、`app_theme`、`theme_settings`、`theme_controller`）：种子色默认青蓝、Android 12+ `dynamic_color`、浅色/深色/跟随系统/纯黑、MD3 type scale + 系统字体回退、金额 tabular figures、`ThemeController`（Riverpod）用 `shared_preferences` 持久化；实现 `lib/widgets` 13 个通用组件（CommonCard、InfoHeader、SectionTitle、ListItem、ListItemGroup、StatusChip、EmptyState、LoadingSkeleton、CommonBottomSheet、CommonDialog、SwitchListItem、MetricCard、AmountText），全部带 Semantics；debug 组件画廊按 3 种明暗 × 3 档字体展示全部组件，debug 入口拆为画廊 + Playground + 外观切换；许可证改为 GPL-3.0 并加 NOTICE/来源注释。
- 验证：`flutter analyze` 0 issue；`flutter test` 75 通过（新增 CommonCard 选中态、ListItem 语义、主题对比度、ThemeStore 持久化）；`flutter build apk --debug --target-platform android-arm64` 成功；另构建 fat debug APK 在模拟器安装启动，人工核对画廊（浅色/深色/纯黑、1.0/1.5/2.0、底部弹窗与对话框、纯黑主题重启后保持、动态取色开关生效）。
- 改了哪些文件：新增 `docs/design-spec.md`、`NOTICE`、`flutter_app/lib/theme/**`、`flutter_app/lib/widgets/**`、`flutter_app/lib/l10n/strings.dart`、`flutter_app/lib/features/debug/{debug_home,component_gallery}.dart`、`flutter_app/test/{widgets,theme}/**`；修改 `flutter_app/lib/main.dart`、`flutter_app/test/widget_test.dart`、`flutter_app/pubspec.yaml`、`flutter_app/pubspec.lock`、`flutter_app/android/build.gradle.kts`（插件 buildscript 镜像，D20）、`LICENSE`、`README.md`；更新 `docs/PROGRESS.md`。
- 下一会话需知：会话 4 起页面只从 `lib/widgets/widgets.dart` 取组件、只从 `lib/theme` 取 token；`ThemeController` 已就绪（`themeControllerProvider`），外观设置页直接接 `setMode/setDynamicColor/setSeedColor`；纯黑与动态取色默认关闭，需在设置页暴露开关；`AppStrings` 目前仅覆盖组件与画廊，页面文案仍应集中到 `lib/l10n`。

### 会话4（应用外壳 + 首页）
- 做了什么：应用外壳 `AppShell`（首页/任务/我的三个 M3 NavigationBar 目的地；宽屏 ≥600dp 切 NavigationRail；内容最大宽度 720 居中；任务/我的为占位页）；返回键在非首页先回首页（`PopScope`），路由用 `MaterialApp` 命名路由 + `MaterialPageRoute`（与 FlClash 一致，不引入 go_router），Android 用 `PredictiveBackPageTransitionsBuilder` + manifest `enableOnBackInvokedCallback`；启动时读主题（`shared_preferences` → `ThemeController`），Edge-to-edge + 系统栏样式，减少动画由 Flutter `AnimationController`（normal 行为降到 5%）与 `LoadingSkeleton`（静止）共同满足；debug 工具入口从启动页移到「我的」页（release 不显示）。首页严格按 `docs/UI_SPEC.md`：额度 hero 卡（限宽大字 + 钱包/积分构成 + 只读脱敏账号 chip，整卡进额度详情占位页）、消费统计三张等宽等高指标卡（金额+水量，点击进消费记录占位页，信息图标弹「水量按比例估算」说明）、设备分区（标题右侧唯一添加入口）。设备行为：订阅原生 `WaterControlState` 事件，启动/停止按钮随运行状态切换、进行中禁用并显示进度、失败弹明确文案；接水结束事件只触发数据刷新（消费提示仍由原生通知负责）；溢出菜单支持设为默认、改别名、删除（二次确认 + Snackbar 撤销，撤销仅恢复本地记录）。下拉刷新同时刷新额度/统计/设备，页面无任何刷新按钮；状态齐全（骨架/空/错误可重试/数据），网络错误在已有数据时保留旧数据并显示可重试提示，登录失效给出「去我的页重新登录」。
- 验证：`flutter pub get`；`flutter analyze` 0 issue；`flutter test` **108 通过**（新增首页 view-model 17 项、首页 widget 13 项、外壳 4 项、启动 1 项）；`flutter build apk --debug --target-platform android-arm64` 成功；另构建 `--dart-define=USE_FAKE_DATA=true`（含 x86_64）与真实 debug APK 安装到模拟器逐屏核对：数据态（深色/浅色/纯黑）、200% 字体、横屏 NavigationRail、启动→停止与 Snackbar、溢出菜单、统计说明、添加入口占位页、未登录真实通道、`FAKE_SCENARIO=error/empty` 的错误/空设备状态。`check_core_unchanged.sh` 通过（34 个 CORE 文件未变）；未改 Kotlin/core，未新增依赖/权限/组件。
- 改了哪些文件：新增 `flutter_app/lib/app/{app,app_shell,app_routes,placeholder_detail_page}.dart`、`flutter_app/lib/features/home/**`（page/controller/state/widgets）、`flutter_app/lib/features/tasks/tasks_page.dart`、`flutter_app/lib/features/me/me_page.dart`、`flutter_app/lib/data/repositories/device_state_repository.dart`、`flutter_app/test/features/home/**`、`flutter_app/test/app/**`；修改 `flutter_app/lib/main.dart`、`flutter_app/lib/data/providers.dart`、`flutter_app/lib/data/repositories/device_repository.dart`、`flutter_app/lib/data/fake/fake_data.dart`、`flutter_app/lib/l10n/strings.dart`、`flutter_app/lib/theme/{app_theme,app_tokens,app_typography}.dart`、`flutter_app/lib/widgets/metric_card.dart`、`flutter_app/test/widget_test.dart`；更新 `docs/PROGRESS.md`。
- 下一会话需知：会话 5 做「我的 + 账号 + 登录」。外壳已提供 `HomePage(onOpenMe:)` 回调与 `AppTab`；登录失效提示已接到「我的」页，但该页现在是占位，需要替换为真实账号卡/账号管理/设置。`AccountApi.listAccounts`、`LoginApi`、`SettingsApi` 的 bridge 已在会话 2 就绪；账号切换后首页需要刷新（可复用 `homeControllerProvider.refresh()` 或 invalidate）。`FAKE_SCENARIO=empty|error|slow` 仅用于 debug 手动验证，不要写进正式构建。设备默认/删除后的桌面小部件刷新缺口留给会话 8（见已知问题）。

### 会话5（我的 + 账号 + 登录）
- 做了什么：按 `docs/UI_SPEC.md` 实现「我的」页：当前账号卡（首字母头像/脱敏手机号/用水与积分状态 Chip）、账号列表单选切换（唯一切换入口）、添加账号、每个账号的「用水登录 / 积分登录」状态 Chip 与各自「重新登录」、溢出菜单（检查登录状态 / 复制用水或积分登录信息 / 删除）、删除二次确认；设置分组为外观、水量显示与兑换比例、应用更新、关于（debug 构建保留调试入口）。外观页接入 `ThemeController`：种子色 BottomSheet 色板、动态取色（不支持时禁用并说明，Android 12+）、深色模式三档、纯黑开关。水量页逐项保留原 `WaterUsageSettingsDialog` 功能：显示预估水量开关、金额↔水量统一比例、恢复默认 0.16/500、说明文案、保存；数值校验只走 `SettingsApi`（金额 0 由 Kotlin 拒绝，Dart 不复制规则）。应用更新页：当前版本、检查更新（进行中状态）、更新内容与「前往下载」、自动检查频率；新增 bridge `checkUpdateIfDue`（到期判断留在 Kotlin）/`appVersion`/`openExternalUrl`，`AppShell` 启动与回前台按策略自动检查，结果经 `watchUpdateStatus`（replay=1）呈现；仍无进程内下载/安装（D32）。关于页显示版本、开源地址、GPL-3.0 与免责声明。登录页：短信全流程（手机号 → 图形验证码 → 发送短信 → 输入验证码 → 登录），刷新图形验证码后焦点回到图形码输入框、发送成功后的 60 秒倒计时防重复、用水/积分通道切换、重新登录按通道区分（脱敏手机号提示，D28）、手机号实时校验、正确的数字键盘与粘贴、错误文案具体可操作、不打印手机号/验证码。账号切换/删除/登录成功后自增 `accountRevisionProvider`，首页重新拉取当前账号数据（D27），不缓存 token。新增 view-model 与 widget 测试，更新会话 4 的外壳测试。
- 验证：`flutter analyze` 0 issue；`flutter test` **162 通过**（新增 MeController 10 项、LoginController 9 项、UpdateController 9 项、WaterUsageController 5 项、FakeAccountStore 3 项、Me 页 widget 7 项、Appearance widget 3 项、Login 页 widget 6 项，以及「账号切换信号触发首页刷新」）；`flutter build apk --debug --target-platform android-arm64` 成功；`flutter_app/android ./gradlew testDebugUnitTest` BUILD SUCCESSFUL；`check_core_unchanged.sh` 通过（34 个 CORE 文件逐字节一致）；`gen_pigeon.sh` 连续运行生成文件 hash 不变（幂等）。
- 手工验证（模拟器，x86_64 fat debug）：真实通道构建验证未登录空态、真实 `SettingsApi` 读取/保存/金额 0 校验、真实自动检查更新（GitHub 返回「已是最新正式版」）、版本号与关于页；`USE_FAKE_DATA=true` 构建验证完整短信登录（fake 验证码）、新增「账号 3」、切换账号后首页账号标签同步、删除二次确认、重新完成积分登录入口、外观（深色/纯黑/靛蓝种子色/动态取色）与更新检查对话框。真机真实账号的添加/重新登录/切换/删除未执行（无凭据，见已知问题）。
- 改了哪些文件：新增 `flutter_app/lib/data/account_revision.dart`、`lib/data/repositories/login_status_repository.dart`、`lib/data/fake/fake_account_store.dart`、`lib/features/me/{me_page,me_controller,me_state,appearance_page,water_usage_page,water_usage_controller,update_page,update_controller,about_page}.dart`、`lib/features/me/widgets/**`、`lib/features/login/{login_page,login_controller,login_state}.dart`、`lib/features/login/widgets/**`、`lib/l10n/strings_me.dart`、`lib/l10n/strings_login.dart`、`lib/widgets/inline_error_notice.dart`、`test/features/{me,login}/**`、`test/data/fake_account_store_test.dart`、`test/support/memory_account_repository.dart`；修改 `flutter_app/pigeons/bridge_api.dart`、`android/.../bridge/{UpdateApiImpl,EventStreams}.kt` 与 Pigeon 生成文件、`lib/data/{providers,generated/bridge_api.g.dart}`、`lib/data/repositories/{account,login,settings,update}_repository.dart`、`lib/data/fake/fake_data.dart`、`lib/features/home/{home_controller,home_page,widgets/home_device_section,widgets/home_notice}.dart`、`lib/features/me/me_page.dart`（替换占位）、`lib/app/app_shell.dart`、`lib/l10n/strings.dart`、`lib/theme/app_tokens.dart`、`lib/widgets/widgets.dart` 及既有测试；更新 `docs/PROGRESS.md`、`docs/bridge-coverage.md`。
- 下一会话需知：任务页直接复用 `AccountApi.listAccounts` 取当前账号；账号变更可监听 `accountRevisionProvider`（或像首页一样在 build 中 `ref.listen`）重新拉取，不要缓存 token。`AppShell` 已有自动检查更新与事件订阅，任务页不要重复实现。`FakeAccountStore` 与 `MemoryAccountRepository` 可用于无需真机的页面测试；真实账号的添加/切换/删除仍需真机手工复验（清单 20–23）。`MePage` 启动即预构建，若任务页打开后账号缓存过久，可在会话 6 一并处理懒加载。

### 会话6（任务页）
- 做了什么：按 `docs/UI_SPEC.md` 实现任务页：顶部状态卡（可运行账号数 + 全宽「运行今日任务」主按钮；运行中显示进度条、逐账号当前任务与频控说明；完成后显示「已确认增加 N 积分」+「按官方累计积分确认，包含运行期间从其他途径获得的积分」说明，未确认到账时显示「暂未确认有积分增加」）；运行记录按账号分组（脱敏账号、时间、结果图标+文字、「已核验 +N 分」Chip、展开/收起；「请求成功」与「已核验积分变化」分开呈现）；骨架/空/错误/数据四态；风险提示 AlertDialog 逐字沿用原 `TaskRiskDialog`，不可关闭，确认走原生 `TaskRiskConsent`（未确认时进入任务页即弹出，返回键/点外部无效）；运行经 `TaskApi.startTasks`（前台服务执行），Dart 订阅 `TaskRunStream` 展示进度与逐账号结果；回前台/切回任务页用 `refresh()` 拉取最新快照兜底；通道 `RISK_CONSENT_REQUIRED` 重新弹风险、`RATE_LIMITED` 展示原文 + 原因；Dart 不解析日志、不计算积分。bridge 新增 `TaskApi.taskOverview()`（复用 `TaskUiStateFactory`）与 `TaskRunSnapshot.records`（`TaskRunRecord`），实现 `TaskRunTimeline`（时间 + 账号 + 结果 + 已核验积分，复用 `TaskLogFormatter`）；新增 `TasksController`/`TasksState`、任务页组件、`TaskRunRepository` 事件流与 Fake、`FakeTaskRunRepository.simulateRun()`；`IndexedStack` 隐藏页改用 `TickerMode` 关闭骨架动画。
- 验证：`flutter analyze` 0 issue；`flutter test` **188 通过**（新增任务 view-model 15 项、任务页 widget 9 项，并更新外壳/契约测试）；`flutter_app/android ./gradlew testDebugUnitTest` BUILD SUCCESSFUL（188 项，含新增 `TaskRunTimelineTest` 11 项）；`flutter build apk --debug --target-platform android-arm64` 成功；`gen_pigeon.sh` 连续运行生成文件 hash 不变（幂等）；`check_core_unchanged.sh` 通过（34 个 CORE 文件逐字节一致）。
- 手工验证（模拟器，x86_64 fat debug）：真实通道验证首次进入风险提示（原文案、返回键不关闭）、确认后持久化、0 账号空态与「去我的页」；`USE_FAKE_DATA=true` 构建验证运行中（按钮禁用/进度条/逐账号状态/频控说明）、部分失败（失败记录 + 已核验 +5 分 + 不暗示到账）、退到后台再回来恢复到最新结果、深色/纯黑、横屏 NavigationRail + 限宽。真机真实账号的任务运行与通知栏一致性未执行（无凭据）。
- 改了哪些文件：新增 `flutter_app/lib/features/tasks/{tasks_controller,tasks_state}.dart`、`lib/features/tasks/widgets/{task_status_card,task_record_card,task_risk_dialog,tasks_skeleton}.dart`、`lib/l10n/strings_tasks.dart`、`lib/data/repositories/task_run_repository.dart`、`lib/data/fake/fake_task_data.dart`、`flutter_app/android/.../bridge/TaskRunTimeline.kt`、Kotlin `TaskRunTimelineTest.kt`、`test/features/tasks/**`、`test/support/scripted_task_repository.dart`；修改 `flutter_app/pigeons/bridge_api.dart` 与 Pigeon 生成文件、`android/.../bridge/{TaskApiImpl,BridgeRegistrar}.kt`、`lib/data/{providers,repositories/task_repository,fake/fake_data}.dart`、`lib/features/tasks/tasks_page.dart`（替换占位）、`lib/app/app_shell.dart`、`lib/l10n/strings.dart` 及既有测试；更新 `docs/PROGRESS.md`、`docs/bridge-coverage.md`。
- 下一会话需知：会话 7 做「添加设备、额度详情（钱包/积分）、消费记录」。任务页已提供 `TasksController.refresh()` 与 `TaskApi.taskOverview()`，钱包/积分数据继续走 `WalletApi` / `DashboardSummary`，不要在 Dart 复制兑换或任务规则。`TaskRunTimeline` 的时间记录与「自动任务在应用未打开时启动」的时间偏差见已知问题；通知栏进度与页面一致性需真机复验（清单 32）。

### 会话7（二级页：添加设备 / 额度详情 / 消费记录）
- 做了什么：按 `docs/UI_SPEC.md` 二级页与任务要求实现三页。添加设备页：原生 Quickie 扫码 + 手动输入，扫码结果经 `ScanApi`/`DeviceIdParser` 归一化；`DeviceApi.inspectDevice` 在 Kotlin 做解析预览与重复判断，保存仍走原 `addDevice`；相机权限被拒/永久拒绝时给「去系统设置 / 重新尝试 / 改为手动输入」引导；无效二维码、重复设备、同步/保存失败均有明确文案；成功后把结果带回首页并刷新设备列表。额度详情页：分段「钱包 / 积分」；钱包段含钱包选择、余额、服务端充值产品、确认对话框、原生支付宝、返回后自动核对、待核对订单查询与本地恢复；积分段含多账号积分概览、可用/累计积分与金额、最近记录分页展开、积分兑换（档位/最大份数/合计金额由 Kotlin 计算）；原 ScoreActivity 的接水消费按任务 3 独立到消费记录页。消费记录页：按账号（仅用水登录账号）查看、首页/加载更多分页、`hasMore` 与页码状态、空态/错误重试、逐笔金额与核心估算水量、可展开支付明细（parts）。bridge 增量见 D40/B-038~B-044，未改 CORE、未新增依赖/权限/导出组件。
- 验证：原工程基线 `./gradlew testDebugUnitTest assembleDebug` BUILD SUCCESSFUL；`flutter analyze` 0 issue；`flutter test` **247 通过**（新增添加设备 view-model 10 项 + widget 6 项、钱包 view-model 15 项 + widget 5 项、消费记录 view-model 12 项 + widget 6 项，以及 200% 字体不溢出、契约测试扩展）；`flutter_app/android ./gradlew testDebugUnitTest` BUILD SUCCESSFUL；`flutter build apk --debug --target-platform android-arm64` 成功；`gen_pigeon.sh` 连续运行生成文件 hash 不变；`check_core_unchanged.sh` 通过（34 个 CORE 文件逐字节一致）；`git check-ignore -v secrets.properties` 有输出且 `git log --all -- secrets.properties` 为空。
- 手工验证（模拟器）：`USE_FAKE_DATA=true` fat debug 验证首页 → 额度详情（钱包余额/产品/确认框/充值成功卡/积分概览/兑换按钮）、消费记录（账号卡/金额与水量/加载更多）、添加设备（扫码自动填入 dev-3、保存后返回首页并出现 dev-3 且为默认设备）、深色主题与窄屏布局；真实通道 fat debug 验证启动无崩溃、未登录空态与原生通道注册。真实账号/相机/真实支付未执行（见已知问题与清单 36–40）。
- 改了哪些文件：新增 `flutter_app/lib/features/device_add/**`、`lib/features/quota/**`、`lib/features/consumption/**`、`lib/l10n/strings_{device_add,quota,consumption}.dart`、`lib/data/repositories/score_repository.dart`、`lib/data/pending_recharge_store.dart`、Kotlin `bridge/ScoreApiImpl.kt`、`test/features/{device_add,quota,consumption}/**`；修改 `flutter_app/pigeons/bridge_api.dart` 与 Pigeon 生成文件、`android/.../bridge/{DeviceApiImpl,ScanApiImpl,WalletApiImpl,StatsApiImpl,AccountApiImpl,BridgeRegistrar}.kt`、`lib/data/{providers,repositories/{device,scan,wallet,stats},fake/{fake_data,fake_account_store}}.dart`、`lib/app/{app_routes,app_shell}.dart`、`lib/features/home/home_page.dart`、`lib/widgets/common_dialog.dart`、`lib/l10n/strings.dart`、`test/data/repositories_contract_test.dart`、`test/features/home/home_page_test.dart`、`test/support/memory_account_repository.dart`；更新 `docs/PROGRESS.md`、`docs/bridge-coverage.md`。
- 下一会话需知：会话 8 做原生周边（桌面小部件/磁贴/通知/图标/启动页），不要再改这三页的数据规则。新增 bridge：`DeviceApi.inspectDevice`、`ScanApi.openAppSettings`、`WalletApi.loadExchangeOptions/exchangeQuote`、`ScoreApi.loadScoreOverview`；`AlipayResultData.orderId` 与 `RechargeCheckResult` 已在 Dart repository 中封装。消费记录金额/水量由 `StatsApi.loadBillPayment` 返回，不要在 Dart 重新估算；积分/兑换规则继续只在 Kotlin。

### 会话8（原生周边：跳转 / 小部件 / 磁贴 / 通知 / 图标 / 启动页）
- 做了什么：① 跳转：通知（接水进行中/完成、任务进度）/ 磁贴未配置 / 小部件未配置的 Intent 目标由已删除的 Compose `ConfigActivity` 改为 `MainActivity` + `NativeRoutes`（`EXTRA_ROUTE=home`、恢复标记沿用原 key），删除会话 1 的占位类；`MainActivity` 新增 `com.dayu.zhishui/native_entry` 通道，冷启动 `takeInitialEntry`、热启动 `onNewIntent` 推送，Extras 消费后移除；Dart 侧 `NativeEntry` 解析路由、未知/缺失兜底首页，`AppShell` 收到入口先回根页再切页，恢复标记显示逐字沿用 `ConfigActivity.kt:136` 的提示；② 小部件：`widget_water.xml` 重做（24dp 卡片、胶囊主按钮 52dp、15sp/12sp `sans-serif-medium`、垂直居中），配色改资源（浅/深静态 + `values(-night)-v31` 动态取色），文案与 `WaterWidgetProvider.buildViews` 数据来源不变；③ 磁贴：图标/状态样式随主题（系统着色），标签、`STATE_INACTIVE/ACTIVE`、点击逻辑不变；④ 通知：统一 smallIcon + `setColor(notification_accent)`，渠道与文案不变；⑤ 图标：Adaptive Icon + `monochrome`（anydpi-v33），manifest `icon/roundIcon` 指向 `@mipmap/ic_launcher`；启动页改 Android 12+ SplashScreen API（浅/深各一套），`launch_background` 用主题底色；⑥ bridge 新增 `WidgetRefresh`，恢复设备新增/删除/设为默认后的小部件刷新。
- 验证：`flutter analyze` 0 issue；`flutter test` **258 通过**（新增 native_entry 解析 5 项、通道 3 项、外壳深链 3 项）；`flutter_app/android ./gradlew testDebugUnitTest` BUILD SUCCESSFUL；`flutter build apk --debug --target-platform android-arm64` 成功；`check_core_unchanged.sh` 通过（34 个 CORE 文件一致，其中 4 个仅允许 Intent/颜色差异，且无 `ConfigActivity` 残留）；`gen_pigeon.sh` 未涉及（无 Pigeon 变更）；manifest/资源/APK dex 逐项核对无 `ConfigActivity`。模拟器（x86_64 fat debug）：冷启动 `am start -e EXTRA_ROUTE tasks` 落到任务页、热启动 `--ez EXTRA_OPEN_WATER_RECOVERY true` 回首页并显示恢复提示、磁贴 `cmd statusbar click-tile` 打开 App、小部件添加/渲染（浅色+深色）/点击打开 App、SplashScreen 与自适应图标截图核对。
- 改了哪些文件：新增 `flutter_app/android/.../kotlin/com/water/widget/{NativeRoutes.kt,bridge/WidgetRefresh.kt}`、`flutter_app/lib/app/{native_entry,native_entry_source}.dart`、`test/app/{native_entry_test,native_entry_source_test}.dart`、`test/support/fake_native_entry_source.dart`、`res/mipmap-anydpi-v33/ic_launcher.xml`、`res/drawable/{ic_launcher_foreground,ic_launcher_monochrome,widget_button_bg}.xml`、`res/values-v31/{colors,styles}.xml`、`res/values-night-v31/{colors,styles}.xml`；修改 `MainActivity.kt`、`AppNotifications.java`、`WaterTileService.java`、`WaterWidgetProvider.java`、`TaskForegroundService.kt`（样式行）、`bridge/DeviceApiImpl.kt`、`res/layout/widget_water.xml`、`res/drawable/{widget_card_bg,launch_background}.xml`、`res/drawable-v21/launch_background.xml`、`res/values(-night)/colors.xml`、`AndroidManifest.xml`、`flutter_app/lib/app/app_shell.dart`、`lib/l10n/strings.dart`、`test/app/app_shell_test.dart`、`flutter_app/tool/check_core_unchanged.sh`；删除 `ConfigActivity.kt`、`res/drawable/{ic_launcher,btn_start_gradient}.xml`；更新 `docs/PROGRESS.md`、`docs/bridge-coverage.md`、`docs/design-spec.md`。
- 下一会话需知：会话 9 做清理/回归/发布构建。删除 debug 专属入口（`lib/features/debug/**`、Bridge Playground、`--dart-define=USE_FAKE_DATA` 分支）前先确认清单；`check_core_unchanged.sh` 的 `ALLOWED` 白名单是会话 8 的刻意例外，发布前请复核 4 个文件的 diff；release 构建需验证 R8 不裁剪 `NativeRoutes`/`MainActivity` 的反射使用（`PendingIntent` 直接引用类，通常安全）与图标/启动页资源；真机仍需复验通知点击与小部件/磁贴启动真实设备。


### 会话9（清理、回归、发布构建）
- 做了什么：① 完整性核对：对照 bridge-inventory（B-001~B-046）、feature-checklist 与原 Compose 页面逐条核对，产出「原功能 → 新位置」表（见上）并补齐 5 处遗漏：自动任务页（D51）、任务「仅看失败」（D52）、钱包「前往账户管理」（D53）、通知权限申请/拒绝反馈（D54）、账号设备数摘要；另补回首页回前台刷新与任务完成刷新（D55）。② 重复入口核对：头像/账号切换只在「我的」账号列表，全应用无刷新按钮，钱包与积分只有首页额度卡一个入口，添加设备只有首页 `+`。③ 清理：移原 Compose 工程到 `legacy/`（用户确认，D56）；删除 debug Playground/组件画廊/debug 入口/占位页与文案（D57）；移除 `cupertino_icons`、默认 launcher PNG、模板 README；修复 release R8 规则（D58）与 AGP 9 的 ABI 打包泄漏（D64）。④ 核心一致性：`check_core_unchanged.sh` + 新增 `check_core_vs_tag.sh` 均通过。⑤ 发布构建：arm64 release 27.8 MB，applicationId/版本/ABI/签名方式与 legacy 一致；真实通道 release 在模拟器启动、首页/我的/登录正常；另用 fake-data release 验证已登录首页、启动设备与登录页（证明 R8 产物可用）。⑥ CI 改为 Flutter 构建，发布触发/Secrets/证书校验/R8 mapping/Release 逻辑保持。⑦ README/NOTICE/UI_SPEC/bridge-coverage 更新（Flutter 版本、命令、legacy、miuix 移除、Quickie 保留、自动任务与 B-047~B-049）。
- 验证：`flutter pub get`；`flutter analyze` 0 issue；`flutter test` **274 通过**（新增自动任务 view-model 8 项 + widget 6 项，以及仅看失败、钱包跳转、设备数摘要断言）；`flutter_app/android ./gradlew testDebugUnitTest` BUILD SUCCESSFUL；`flutter build apk --debug --target-platform android-arm64` 成功；`flutter build apk --release --target-platform android-arm64` 成功；`gen_pigeon.sh` 幂等；`check_core_unchanged.sh` / `check_core_vs_tag.sh` 通过；`git check-ignore -v secrets.properties` 有输出且 `git log --all -- secrets.properties` 为空。模拟器：release 冷启动 `TotalTime 1757ms`、TalkBack 三页朗读顺序核对、200% 字体无溢出/无 RenderFlex 日志、fake release 启动设备与登录图形码、安装启动无崩溃。
- 改了哪些文件：新增 `flutter_app/lib/features/me/{auto_task_page,auto_task_controller}.dart`、`flutter_app/test/features/me/{auto_task_controller_test,auto_task_page_test}.dart`、`flutter_app/android/.../bridge/BridgePermissions.kt`、`flutter_app/tool/check_core_vs_tag.sh`；修改 `flutter_app/pigeons/bridge_api.dart` 与 Pigeon 生成文件、`bridge/{BridgeRegistrar,DeviceApiImpl,TaskApiImpl,SettingsApiImpl}.kt`、`lib/data/repositories/settings_repository.dart`、`lib/features/{tasks/tasks_page,quota/quota_page,quota/widgets/wallet_section,home/home_page,me/me_page,me/me_controller,me/me_state,me/widgets/me_settings_section,me/widgets/account_tile,me/about_page}.dart`、`lib/app/{app,app_routes}.dart`、`lib/l10n/{strings,strings_me,strings_tasks,strings_quota}.dart`、`pubspec.yaml`、`pubspec.lock`、`android/app/build.gradle.kts`、`android/app/proguard-rules.pro`、`.github/workflows/android.yml`、`README.md`、`NOTICE`、`docs/{UI_SPEC,bridge-coverage,PROGRESS}.md`、`flutter_app/README.md`；删除 `lib/features/debug/**`、`lib/app/placeholder_detail_page.dart`、`res/mipmap-*dpi/ic_launcher.png`；整体移动 `src/`、`app/`、根 Gradle 文件与 wrapper 到 `legacy/`（Git rename）。
- 下一会话需知：发布前必须用官方 keystore 或 CI 验证「覆盖安装 v5.5.0 + 旧数据保留」与真实账号登录/启停；`legacy/` 不再参与 CI；新增 bridge 方法见 B-047~B-049；`check_core_vs_tag.sh` 的 3 个 BASELINE 文件是会话 0 前既有差异，不是迁移改动；如需再改 CORE，先按 AGENTS §5 询问。

## F1（阶段二）：去掉「积分登录」，统一为单一「登录」

> 会话性质：只改 Dart UI、文案、展示映射与 bridge 适配层的展示字段；**未修改任何 CORE 文件**（`check_core_unchanged.sh` 通过）。
> 分支 `feature/v2-polish`，tag `f1-done`。

### 1. 「积分登录」相关处全量清单（逐条亲自核对源码）

> 表中的「原状态」是本会话开始时的位置；「处理」列说明本次如何处置。

| 位置 | 内容 | 处理 |
|---|---|---|
| `legacy/.../LoginActivity.kt:50-52,116,145,180-189` | 两个入口 `EXTRA_APP`、`IlifeApi.login(..., true)`、按通道给三种成功 Toast | **CORE 原工程，不改**；作为行为基准 |
| `bridge/LoginApiImpl.kt:42-79` | `login(..., platform)` 收通道参数、成功文案三分支（含「积分登录已完成…」） | 改为单一成功文案「登录已完成；额度、积分与任务随登录可用。」；网络调用与参数不变 |
| `pigeons/bridge_api.dart:49,58,104-121,360` | `LoginPlatformEnum`、`LoginResult`、`AccountSummary.appLoginStatus/alipayLoginStatus`、`AccountLoginStatus.appStatus/alipayStatus`、`login(phone, smsCode, platform)` | **保留**（D70）；Dart UI 不再读 `alipay*` |
| `pigeons/bridge_api.dart:89-102` | `DashboardSummary.appLoginStatusText/alipayLoginStatusText` | **保留**；Dart 从未展示，后续也不再展示 |
| `lib/features/login/login_header.dart`（原 54-67,100-103） | 「用水登录 / 积分登录」ChoiceChip 通道切换 | **删除**；头部只留说明、重新登录提示、下一步提示、隐私说明 |
| `lib/features/login/login_page.dart`（原 19-24,107-112） | `initialPlatform` 入参、按通道切换标题 | **删除**；只留 `maskedPhone`，标题「登录账户 / 重新登录」 |
| `lib/features/login/login_state.dart`（原 32,71-79） | `platform`、`platformTitle`、`actionLabel`（完成用水/积分登录） | **删除通道字段**；动作文案统一「登录」 |
| `lib/features/login/login_controller.dart`（原 17,37-46,180） | `LoginArgs = (platform, maskedPhone)`、`setPlatform` | 改为 `LoginArgs = String maskedPhone`；`login()` 固定传 `LoginPlatformEnum.app`（不改变请求参数） |
| `lib/l10n/strings_login.dart`（原 4-14） | 通道标题/说明/动作、重新登录标题两种 | 统一：副标题、`action`、`reloginTitle` |
| `lib/features/me/widgets/account_tile.dart`（原 53-54,131-143,157-166,224-227） | 两个状态 Chip、两个「重新登录」、两个复制菜单项 | 改为 1 个状态 Chip + 1 个「重新登录」+ 1 个「复制登录信息」 |
| `lib/features/me/widgets/current_account_card.dart`（原 72-88） | 当前账号卡两个状态 Chip | 改为 1 个登录状态 Chip |
| `lib/features/me/widgets/account_status.dart`（原 4-11） | 状态文案→色调（含「随用水」） | 改为单登录状态枚举 + 映射（D69） |
| `lib/features/me/me_page.dart`（原 186-200,227-232,242-256） | `_openLogin(platform:)`、`_relogin(app:)`、`_copy(app:)` | 去掉通道参数，重新登录/复制各只有一个入口 |
| `lib/features/me/me_controller.dart`（原 154-166） | `copyToken(accountId, app)` | 改为 `copyToken(accountId)`，内部固定 `app=true` |
| `lib/l10n/strings_me.dart` | 用水/积分登录状态与复制文案 | 改为「登录状态 / 有效 / 已失效 / 未登录 / 未检测」「复制登录信息」 |
| `lib/l10n/strings.dart:25,76-78` | 恢复提示「用水登录信息」、首页「尚未完成用水登录 + 选择用水登录」 | 改为「登录信息」「尚未登录…短信登录」 |
| `lib/l10n/strings_quota.dart:15-17` | 「需要用水登录…使用用水登录信息」 | 改为「需要登录…随登录可用」 |
| `lib/l10n/strings_consumption.dart:7,17` | 「完成用水登录后可查看/请先完成用水登录」 | 改为「登录后…」 |
| `lib/data/fake/fake_data.dart:73,102,111-112`、`fake_account_store.dart:36-75` | FAKE 登录按通道分别写两种状态 | 改为单一登录：任何通道都只写「App 凭据 + 有效」 |
| `bridge/AccountApiImpl.kt:146-151` | `appLoginStatus/alipayLoginStatus` 展示映射（含「随用水登录可用」） | **保留**（DTO 字段仍在，UI 不读）；`appLoginStatus` 的来源规则未改 |
| `bridge/EventStreams.kt:81-85` | 登录状态事件流仍推 `alipayStatus` | **保留**（契约不变） |
| `bridge/TaskUiState.kt:44` | 任务摘要「请完成用水登录或积分登录」 | 文案改「请先完成登录」，判断不变 |
| `bridge/TaskApiImpl.kt:50` | `NO_ACCOUNTS` 文案「…请先完成用水登录或积分登录」 | 改「没有可运行账号，请先登录账号」 |
| `bridge/DeviceApiImpl.kt:128` | 启动设备失败「…并选择用水登录」 | 改「请用同一手机号再次短信登录」 |
| `bridge/WalletApiImpl.kt`（7 处） | 「需要用水登录」 | 改「需要登录」 |
| `bridge/LoginUiState.kt:1-8`（+ `LoginUiStateFactoryTest`） | 旧通道枚举与文案 | **不改不删**：运行时无调用，仅单测引用（D71） |
| `CORE: WaterApi.java:24,44` | 「启动失败：用水登录未通过验证…」 | **不改**（CORE），见已知风险 |
| `CORE: ui/DashboardUiState.kt:67,165,170` | 「完成用水登录后即可使用设备」「随用水登录可用」「用水登录… · 积分登录…」 | **不改**（CORE）；DTO 仍传，Dart 不展示 |
| `CORE: TokenValidity.kt:19-23` | `expiredMessage` 的「用水登录（App）/积分登录（支付宝）」 | **不改**（CORE） |
| `CORE: TokenImportResolver.kt:116` | 「设备与积分登录信息的位置已自动调整」 | **不改**（CORE，且无 UI 入口） |
| `CORE: TaskForegroundService.kt` | 任务日志的「App / 支付宝」平台标签、`useApp = !account.hasToken()` | **不改**（CORE）；通道选择未改 |
| 通知文案 | `AppNotifications` / `TaskNotificationTextFormatter` 中无「用水登录/积分登录」字样（已 grep 核对） | 无需改动 |
| 文档 | `docs/UI_SPEC.md` 我的页/登录页/称呼条款 | 已同步 |
| 测试 | `login_controller_test`、`login_page_test`、`me_page_test`、`me_controller_test`、`fake_account_store_test`、`tasks_run_controller_test` | 已更新 |

### 2. UI 改动

- 登录页：只有一种短信登录；标题「登录账户」/「重新登录」，动作按钮「登录」，副标题「用手机号短信登录，额度、积分与任务随登录可用。」；不再有通道 Chip。刷新图形码后焦点回图形码、60 秒倒计时等既有行为不变。
- 我的页：当前账号卡 1 个登录状态 Chip；账号列表每张卡 1 个「登录状态」Chip（有效/已失效/未登录，原生未返回前显示「未检测」）+ 1 个「重新登录」；菜单为「检查登录状态 / 复制登录信息 / 删除账号」。
- 复制入口固定复制 App 凭据；历史 1,5 凭据不展示、不复制、不迁移。
- 「导入登录信息」入口：**本就不存在**（F0 parity 报告 D 部分已核实：原工程 `AccountsScreen.TextEntryDialog` 只在 androidTest 使用，`TokenImportResolver.resolve` 只被单测调用）。因此没有可移动的入口；按任务要求保留「导出/复制」能力并收敛为单一入口。

### 3. 通道层

- 没有任何 Pigeon 文件被修改（未运行 `gen_pigeon.sh`；生成文件 hash 未变）：`LoginPlatformEnum` 仍是登录方法参数，只是 Dart 固定传 `app`。
- `AccountSummary.appLoginStatus` / `AccountLoginStatus.appStatus` 仍是 UI 读取的唯一登录状态来源；`alipay*` 字段变成「仅 DTO 传输、UI 不读」。
- 登录请求参数、签名、通道标识（`asApp = true`、`ApplicationType 1,1`、`3.1.9`）与任务通道选择全部未改。

### 4. 验证（本机实测，2026-12-03）

| 命令 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!**（1.4s） |
| `flutter test` | **275 通过**（All tests passed!）；新增「每个账号只有一个登录状态 Chip」「重新登录只有一个入口」等断言 |
| `cd flutter_app/android && ./gradlew testDebugUnitTest` | **BUILD SUCCESSFUL**（96 tasks） |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（`build\app\outputs\flutter-apk\app-debug.apk`，15.9s） |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE 文件一致；4 个仅 Intent/颜色差异） |
| `git check-ignore -v secrets.properties` / `git log --all -- secrets.properties` | 有输出 / 为空 |
| 模拟器（`--dart-define=USE_FAKE_DATA=true` debug，x86_64） | 截图核对：我的页当前账号卡 1 个「有效」Chip；账号卡 1 个「登录状态 + 有效/未登录」Chip + 1 个「重新登录」；溢出菜单只有「检查登录状态 / 复制登录信息 / 删除账号」；点「重新登录」进入标题「重新登录」的统一登录页（无通道切换、按钮「登录」）。首页/任务/设备数据照常显示 |

### 5. 已知风险（供 F7 评估）

1. **UI 不再显示，但核心仍可能使用 1,5 token**：`Account.token` 未删除、未迁移；`TaskForegroundService.kt:265`（`useApp = !account.hasToken()`）、`:359`、`:435` 在存在 `token` 时优先走 1,5 通道；`IlifeApi` 的积分/任务接口按通道切换签名与版本头。若用户机器上仍留有历史导入（1,5）凭据，**任务会继续用旧通道，而新 UI 无法看到、也无法区分**，只能通过「重新登录」覆盖 appToken。F7 需决定：是否提供「清除历史凭据」、是否在只读诊断信息里明示通道、或保持现状。
2. **CORE 内仍保留二分文案**：`WaterApi.java:24,44`（设备启动失败提示，会以 Snackbar/通知形式出现）、`ui/DashboardUiState.kt:67,165,170`（DTO 仍传 `appLoginStatusText/alipayLoginStatusText`，Dart 不再展示）、`TokenValidity.kt:19-23`（登录过期提示，会出现在部分失败文案里）、`TokenImportResolver.kt:116`、`TaskForegroundService` 日志里的「App / 支付宝」。统一这些需要走 AGENTS 阶段二 B 的 CORE allowlist 流程。
3. `bridge/LoginUiState.kt` 是含旧通道文案的死代码（仅单测引用），本会话刻意不删（D71）；`grep` 时会被误认为「还有积分登录入口」。
4. 登录成功文案改动后，真机上「同一手机号已有历史 1,5 凭据」的账号登录只会显示统一文案，不再提示两种凭据并存——这与 UI 不展示 1,5 凭据一致，但排障信息变少。

### 6. 你需要手动验证的清单（真机，F1 新增；其余沿用下文 0–52 条）

53. **单一登录**（真机 + 可收短信）：我的 →「添加账号」→ 登录页标题「登录账户」、没有任何「用水登录/积分登录」切换 → 完成手机号 → 图形码（刷新后焦点回图形码）→ 短信（60 秒倒计时）→ 输入验证码 →「登录」；预期成功提示「登录已完成；额度、积分与任务随登录可用。」，回到「我的」并出现新账号，账号卡状态 Chip 为「有效」。
54. **单一状态 Chip**（真机）：登录后进入「我的」→ 当前账号卡只有 1 个状态 Chip；账号列表每张卡只有 1 个「登录状态」Chip 与 1 个「重新登录」，页面上不再出现「积分登录」字样；原生检查返回前短暂显示「未检测」，随后为「有效」。
55. **单一重新登录入口**（真机）：对某账号点「重新登录」→ 登录页标题「重新登录」并显示该账号脱敏号；完成流程后该账号仍为当前账号、状态回到「有效」；另一账号的凭据不受影响。断网时点「检查登录状态」→ 状态变「已失效」且可重新登录。
56. **历史 1,5 凭据不可见**（真机 + 覆盖安装旧版）：用带历史导入凭据的旧数据启动 → 我的页只显示一个登录状态，看不到「积分登录」；账号菜单只有「复制登录信息」。运行一次任务 → 预期仍按核心既有通道选择执行（有 1,5 token 时用旧通道），行为与改动前一致；不要求 UI 提示通道。
57. **通道与行为不变**（真机 + 真实账号）：登录 → 首页额度/统计恢复；启动并停止一台设备；运行今日任务 → 通知栏进度与结果正常；切换账号 → 首页数据跟随。以上除文案外应与 F0 版本完全一致。

### 7. 下一会话需知（F2 起）

- 登录状态只有一个来源：`AccountSummary.hasAppToken + appLoginStatus`（`lib/features/me/widgets/account_status.dart` 的 `accountLoginState`）。不要再读 `alipayLoginStatus`/`appLoginStatusText`/`alipayLoginStatusText`。
- 重新登录入口只在 `AccountTile`（1 个/账号）；`LoginPage` 只有 `maskedPhone` 一个入参，需要通道时不要再加回来（登录请求固定 `LoginPlatformEnum.app`）。
- `copyTokenToClipboard(accountId, app)` 的原生契约仍在，UI 固定传 `true`；若将来要恢复「复制 1,5 凭据」需先解决 F1 §5 的风险 1。
- CORE 文案与 1,5 token 的处置属于 F7；任何 CORE 改动必须先走 `docs/core-change-allowlist.md` 并更新 `check_core_unchanged.sh`（该脚本目前仍为硬编码白名单，F0 已记录）。



## F2（阶段二）：首次启动免责声明与协议 + 可跳过的登录引导

> 会话性质：只改 Dart UI / l10n / 静态资源 / 测试 / 文档；**未修改任何 CORE 文件**（`check_core_unchanged.sh` 与 `check_core_vs_tag.sh` 均 OK），未改 Pigeon 契约（未运行 `gen_pigeon.sh`），未新增依赖/权限/组件。
> 分支 `feature/v2-polish`，tag `f2-done`。流程参考 FlClash「接受免责声明后才启动核心」的思路，**文案全部自写**，没有复制 FlClash 的任何文本；事实全部来自 `docs/privacy-facts.md`。

### 重要前置：这些文本不构成法律意见
**本会话产出的《免责声明与使用条款》《隐私说明》《开源许可》是工程人员按代码事实起草的初稿，不构成法律意见。正式发布前，建议请律师按目标发行地区与平台政策逐条审阅并定稿。** 起草时已遵循：不写「完全免责」（明确保留法律强制责任）、不声称获得服务方授权、不隐瞒真实联网行为（隐私说明逐条列出访问的地址与保存的数据）。

### 1. 查证结果（`docs/privacy-facts.md`）

| 项目 | 结论 |
|---|---|
| 业务联网 | 全部经 `IlifeApi`（`HttpURLConnection`）发往**服务提供方网关**（地址由构建参数 `API_GATEWAY` 注入，仓库无真实域名），路径 `/captcha/`、`/acc/*`、`/bill/*`、`/prd/lst`、`/trans/prepay/21`、`/ui/app/master`、`/dev/*` |
| 更新检查 | GitHub / Gitee 的 latest Release API（8 秒超时、ETag），自动模式两源取高版本；应用内下载固定资产名 APK 与 `.sha256` |
| 用户主动打开 | 关于页的上游项目（GitHub）、问题与权利方联系（GitHub Issues）、更新页「打开发布页」（GitHub/Gitee 发布页），均由系统浏览器打开 |
| 图片/字体 CDN | **无**（Dart 无 `NetworkImage`/`FontLoader`，未声明资源与字体，图标为内置 Material Icons） |
| 本地数据 | 全部在应用私有目录、`allowBackup=false`：`accounts_cfg`（账号/完整手机号/凭据/设备与别名）、`usage_history_v1`（本地用水账本）、`water_usage_settings`、`auto_tasks`、`task_risk_consent`、`app_updates`、`appearance_settings`（旧键保留）、Flutter 的 `flutter.theme.*`、`flutter.wallet.pending_recharge.*`，以及 F2 新增的 `flutter.legal.*` |
| 统计 / 崩溃上报 / 广告 | **无**（依赖清单与代码均无相关 SDK） |
| Flutter 插件 | 仅 `dynamic_color`（本地读取）、`jni`、`shared_preferences_android`，均不联网 |
| 第三方 SDK | 支付宝 SDK（仅用户主动充值时拉起支付）、Quickie + 随包内置 ML Kit 条码模型（本机识别，不联网、不上传图像） |
| 权限 | 9 项（与原工程一致）：INTERNET、CAMERA、POST_NOTIFICATIONS、FOREGROUND_SERVICE(+DATA_SYNC)、RECEIVE_BOOT_COMPLETED、SCHEDULE_EXACT_ALARM、REQUEST_IGNORE_BATTERY_OPTIMIZATIONS、WAKE_LOCK + 磁贴绑定权限；`camera` 为 required=false 的可选特性 |
| 是否向开发者服务器发送 | **无** |

### 2. 文档（`flutter_app/assets/legal/`，简体中文，面向普通用户）

| 文件 | 版本 | 要点 |
|---|---|---|
| `disclaimer.md`《免责声明与使用条款》 | `2026-12-03-1` | 非官方且无授权关系；仅可使用本人有权访问的账号与设备；遵守服务方规则；服务方可能限制账号/冻结积分/变更接口且后果自负；积分任务风险（沿用并强化 README 的「积分冻结、提示成功未到账仍未解决」、请求成功≠到账）；按现状提供＋「法律规定不得免除或限制的责任不受本条款限制」；不得用于侵害他人权益；开源与上游致谢（GPL-3.0、上游 MIT、FlClash 等）；条款版本变化后重新同意的规则 |
| `privacy.md`《隐私说明》 | 同上 | 只写已核实事实：访问的地址（服务方网关、GitHub、用户主动打开的页面）、明确列出「不上传、无统计/崩溃/广告」、本机保存的 6 类数据、权限逐条用途、第三方组件（支付宝/扫码）、清除数据（删除账号 / 清除数据 / 撤回同意 / 卸载）、无法删除服务端数据 |
| `licenses.md`《开源许可》 | 同上 | **占位，F8 补全**（已列本项目 GPL-3.0、上游与主要依赖致谢与待补全清单） |

### 3. 首次启动流程（Dart）

```
原生 SplashScreen → Flutter 首帧 → 读取同意记录（shared_preferences，纯本地）
  ├─ 无记录 / 版本落后 → 使用须知页（全屏）
  │     └─「同意并继续」→ 写入版本+时间 → 欢迎/登录引导页
  │           ├─「暂不登录，先看看」→ 进入应用外壳（未登录首页，之后不再弹）
  │           └─ 短信登录成功 → 进入应用外壳
  └─ 记录有效 → 直接进入应用外壳
```

- **使用须知页**（`lib/features/legal/usage_notice_page.dart`）：标题、可滚动摘要 7 条、「查看完整条款」「查看完整隐私说明」两个入口、底部固定「同意并继续」（主）+「不同意并退出」（次）。**没有预先勾选的复选框**；系统返回键、AppBar 返回箭头、侧滑返回都按「不同意」处理（二次确认 → 退出，取消则继续阅读）。
- **欢迎/登录引导页**（`welcome_page.dart`）：复用正式 `LoginForm`（手机号 → 图形码 → 短信），底部固定「暂不登录，先看看」+「未登录也可以先浏览…」说明 +「阅读隐私说明」。跳过与登录互不绑定。
- **同意记录**：`ConsentStore`（`flutter.legal.consent_version`/`consent_at`），判定见 D76。
- **未同意前的联网**：`AppGate` 在 notice/welcome 阶段**不构建 `AppShell`**，因此首页/任务/我的页的 provider 都不存在，更新检查、设备同步、登录状态检查等一个都不会发出（D75、测试见 §5）。
- **关于页新增**（`about_page.dart`）：法律信息分组 = 使用须知 / 隐私说明 / 开源许可三个阅读入口 + 当前同意的条款版本与时间 + 「撤回同意并退出」（二次确认；清除记录并退出，不删账号设备数据）。

### 4. 无障碍与主题

- 所有控件均有 Semantics：摘要卡片合并为「标题。正文」一条，标题 `header: true`，「同意并继续/不同意并退出」为独立可聚焦按钮，阅读页章节标题为 header，错误状态有重试按钮。
- 触控目标 ≥48dp（按钮走主题 `minimumSize`）；摘要与正文使用 `bodyMedium` 行高 1.6；**字体 200%** 有 widget 测试断言不溢出（使用须知页、欢迎页、关于页）；深色/纯黑跟随应用主题（`AppGate` 复用同一 `MaterialApp`），有深色主题断言。
- 未新增动画，`MediaQuery.disableAnimations` 下无额外动效需求。

### 5. 验证（本机实测，2026-12-03）

| 命令 | 结果 |
|---|---|
| `cd flutter_app && flutter pub get` | Got dependencies! |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **309 通过**（基线 275 + 新增 34） |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（96 tasks） |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（14.3s）；APK 内已确认包含 `assets/flutter_assets/assets/legal/{disclaimer,privacy,licenses}.md` |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE 文件与原仓库一致；4 个仅 Intent/颜色差异） |
| `bash flutter_app/tool/check_core_vs_tag.sh` | **OK**（与 pre-flutter 的差异仅 3 个基线文件） |
| `git check-ignore -v secrets.properties` / `git log --all -- secrets.properties` | 有输出 / 为空 |

新增测试明细：

- `test/features/legal/consent_store_test.dart`（8 项）：无记录需同意、当前版本不需要、**版本落后需重新同意**、降级安装（记录版本更新）也需同意、缺时间不崩溃、空字符串视为无记录、撤回删除两个键、同意只写独立 `flutter.legal.*` 键。
- `test/features/legal/legal_texts_test.dart`（7 项）：三份文档存在且可解析（版本 + 日期 + 正文）、版本与 `kLegalVersion` 一致、pubspec 声明资源、禁止「完全免责/已获授权」等表述、免责声明包含法定责任保留与积分风险要点、隐私说明含已核实要点、文档中无疑似 token 长串或完整手机号。
- `test/features/legal/legal_gate_test.dart`（11 项，Fake repository + `NetworkSpy`）：**首次启动停在须知且未构建外壳、`calls` 为空**；可滚动到两个完整文本入口并打开隐私说明（标题带版本）；**同意后进入欢迎页且 `calls` 仍为空**、同意记录已写入；**跳过登录 → 未登录首页**（整页空态）、不再弹须知；已同意（版本一致）→ 直接进入应用；**版本升级后重新弹出**、`calls` 为空；**不同意 → 二次确认 → 请求退出、无同意记录**；取消确认不退出；**系统返回键视为不同意**；字体 200% 不溢出；深色主题可读。
- `test/features/me/about_legal_test.dart`（7 项）：关于页三个法律入口、隐私说明阅读页、开源许可占位页、显示已同意版本与时间、撤回同意（清记录 + 退出）、取消撤回、200% 字体不溢出。
- `test/widget_test.dart`：更新为「写入同意记录 → 进入外壳」与「无记录 → 停在同意页」。

### 6. 你需要手动验证的清单（真机，F2 新增）

58. **首次启动同意流程**（全新安装或系统「清除数据」后）：启动 → 系统启动页 → 出现「使用须知」全屏页；摘要可上下滚动到第 7 条；点「查看完整条款」「查看完整隐私说明」能打开带版本号（v2026-12-03-1）的阅读页并返回；**没有任何已勾选的复选框**；AppBar 返回箭头 = 不同意（弹确认框，「返回阅读」不退出）。点「同意并继续」→ 进入「欢迎使用」页（含手机号/图形码/短信表单）。
59. **不同意并退出**：使用须知页点「不同意并退出」→ 确认框 → 点「退出」→ 应用关闭；重新打开 → 仍显示使用须知；再点「不同意并退出」→ 「返回阅读」→ 留在本页。
60. **跳过登录**：同意 → 「暂不登录，先看看」→ 进入未登录首页（整页空态「尚未登录」+「去『我的』页」）；杀进程重开 → **不再出现使用须知或欢迎页**，直接进入首页；到「我的」页点「添加账号」可正常登录。
61. **已同意直接进入**：同意过一次后，杀进程重开 / 从近期任务切回 / 从通知、磁贴、小部件点击冷启动 → 都直接进入应用，不弹使用须知。
62. **版本升级后重新弹出**：把 `kLegalVersion` 与三份文档的「条款版本」改成一个新版本号重新构建安装（或覆盖安装下一版）→ 启动后**再次显示使用须知**，同意后才能进入；同意后关于页显示新版本号。
63. **同意前不联网（真机抓包/关网验证）**：在未同意状态下只停留在使用须知页/欢迎页，关掉网络 → 页面无任何网络错误提示、无加载失败气泡；用抓包工具（或路由器日志）确认这段时间**没有**发往服务方网关与 `api.github.com` 的请求；点「同意并继续」后进入外壳才出现额度/更新等请求。
64. **关于页法律信息**：我的 → 关于 → 法律信息分组：依次打开使用须知/隐私说明/开源许可（阅读页标题带 v2026-12-03-1）；显示「已同意条款版本 v2026-12-03-1」与同意时间（与手机当前时间一致）。
65. **撤回同意**：关于 →「撤回同意并退出」→ 确认 → 应用退出；再次打开 → 显示使用须知；撤回后账户与设备数据仍存在（重新同意并登录后「我的」页账号列表仍在）。
66. **无障碍与字体**：TalkBack 下使用须知按「标题 → 说明 → 摘要 7 条（每条合并朗读）→ 两个文本入口 → 同意并继续 → 不同意并退出」顺序朗读；字体调到 200% 三屏（须知/欢迎/关于）均不截断、按钮完整；深色与纯黑模式下三屏对比度正常。
67. **F2 已知边界（排查用，不是验收项）**：已同意并开启自动任务 → 系统设置里「清除数据」→ 次日自动任务会在未重新同意的情况下被闹钟触发（见 F2-1）。若观察到该行为，属于已知问题而非本次实现缺陷。

### 7. 下一会话需知（F3 起）

- 启动外壳入口已变成 `AppGate`：任何"启动时要做的事"（新的自动刷新、后台预取）都必须挂在 `AppShell`（或更内层），**不要在 `AppGate` 或 `main()` 里发起网络请求**，否则会破坏「同意前零请求」。
- 法律文本改动：先更新 `docs/privacy-facts.md`，再改 `assets/legal/*.md` 的「条款版本」与 `lib/features/legal/consent_store.dart` 的 `kLegalVersion`（测试会校验一致性），最后更新 `docs/privacy-facts.md` 与 PROGRESS。
- `aboutPage` 的法律信息分组是后续加「用户协议补充条款/联系邮箱」等入口的唯一落点；权利方联系邮箱在 AGENTS 参数表里仍为 `<待填>`，本会话未编造任何联系方式。
- F2-1（原生入口同意前可联网）需要在专门会话按 AGENTS 阶段二 B 的 allowlist 流程改 `TaskForegroundService.start` 与 `WaterService.start`，并同时更新 `docs/core-change-allowlist.md` 与 `check_core_unchanged.sh`。
- `licenses.md` 目前是占位，F8 需要补全依赖清单与许可证全文（含支付宝 SDK 条款）。



## 你需要手动验证的清单（真机，逐条步骤与预期）

> 前提：真机安装 **release APK**（`flutter build apk --release --target-platform android-arm64`，官方签名），登录真实账号。应用内已无任何调试入口/Playground。模拟器已验证项在条目中标注；未标注的必须真机复验。

0. **安装与启动（会话 9）**：用官方签名 release 覆盖安装旧版 → 预期安装成功、应用图标/启动页正常、首帧进入首页；`adb logcat` 无 `FATAL EXCEPTION`。**本变量：临时测试 keystore 安装启动通过，覆盖安装未验证。**
0b. **主题回归（会话 3/5/9）**：我的 → 外观 → 依次切浅色/深色/跟随系统/纯黑/种子色/动态取色（Android 12+）→ 预期全应用即时变化、纯黑为 `#000000`、动态取色跟随壁纸；杀进程重开 → 选择保留；旧 `appearance_settings` 键仍在（可用 `run-as` 检查，不要求展示）。
0c. **通知权限（会话 9）**：首次点设备「启动」或任务「运行今日任务」→ 预期弹出通知权限系统弹窗（Android 13+）；点「不允许」→ 预期 Toast「未开启通知权限，功能仍会运行，但通知栏不会显示进度」；到系统设置开启后，再触发一次接水/任务 → 通知栏出现对应通知。

1. **登录（必须真机真实账号；F1 起为单一登录）**：我的 →「添加账号」→ 输入手机号 → 刷新图形验证码（图片出现，焦点自动到图形码）→ 输入图形码 → 发送短信（60 秒倒计时）→ 输入短信码 →「登录」→ 预期回到「我的」，新账号成为当前账号，首页额度卡账号标签随之更新；页面上没有任何「用水登录/积分登录」切换。
2. **账号与脱敏（必须真机）**：账号列表只显示脱敏号（如 138****8000）与「N 台设备」摘要，**绝不出现完整手机号或 token**；切换账号 → 首页额度/统计/设备随之切换；杀进程重开 → 当前账号保持。
3. **设备管理（必须真机真实账号）**：首页下拉刷新 → 预期同步服务器收藏设备名称；「+」→ 手动输入设备号保存 → 返回首页出现新设备；溢出菜单「改别名/设为默认/删除」逐项验证；接水中删除 → 提示「请先停止接水，再移除设备」。
4. **启停设备（必须真机，需实体设备）**：点「启动」→ 按钮禁用并显示进度，随后变「停止」，设备出水、通知出现；点「停止」→ 按钮显示「停止中」再回「启动」，通知给出本次消费；退到后台任务应继续跑（前台服务 + 通知）。
5. **扫码（必须真机，需相机）**：添加设备 →「扫码添加」→ 首次申请相机权限 → 有效二维码自动填入归一化设备号；无效二维码提示「二维码中未找到有效设备编号」；拒绝权限 → 底部弹窗含「去系统设置 / 重新尝试扫码 / 改为手动输入」。
6. **钱包与充值（必须真机真实账号）**：首页额度卡 → 钱包段 → 余额/产品来自服务端；选择产品 → 确认框 →「确认并前往支付宝」→ 取消返回提示「已取消支付」；支付成功提示并刷新余额；待核对订单可「查询本次充值结果」。**真实扣款，仅在有需求时测试。**
7. **统计/账单（必须真机）**：首页三张统计卡显示今日/本月/本年金额+水量；点任一卡 → 消费记录 →「加载更多账单」追加、支付明细可展开、水量/金额与核心一致。
8. **任务（必须真机，需真实账号）**：首次进入任务页 → 风险提示（不可关闭）→ 确认 →「运行今日任务」→ 通知栏进度；运行中退后台再回来 → 进度与逐账号状态更新；结束后记录按账号分组显示时间/结果/已核验积分；点「仅看失败」→ 只保留失败记录，计数变「N 条失败记录」，无失败时显示「没有失败记录」。
9. **设置/更新（真机/模拟器）**：水量显示与兑换比例（开关/金额 0 被 Kotlin 拒绝/恢复默认 0.16 与 500）；应用更新（当前版本、双源、应用内下载与系统安装器、自动检查频率）；关于（版本、上游项目、许可证、免责声明）。
10. **自动任务（必须真机）**：我的 →「自动任务」→ 开启 → 预期申请通知权限；点「每日执行时间」→ 时间选择器为中文 24 小时制 → 保存后摘要变「每天 HH:mm」；未授权精确闹钟时显示「待授权」+「允许定时执行」→ 跳系统「闹钟与提醒」页，返回后状态刷新；「忽略电池优化」→ 跳系统页，返回后显示「已忽略电池优化」；关闭开关 → 摘要「已关闭」。
11. **二次确认（真机）**：删除账号/删除设备/复制敏感凭据/充值确认 → 均先弹出确认框；取消不执行。
12. **事件流表现（真机）**：启动/停止设备、运行任务、切换账号、检查更新时，页面状态无需手动刷新即可更新（首页设备按钮、任务进度、账号状态 Chip、更新提示）。
13. **覆盖安装兼容（真机，必须官方签名）**：从 v5.5.0 原包覆盖安装 release APK → 预期旧登录/设备/预算设置/任务风险确认/消费历史全部保留（applicationId/键名/签名一致）；桌面小部件与磁贴仍指向当前账号/设备。**本机无官方 keystore，未验证。**

14. **应用外壳与导航（会话 4，模拟器/真机）**：启动 → 首页顶栏只有「饮水控制中心」，无头像/账号入口；底部 NavigationBar 三个目的地，点「任务」「我的」进入真实页面；在「任务/我的」按系统返回 → 预期先回首页、再按才退出；横屏/平板宽度 ≥600dp → 预期左侧 NavigationRail、内容最大宽度 720 居中；从首页进入额度详情/消费记录/添加设备 → 真实二级页，返回键/预测性返回手势（Android 14+ 开发者选项「预测性返回动画」）可返回且手势有跟手预览。
15. **首页数据（会话 4，必须真机真实账号）**：额度卡大字显示额度，下一行是「钱包 ¥… + 积分 …（≈¥…）」，底部只读 chip 是脱敏手机号（138****8000），整卡可点进额度详情；三张统计卡显示今日/本月/本年的 ¥ 金额 + 水量，点任一张进消费记录；信息图标弹出「水量按统一比例估算，不区分设备」等说明；整页**没有**刷新按钮、没有头像、没有账号切换。
16. **设备启停（会话 4，必须真机真实账号 + 实体设备）**：点某设备「启动」→ 按钮立刻禁用并显示「启动中」+ 进度，随后变「停止」，设备出水、原生前台通知出现；启动失败（如未完成用水登录）→ 底部 Snackbar 显示原生失败文案；点「停止」→ 按钮显示「停止中」再回「启动」，原生通知给出本次消费结果，首页额度/统计自动刷新（无需手动刷新）。
17. **设备菜单（会话 4，必须真机真实账号）**：右上角「⋮」→「设为默认」（当前默认项禁用）→ 预期该卡变成选中底色 + 图钉图标；「改别名」→ 输入新名称保存 → 列表名称更新（留空保存 → 恢复默认名称）；「删除」→ 二次确认 → 设备消失 + Snackbar「设备已从本地移除」+「撤销」→ 点撤销后设备回来、别名与默认设备恢复；接水中点删除 → 预期提示「请先停止接水，再删除设备」且设备仍在。
18. **登录失效（会话 4，模拟器可造）**：服务端 token 失效后下拉刷新首页 → 预期整页显示「登录已失效」+「去『我的』页」按钮；点按钮切到「我的」页；重新登录后回首页下拉刷新恢复数据。
19. **外观与无障碍（会话 4）**：浅色/深色/纯黑/动态取色开（Android 12+）下首页均正常（纯黑为 `#000000`）；系统字体放大到 200% → 首页与外壳不截断、不溢出；系统「移除动画」开启 → 骨架屏静止、页面转场明显缩短；TalkBack 下额度卡/统计卡/设备卡有完整标签，启动/停止按钮状态可读。

20. **我的页账号卡与空态（会话 5，真机/模拟器；F1 更新）**：登录后进入「我的」→ 当前账号卡显示首字母头像、脱敏手机号、**一个**登录状态 Chip；未登录时显示「未登录」+ 说明 + 空态「添加账号」，设置分组仍可用。**首页不得出现账号切换**。
21. **添加账号（会话 5，必须真机 + 可收短信的手机号）**：我的 →「添加账号」→ 输入手机号 → 点刷新加载图形验证码（图片出现，焦点自动跳到「填写图形验证码」）→ 输入图形码 → 发送短信（按钮进入 60 秒倒计时，期间不可再次发送；手机收到短信）→ 输入短信码 → 完成用水登录 → 预期回到「我的」，新账号出现在列表并成为当前账号；首页额度卡账号标签变成新账号的脱敏手机号。
22. **重新登录（会话 5，必须真机；F1 更新为单一入口）**：对某账号点其「重新登录」→ 预期登录页标题「重新登录」、显示该账号脱敏手机号、没有通道切换；完成验证码流程后该账号状态回到「有效」，其他账号凭据不被覆盖。见 F1 清单 55。
23. **切换账号一致性（会话 5，必须真机）**：在账号列表点另一个账号 → 该卡出现选中标记 + Snackbar「已切换当前账号」；切到首页 → 额度卡、统计与设备均来自新账号；切到任务页（会话 6 上线后）与桌面小部件/快捷磁贴 → 目标账号/设备与新账号一致（原生共享 `AccountStore`）。
24. **删除账号二次确认（会话 5）**：账号「⋮」→「删除账号」→ 弹出「删除账号？」并显示脱敏手机号；点「取消」→ 账号保留；再删并确认 → 账号移除、出现 Snackbar「账号已删除」；若删除的是当前账号 → 自动回退到剩余第一个账号（或空态）。
25. **外观（会话 5）**：我的 →「外观」→ 种子色：打开色板选「靛蓝」→ 全应用主色立即变化；动态取色：Android 12+ 可开/关（开启后提示主题色由系统壁纸决定；Android 12 以下应显示「当前系统不支持…」且开关禁用）；深色模式三档「跟随系统/浅色/深色」逐档切换；纯黑开关打开 → 背景为 `#000000`。杀掉进程重开 → 以上选择保留。
26. **水量显示与兑换比例（会话 5，真机/模拟器）**：我的 →「水量显示与兑换比例」→ 关闭「显示预估水量」→ 保存 → 首页统计与完成通知不再显示水量，设置分组摘要变「已隐藏预估水量」；金额输入 `0` → 保存 → 预期显示来自 Kotlin 的错误「请输入大于 0 的有效金额」且不退出页面；改 `0.2` / `500` → 保存成功 → 分组摘要变「¥0.2 对应 500 ml · 统一比例」；「恢复默认比例」→ 0.16 / 500。
27. **应用更新（会话 5，真机/模拟器；F9 更新）**：我的 →「应用更新」→ 确认版本；选择更新源「自动 / GitHub / Gitee」；点「检查更新」→ 有新版弹「发现新版本 vX」+「下载并安装」/「稍后」；下载中显示波浪进度与「取消下载」；完成后显示「安装更新」→ 系统安装器确认（首次需允许安装未知应用）；校验失败会删除文件并提示；无新版提示「当前已是最新正式版」；断网检查显示失败且可重试；自动检查最多每 24 小时一次。
28. **登录表单（会话 5，模拟器可验证）**：登录页手机号键盘为电话键盘、验证码为数字键盘；粘贴 `138 0013 8000` 之类的文本 → 只保留数字；输错首位（如 2 开头）或不足 11 位 → 发送/登录按钮禁用并显示具体错误；空手机号点刷新 → 提示「请输入正确的手机号」；刷新图形码后焦点回到图形码输入框；发送短信后 60 秒内按钮显示倒计时且不可点；用 `adb logcat` 检索手机号/验证码 → 预期无日志输出。
29. **复制登录信息（会话 5，真机；F1 更新为单一入口）**：账号「⋮」→「复制登录信息」→ 先弹出「复制敏感登录信息？」确认 → 确认后 Snackbar「已复制敏感凭据」；粘贴到别处应得到 token（本清单不要求查看/记录 token），未登录账号的菜单项为禁用。历史 1,5 凭据不再有独立复制入口。
30. **我的页无障碍与宽屏（会话 5）**：系统字体 200% → 当前账号卡、账号卡（状态 Chip/重新登录按钮/菜单）、设置分组不截断不溢出；横屏/平板 ≥600dp → 内容最大宽度 720 居中；TalkBack 下当前账号卡、账号单选（selected）、状态 Chip、重新登录按钮、删除确认均有完整语义；触控目标 ≥48dp。

31. **任务页风险提示（会话 6，真机/模拟器）**：清空应用数据后进入「任务」→ 预期立即弹出「积分任务风险提示」，含三条风险与免责声明（逐字）；按返回键/点对话框外部 → 预期不关闭；点「我已阅读并确认」→ 弹窗关闭；杀进程重开再进任务页 → 预期不再弹出。
32. **任务页运行与通知栏一致（会话 6，必须真机 + 真实账号）**：至少 1 个已完成登录的账号 → 任务页显示「可运行账号 N 个」；点「运行今日任务」→ 按钮变「任务执行中」并禁用、显示进度条与逐账号当前任务，通知栏出现「积分任务进度」；运行中退到后台 1–2 分钟再回来 → 预期进度与逐账号状态继续/已更新（不是空白或从零开始）；结束后记录区按账号出现「时间 + 结果 + 已核验 +N 分」，与通知栏结果一致；「请求成功」与「已确认增加」分开显示，不出现「一定到账」措辞。
33. **任务页频控与失败（会话 6，必须真机 + 真实账号）**：连续运行至出现频率限制 → 预期运行记录显示核心原文（如「请求过于频繁，60秒后重试一次」「再次尝试仍被拒绝，跳过…」），状态卡显示「任务间隔 30 秒；受限后等 60 秒重试一次，仍受限则跳过。」；出现失败时状态卡显示「部分任务未完成或到账未确认」且不显示虚假成功；若通道返回 RATE_LIMITED（预留）→ Snackbar 显示原文 +「这是官方接口的频率限制…不会提高请求频率」。
34. **任务页后台恢复与账号切换（会话 6，真机）**：任务运行中切到「我的」再切回任务页 → 进度仍在；运行/结束后切换账号 → 任务页可运行账号数按新账号刷新（运行中的批次仍由原生继续）。
35. **任务页外观与无障碍（会话 6，模拟器/真机）**：浅色/深色/纯黑/动态取色下任务页对比度足够、状态卡与记录卡不破版；系统字体 200% → 状态卡/记录行/按钮不截断；横屏/平板 ≥600dp → NavigationRail + 内容限宽 720 居中；TalkBack 下运行按钮、进度、状态 Chip（已核验 +N 分）、失败图标均有可读语义。

36. **添加设备（会话 7，必须真机 + 相机/真实账号）**：首页「设备」右侧加号 → 添加设备页。点「扫码添加」首次应申请相机权限并拉起 Quickie 扫码；扫有效二维码 → 输入框自动填入原生归一化设备号，底部提示「已识别设备编号：…」；扫无效二维码 → 提示「二维码中未找到有效设备编号」。拒绝相机权限 → 底部弹窗含「去系统设置 / 重新尝试扫码 / 改为手动输入」；选「去系统设置」应打开本应用设置页。手动输入已存在设备号 → 保存后提示「该设备已在设备列表中，已设为控制中心默认设备」并返回首页；输入新设备号 → 提示「设备已保存」、返回首页且设备列表刷新并出现新设备；断网时设备列表读取失败显示原生错误 + 重试，仍可手动保存（保存失败给出明确文案）。
37. **钱包与充值（会话 7，必须真机 + 真实账号；真实支付由你决定）**：首页额度卡 → 额度详情 → 钱包段：wallet 余额与产品来自服务端；选择最小金额产品 →「充值 ¥…」→ 确认框显示钱包/金额 →「确认并前往支付宝」应拉起支付宝；取消支付 → 页面提示「已取消支付」且不出现「查询本次充值结果」；支付成功 → 提示「充值订单已付款」并刷新余额；若返回「充值订单尚未确认付款…」或核对失败 → 保留「查询本次充值结果」按钮，点击后按服务端状态显示已付款/失败/取消/待确认，不自动重复扣款。未完成用水登录时显示「需要用水登录」说明 +「前往账户管理」按钮，点击回到「我的」页签；不请求钱包。**不要由代理自动发起真实支付。**
38. **积分段与兑换（会话 7，必须真机 + 真实账号）**：额度详情 → 积分段：显示已获取可用积分合计与「N/M 个账号已获取」、每个账号可用/累计积分与最近记录；记录超过 8 条可「查看更多记录」，超过 20 条以服务端返回为准。选择兑换档位（100/1000 积分）→ 对话框输入份数：超过可用份数/非数字时确认按钮禁用并显示「请输入 1～N 之间的整数份数」；合法份数显示合计消耗积分与金额；确认后按原生结果提示兑换完成/待确认，并刷新钱包与积分。
39. **消费记录翻页（会话 7，必须真机 + 真实账号）**：首页任一统计卡 → 消费记录。顶部账号卡可切换（只列出完成用水登录的账号）；列表仅显示接水消费，金额与估算水量由核心结果展示；滚动到底点「加载更多账单」→ 追加下一页，页码/「已加载 N 页」/「已加载全部」状态正确；无记录 → 空态与原生说明；断网 → 第一页错误可重试，加载更多失败保留已有记录并可重试；展开「查看支付明细」→ 显示本次总花费与各支付渠道/积分抵扣拆分，失败可重试。
40. **三页外观与无障碍（会话 7，模拟器/真机）**：浅色/深色/纯黑/动态取色下三页均可读；系统字体 200% → 额度卡、钱包/产品卡、积分记录、消费记录、添加设备表单与对话框不截断不溢出；横屏/平板 ≥600dp → 内容限宽 720 居中；TalkBack 下钱包/产品选择（selected）、充值/查询按钮、积分记录、账单展开与账号切换均有可读语义；触控目标 ≥48dp。

41. **桌面小部件外观（会话 8，模拟器/真机）**：长按桌面 →「小部件」→「出水小部件」→ 拖到桌面。预期：卡片圆角 24dp、无描边；标题「出水控制」+ 水滴图标；主按钮为胶囊、填充主题色、白字「点击设置」；下方状态「未配置 · 点击设置」；内容垂直居中，不同尺寸（4×2 拉高/拉宽）不截断。**文案与旧版一致，数据仍来自当前账号/设备**。
42. **小部件深浅色与动态取色（会话 8，Android 12+）**：切系统深色 → 小部件卡片变深色、文字/按钮对比度足够；换系统壁纸色或「壁纸与样式」主题色 → 小部件按钮/通知强调色跟随系统色调（Android 11 及以下用应用种子色青蓝，仅预览/兜底）。
43. **小部件点击（会话 8，真机 + 真实账号）**：未配置时点整卡/按钮 → 打开 App 首页（无崩溃、无「Activity 不存在」）；已配置时点「启动设备」→ 按钮下方出现「设备启动中…」/「已有接水会话正在监测」/「启动失败，请稍后重试」，与旧版一致；App 已在后台时点小部件 → 直接回到 App 首页层级（不会停在额度详情等二级页）。
44. **快捷设置磁贴（会话 8，真机）**：下拉控制中心 → 编辑 → 添加「启动设备」磁贴；未配置时点击 → Toast「请先在 App 中登录并选择设备」并打开 App 首页；已配置时点击 → 设备启动、磁贴短暂显示「启动中…」约 1.2 秒后回到「启动设备」。磁贴图标随系统主题着色，浅/深色下均可见。
45. **通知点击（会话 8，真机 + 真实账号，冷/热各一次）**：触发起水/接水完成通知或任务进度通知 → 杀掉进程后点通知（冷启动）→ App 打开并落在首页（任务进度通知同样落首页，与原 ConfigActivity 行为一致）；App 停留在二级页时点通知（热启动）→ 回到首页层级；接水失败通知（recovery）→ 首页底部出现「控制中心出水失败，请检查用水登录信息、设备与签约状态」。通知小图标为水滴剪影，强调色为主题色。
46. **图标与启动页（会话 8，Android 12+ 真机）**：桌面/应用抽屉图标为圆形自适应图标（青蓝底白水滴），开启系统「主题图标」后变为单色 themed 图标；冷启动 App → 先显示主题色底 + 应用图标的系统启动页（深色模式为深色底），随后直接进入 Flutter 首页，无白屏闪烁。

47. **自动任务页（会话 9，真机）**：我的 →「自动任务」→ 预期打开二级页（不是弹窗）：说明卡 +「自动积分任务」开关 +「每日执行时间」+「忽略电池优化」；开关打开时摘要从「已关闭」变「每天 HH:mm」，并申请通知权限；改时间 → 中文 24 小时时间选择器 → 保存后立即生效；撤掉精确闹钟授权 → 摘要变「待授权」并出现「允许定时执行」，点击跳到系统「闹钟与提醒」页，返回后状态刷新；点「忽略电池优化」→ 系统页，授权返回后显示「已忽略电池优化」；字体内 200% 不截断。
48. **失败筛选（会话 9，真机 + 真实账号）**：任务页出现失败记录后，「运行记录」右侧出现「仅看失败」Chip；点选 → 只保留失败记录、计数「N 条失败记录」；再点 → 恢复「最近 N 条 · 按账号分组」；无失败记录时不显示 Chip。
49. **通知权限与反馈（会话 9，Android 13+ 真机）**：见 0c；另外在系统设置里关闭本应用通知后再启动设备/运行任务 → 预期不再弹权限框、功能仍运行，但通知栏无进度（与原逻辑一致）。
50. **刷新时机（会话 9，真机 + 真实账号）**：在别的设备/网页端改变额度或消费后，把 App 切到后台再回前台（停留在首页）→ 预期额度/统计/设备自动刷新，无需下拉；运行一次任务结束 → 回到首页预期额度/积分已刷新（任务页记录与通知栏一致）。
51. **Release 包（会话 9）**：`aapt2 dump badging build/app/outputs/flutter-apk/app-release.apk` → `package=com.water.widget`、`versionCode=23`、`versionName=5.5.0`、`minSdk=33`、`targetSdk=35`；`unzip -l` 只有 `lib/arm64-v8a/`（约 27.8 MB）；应用内无任何「调试入口/组件画廊/Bridge Playground」；`apksigner verify --print-certs` 的 SHA-256 与官方旧版一致（CI 常量 `9bd997…fc92`）。
52. **真机无障碍与性能（会话 9）**：TalkBack 下首页/任务/我的按「标题 → 主要内容 → 操作 → 页签」顺序朗读，风险对话框外不可聚焦；字体 200% 三页不截断；冷启动首帧无明显卡顿（本机模拟器 release 1760 ms，真机应更低）；首页/任务/消费记录连续快速滚动 10 次无掉帧/白块；预测性返回手势（Android 14+）有跟手动画。

## F0（阶段二）：CORE/UI 划分文档与功能对等审计

> 会话性质：**审计会话，不修改任何源码/脚本**，只新增/重建 `docs/` 文件。分支 `feature/v2-polish`（自 `feature/flutter-hybrid` 切出），tag `f0-done`。
> 背景更正：任务提示里说「会话 0 产物 `core-vs-ui.md` 与 `bridge-inventory.md` 缺失」——实际两个文件**存在**，但用的是会话 0 的「代码纯度」四分类（CORE/UI/ANDROID-COMPONENT/BOUNDARY）且无字节级证据，也回答不了「迁移是否对等」。F0 按新口径**重建**了两份文档（旧版被替换，不是补空文件）。

### 做了什么

1. 重建 `docs/core-vs-ui.md`：对 `legacy/src/main` 的 **59** 个 java/kotlin 文件逐行分类（CORE / ANDROID-COMPONENT / MOVED / UI-REPLACED / UNACCOUNTED），每行带 `sha256` 与 bridge 行号/Dart 页面证据，末尾附可复现命令与结果摘要。
2. 重建 `docs/bridge-inventory.md`：以 `pigeons/bridge_api.dart` + `com.dayu.zhishui.bridge` + `lib/data` 为准，反推 **57** 条通道（B-001~B-057），逐条写「Dart 调用方 → 通道方法 → Kotlin 适配类.方法(文件:行) → 核心类.方法 / 线程模型 / 错误码」，并附旧编号对照与存疑清单。
3. 新增 `docs/parity-report.md`：README 11 条功能 + 6 个 Activity + 9 个 Composable 的逐条对等审计（172 条），把缺口按 P0/P1/P2 定级，只给建议不修复。
4. 新增 `docs/core-change-allowlist.md`（**只有表头**，当前空表）。
5. 本会话未运行任何会修改产物的迁移动作；验证命令结果见下。

### 事实来源与基线选择（D65）

- `pre-flutter` tag **存在**（`86566185aac1138e80c49ff0267d42a18f3452ec`，2026-10-22），因此不需要 `git merge-base` 找分叉点。
- 但字节比对基线用 `legacy/src/main`（原工作树内容，= 迁移时实际复制的代码）：tag 只有 **58** 个源文件（缺 `ui/WaterAdaptive.kt`），且与工作树有 **17** 个文件不同——其中只有 3 个落在 34 个 CORE 文件内（`Account.java`、`ThemeSettings.kt`、`ui/DashboardUiState.kt`，即 `check_core_vs_tag.sh` 的 `BASELINE`），其余 14 个是 UI/BOUNDARY 文件。若直接用 tag，会把「会话 0 前既有未提交改动」误记为迁移引入。完整清单见 `core-vs-ui.md` 附录 A。

### 三份文档的结论摘要

| 文档 | 结论 |
|---|---|
| `core-vs-ui.md` | 59 文件 = **CORE 28 + ANDROID-COMPONENT 6 + MOVED 14 + UI-REPLACED 11**，**UNACCOUNTED = 0**。现工程共 34 个原工程文件：30 个字节相同、4 个仅会话 8 允许的 Intent/颜色差异（归一化后一致）。28+6=34，与 `check_core_unchanged.sh` 清单完全对应。 |
| `bridge-inventory.md` | 57 条通道 = 53 个 `@HostApi` 方法（10 个 API 类）+ 4 个事件流，编号连续；4 个错误码实际会抛（`NETWORK`/`AUTH_EXPIRED`/`INVALID_INPUT`/`UNKNOWN`），`RISK_CONSENT_REQUIRED`/`RATE_LIMITED` 为预留（全仓无调用点）。Pigeon 生成端统一 `Dispatchers.Main` 启动，未写 `withContext` 的方法确实跑在主线程（`startDevice` 前置校验、`startRecharge` 建单/预支付）。 |
| `parity-report.md` | 172 条用户可见能力 = **完整 135 / 缺失 1 / 行为不同 36**；定级 **P0 = 0 / P1 = 2 / P2 = 28**（36 条行为不同中 6 条是已记录的刻意差异 D28/D39/D61/未登录整页空态/无应用内 APK）。 |
| `core-change-allowlist.md` | 空表（表头 + 5 列）。 |

### 缺口清单（按严重程度排序；F0 只记录，不修复）

**P0（0 条）**：未发现核心功能不可用、数据错误或隐私/合规级问题。

**P1（2 条）**

| 编号 | 缺口 | 证据 | 影响 |
|---|---|---|---|
| P1-1 | 首页「近期账单回填」未接线 | 原工程 `ConfigActivity.kt:145`（onResume）/`:231`（切账号）/`:244`（刷新）都调 `refreshRecentWaterBills()`（实现 `:319-375`）；新工程该通道有 Kotlin 实现（`bridge/StatsApiImpl.kt:19-43`）和 repository（`lib/data/repositories/stats_repository.dart:22`），但 `lib/features/**` **无任何调用**，只有契约测试。首页统计改由 `dashboardSummary` 内 `UsageHistoryStore.mergeAndRead(..., scoreLst)` 计算。 | 统计仍能工作，但少了「逐笔账单明细」这一路数据源：服务端积分流水窗口之外的消费可能不再进入本地账本，历史统计可能偏少；「同步状态」恒为默认文案「仅统计已获取的记录」。影响幅度**待真机真实账号复核**（无凭据，本次不判定为 P0）。 |
| P1-2 | 桌面小部件刷新时机缺失 | 原工程 `ConfigActivity.kt` 的 `updateWidgets()` 调用点 6 处：`:66`（init）、`:147`（onResume）、`:233`（切账号）、`:401`/`:421`（改别名/删设备）、`:507`（设备同步后）；新工程 `WidgetRefresh.request` 只有 3 处：`DeviceApiImpl.kt:87`（加设备）、`:107`（删设备）、`:120`（设默认）。`widget_info.xml` 两侧都是 `updatePeriodMillis="0"`（无周期刷新）。 | 回前台、切换账号、改别名、设备同步后小部件可能仍显示旧账号/旧名称，直到下次增删设备/设默认或在小部件内操作。显示层问题，不影响数据一致性。 |

**P2（28 条，详见 `parity-report.md` C 部分）**：按类别排序——

1. 入口/可发现性（6）：首页刷新按钮消失（仅下拉）；「同步设备」按钮与 4 类同步反馈消失；设备台数与「点击卡片选择默认」提示消失；默认设备文字徽标改图钉；设备管理对话框拆分且不再显示设备号；切换账号入口从 3 处收敛为 1 处。
2. 文案/信息（9）：未登录/未完成用水登录/无设备三类提示重写；统计说明移入弹窗；「外观」副标题不再显示当前模式；任务空态与条数文案重写；额度详情标题与账号名变化；风险提示弹出时机改为数据加载后；任务记录图标 5 档简化为 3 档；登录返回提示与回前台全量状态检测消失；账号空态不再提「手动填写登录信息」（该入口在原工程也未接线）。
3. 交互/校验（5）：登录失败由 Toast 改内联错误；新增 60 秒重发倒计时；水量设置由即时校验改保存后报错；相机权限引导改底部弹窗；复制登录信息不再展示明文（隐私改进）。
4. 已决定的刻意差异（5）：D28 重新登录不预填手机号；D39 积分/消费拆页；D61 支持开发者入口（P1 已移除）；未登录首页整页空态；无应用内 APK 下载/安装。（D22「无冷热图标」在报告中判为**完整**，不计入 P2。）
5. 新增能力（2）：新增重复设备预览与保存提示；消费记录账号筛选。
6. 需人工复核（1）：运行记录 80 条上限失效（`ui/TaskScreen.kt:46,61,229` 有 `MAX_VISIBLE_TASK_LOGS=80`，新工程直接渲染全部记录）。

### 与既有记录的更正（重要）

1. **@HostApi 数量**：会话 2 交接写「9 个 `@HostApi`」，实际是 **10 个**（会话 7 新增 `ScoreApi`），共 53 个方法 + 4 个事件流 = 57 条通道。
2. **「原功能均在新应用有且只有一个用户入口」**（会话 9 结论）：不准确。F0 新发现 1 条缺失（近期账单回填）与 2 条 P1，均是会话 9 核对表未覆盖的接线问题。
3. **`docs/core-change-allowlist.md` 与 `check_core_unchanged.sh` 的关系**：脚本**不支持**读取该清单放宽——`FILES` 与 `ALLOWED` 都是硬编码（`ALLOWED` 只做「Intent 目标/通知颜色」归一化）。AGENTS 阶段二 B.3「check 脚本只对清单内文件放宽」**尚未落地**。按任务要求**未修改脚本**，只在此记录；落地需要单独的会话（会改脚本，不在 F0 范围）。
4. **旧 B 编号**：`bridge-coverage.md` 的 B-001~B-049 是「按 UI 动作聚合」编号，一个动作可能对应 5 个方法；F0 新编号「一个通道方法一个编号」，旧 B-033~B-049 的映射见新文档附录（旧 B-001~B-032 整体被取代）。

### F0 验证（本机实测，2026-12-03）

| 命令 | 结果 |
|---|---|
| `cd flutter_app && flutter pub get` | Got dependencies! |
| `flutter analyze` | **No issues found!**（2.2s） |
| `flutter test` | **274 通过**（All tests passed!） |
| `cd flutter_app/android && ./gradlew testDebugUnitTest` | **BUILD SUCCESSFUL**（96 tasks，SharedPreferencesTest 等） |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（`build\app\outputs\flutter-apk\app-debug.apk`，19.7s） |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE 文件与原仓库一致；4 个仅允许 Intent/颜色差异） |
| `git check-ignore -v secrets.properties` | 有输出：`.gitignore:37:secrets.properties` |
| `git log --all -- secrets.properties` | 空 |

工作区核对：

- `git diff --stat -- docs/`：`core-vs-ui.md`、`bridge-inventory.md` 被重建；`PROGRESS.md` 更新；新增 `parity-report.md`、`core-change-allowlist.md`。
- `git diff --stat` 里还会出现 `AGENTS.md`（+48/-1）：这是**本会话开始前**你加入的「阶段二规则」，mtime = `2026-12-03 15:34:08`，早于会话开始（15:35:28）；本会话未编辑该文件，也未把它纳入 F0 提交。
- 未改动任何 `lib/**`、`android/**`、`legacy/**`、`flutter_app/tool/**` 与 Gradle/CI 配置。

### 下一会话建议（不在 F0 执行）

1. P1-1：在 `HomeController` 的首载/刷新/回前台/切账号路径调用 `StatsApi.refreshRecentWaterBills`，把返回的同步说明透出到统计卡；需真机真实账号验证统计是否会变（判断它到底是「补历史」还是「重复数据」）。
2. P1-2：`WidgetRefresh.request` 补到 `setCurrentAccount`、`syncFavoriteDevices`、`editDeviceAlias` 成功之后，并在 Flutter 回前台时补一次广播。
3. 让 `check_core_unchanged.sh` 读取 `docs/core-change-allowlist.md`（并按「文件+行范围」放宽），否则阶段二 B.3 永远无法生效。
4. P2-20（80 条记录上限）与 P2-19（记录图标 5 档→3 档）需先确认产品预期，再决定是否补。



## F3（阶段二）：悬浮底栏 + 页面切换动画

> 会话性质：只改 Dart UI / token / 测试 / 文档与 `pubspec`（新增 1 个 pub 依赖）。
> **未修改任何 CORE 文件**（`check_core_unchanged.sh` 与 `check_core_vs_tag.sh` 均 OK），
> 未改 Pigeon 契约，未新增权限/导出组件。分支 `feature/v2-polish`，tag `f3-done`。

### 1. 许可证先行（PiliPlus）

| 项目 | 结论 |
|---|---|
| 获取方式 | `git clone --depth 1` 到本机临时目录（`%TEMP%\pp-524976`），**未进入本仓库** |
| commit | `217fb54f51f6764176319bbdedab2a7522d75401`（Release 2.2.1，2026-11-14） |
| LICENSE 原文 | GNU GPL **Version 3, 29 June 2007**（674 行全文，无附加条款） |
| 本项目许可 | GPL-3.0（D13，用户选择选项 A） |
| 兼容性结论 | 兼容，但**仍不复制代码**：其 `lib/common/widgets/floating_navigation_bar.dart` 首行是 Flutter 官方 BSD 版权声明，属 `NavigationBar` 派生文件；尺寸/指示器/默认色为其自有取舍 |
| 登记 | `docs/THIRD_PARTY_REUSE.md`（新增文件，含 FlClash / PiliPlus / InstallerX-Revived / pub 包四类） |

只读了 4 个文件（未通读仓库）：`lib/common/widgets/floating_navigation_bar.dart`、
`lib/pages/main/view.dart`、`lib/common/widgets/main_layout.dart`、
`lib/pages/common/common_page.dart`。

### 2. PiliPlus 底栏实现要点（读源码后记录）

1. **形状**：整条栏是胶囊（圆角 = 栏高一半 32dp），用 `RoundedSuperellipseBorder`（连续圆角），不是标准 `NavigationBar` 的平底。
2. **尺寸**：栏高 64dp；指示器 86×56（栏高 − 2×4 内边距），指示器圆角同超椭圆。
3. **边距**：左右 0（贴 `MediaQuery.viewPadding` 的安全区），底部 8dp + 系统手势区；栏体不额外加左右外边距 —— 这是它「整条悬浮」而非「卡片悬浮」的关键。
4. **描边/阴影**：无阴影（`shadowColor: transparent`、`surfaceTintColor: transparent`），仅 1dp、透明度 3% 的极淡描边；底色 `surfaceContainer`。
5. **选中指示**：指示器用半透明黑白（`0x15FFFFFF` / `0x10000000`）而非主题色；图标 `onSecondaryContainer` / `onSurfaceVariant` 切换，标签选中 `onSurface`。
6. **动画**：指示器横向 `scaleX 0.5→1.0`（`easeInOutCubicEmphasized`）+ 淡入，选中动画 500ms；图标在 `isForwardOrCompleted` 时才切换。
7. **隐藏/显示逻辑**：`hideTabBar` 可选，两档实现 —— 跟手 `FractionalTranslation(barOffset)`（逐像素随滚动偏移）或 `AnimatedSlide` 500ms 整体滑出；触发源是 `UserScrollNotification.direction`（forward 显示 / reverse 隐藏）。
8. **与内容的关系**：自写 `MainLayout`（`SlottedMultiChildRenderObjectWidget`）把 bottomNav 叠在 body 之上、body 仍占满全高，页面各自处理底部留白。
9. **标签**：`alwaysShow`，并用 `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3)` 限制放大，防止大字体撑破栏高。
10. **宽屏**：`NavigationRail`（可配 `NavigationDrawer`），与底栏互斥。

### 3. 本项目实现（与 PiliPlus 的差异均为刻意）

| 需求 | 实现 | 落点 |
|---|---|---|
| 悬浮、左右与底部留白 | `SafeArea(top:false)` + `Padding(16dp)`；栏高 64dp | `lib/widgets/floating_nav_bar.dart` |
| 大圆角 28–32dp | **28dp**（`AppCorner.floatingNav`），`ClipPath(ShapeBorderClipper(AppShape.floatingNav))` | 同上 + `lib/theme/app_tokens.dart` |
| surfaceContainer 系、禁模糊、极轻阴影 | 主题 `navigationBarTheme`：`surfaceContainer`、`elevation: 0`、`shadowColor: transparent`；全应用 0 个 `BackdropFilter`（有测试断言） | `lib/theme/app_theme.dart` |
| 三个目的地 | 首页/任务/我的（图标 outlined↔filled，标签常显） | `lib/app/app_shell.dart` `_navItems` |
| secondaryContainer 胶囊指示 | `indicatorColor: secondaryContainer` + `StadiumBorder` | `lib/theme/app_theme.dart` |
| 内容不被遮挡 | `extendBody` + 页面底部内边距 = 64+16+安全区+8dp（三个页签与其骨架屏统一） | `lib/app/nav_bar_scope.dart` + 各页面 |
| 无障碍 | ≥48dp、`role: tab`、选中状态、`MaterialLocalizations.tabLabel`（中文「第 x 个标签，共 N 个」）、固定点击目标 | `floating_nav_bar.dart`，测试覆盖 |
| 宽屏 | `NavigationRail`（≥600dp），悬浮底栏不出现、页面不留底栏间距 | `_buildWide` |
| 滚动收起/出现 | **未实现**（可选特性默认关闭）；避免点击目标移位误触 | — |
| 触觉 | 切换时 `HapticFeedback.selectionClick`，点当前页不重复 | `AppShell._select` |
| 切换动画 | `TabFadeThrough`（FadeThrough 300ms；减少动画→0ms） | `lib/app/tab_fade_through.dart` |
| 保持状态 | 三个页面常驻 `IndexedStack`，隐藏页 `TickerMode(false)` | `AppShell._pages` |
| 预测性返回 | 不变：`PopScope`（任务/我的→首页）+ `PredictiveBackPageTransitionsBuilder` | `app_shell.dart` / `app_theme.dart` |
| 省电 | 无常驻动画；转场结束无 Ticker（测试断言 `hasScheduledFrame == false`）；内容区 `RepaintBoundary` | 同上 |

### 4. 新增依赖（1 个，已登记理由）

| 依赖 | 版本 | 许可证 | 理由 |
|---|---|---|---|
| `animations` | 3.0.0 | BSD-3-Clause（flutter/packages 官方） | 任务要求使用官方 `FadeThroughTransition`（M3 同级目的地推荐）；只用其转场实现，不用会重建子树的 `PageTransitionSwitcher`。查询来源：pub 镜像 API `https://pub.flutter-io.cn/api/packages/animations`（`latest.version` 3.0.0，`environment.flutter >=3.44.0`，本项目 3.50.1 满足；依赖 `material_ui ^1.0.0`，本项目 1.12.0 满足）。 |

`pubspec.lock` 只多出 `animations: 3.0.0` 一条（其余 73 行为镜像 URL 归一化，已还原为 `pub.dev`）。

### 5. 验证（本机实测，2026-12-03）

| 命令 | 结果 |
|---|---|
| `cd flutter_app && flutter pub get` | OK（`animations 3.0.0`） |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **325 通过**（基线 309 + 新增 16） |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（96 tasks） |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（32.9s） |
| `flutter build apk --profile --target-platform android-arm64` | **成功**（55.5MB，用于人工观察转场） |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE 文件一致；4 个仅 Intent/颜色差异） |
| `bash flutter_app/tool/check_core_vs_tag.sh` | **OK**（与 pre-flutter 的差异仅 3 个基线文件） |
| `git check-ignore -v secrets.properties` / `git log --all -- secrets.properties` | 有输出 / 为空 |

新增测试明细（`test/app/floating_nav_bar_test.dart`，16 项）：

选中态与常量（3）：三个目的地 + `alwaysShow` + 栏高 64；指示器 `secondaryContainer` + `StadiumBorder` + 零阴影；栏体 28dp 连续圆角且**无 `BackdropFilter`**。
悬浮与安全区（2）：左右外边距 16dp、栏底距屏幕 16dp；手势区 34dp 时栏底距屏幕 50dp。
交互（3）：点击切换（选中态/图标/页面内容同步）；**页签 State 不重建**；点击当前页不重复触觉、切换发 `selectionClick`。
不遮挡（1）：`extendBody` + `NavBarScope` 与列表内边距均为 64+16+8，滚到底列表下沿在栏上沿之上。
宽屏（1）：`NavigationRail`、无 `NavigationBar`、无 `NavBarScope`。
无障碍（2）：`role: tab` + `isSelected` + 中文「第 x 个标签，共 N 个」且位置在标签之后；语义 tap 动作存在、点击目标即目的地。
动画（3）：减少动画时一帧完成；`TabFadeThrough` 300ms + 无 `PageView`/`TabBarView` + `PopScope` 仍在；转场结束后无待调度帧。
触控目标（1）：三项均 ≥48×48dp，字体 200% 不溢出。

### 6. 性能与省电

- **未按 F 节要求完成 profile + DevTools 帧耗时取证**：你在本会话明确要求「跳过性能测试」。
- 已做到的静态与自动化保障：无 `BackdropFilter`/模糊；无 `saveLayer`；转场结束无 Ticker 与待调度帧（widget 测试断言）；隐藏页 `TickerMode` 关闭；内容区 `RepaintBoundary`；转场 300ms（≤ 预算）；`MediaQuery.disableAnimations` 退化为 0ms。
- 需要补做的取证（下一会话或你本机）：`flutter run --profile` → DevTools Performance 录制 10 次页签切换，记录 UI/Raster 帧耗时与 90 分位、以及 `Widget rebuild` 次数；预期「首页/我的不发生重建」。
- 已知工具限制：Flutter 走 Vulkan/Impeller，`adb shell dumpsys gfxinfo com.water.widget` 统计为 `Total frames rendered: 0`，**不能**用于 Flutter 帧统计（本会话实测）。

### 7. 风险与已知问题

1. **大字体**：标签用 `labelMedium` 且 `maxLines: 1` + ellipsis；48dp 高度与 64dp 栏高在 200% 字体下测试通过，但 300%（无障碍超大字体）未验证，可能挤压图标。PiliPlus 用 `withClampedTextScaling(1.3)` 限制，本项目**没有**限制（避免与 AGENTS「字体放大不截断」冲突），需要真机确认。
2. **`ClipPath` 裁剪成本**：每帧对栏体裁剪一次（静态，仅在重建时重算），比 `ClipRRect` 略贵但只在底栏重绘时发生；已用 `RepaintBoundary` 隔离内容区。若真机 profile 发现 Raster 偏高，可换成 `ShapeDecoration` + `Material(shape:)` 的 `Ink` 方案。
3. **底部内边距与 `MediaQuery` 改写**：外壳把页面的 `padding.bottom` 改成底栏占位高度，二级页（推入的路由）不受影响（它们不在 `NavBarScope` 内）；但**任何新增的页签内页面**都必须用 `NavBarScope.scrollBottomOf(context)` 取底部内边距，否则会被底栏遮挡。
4. **滚动收起/出现未实现**：若后续要做，必须做成显式设置项，且禁止在点击瞬间改变栏的位置（AGENTS G）。
5. **触觉**：`HapticFeedback.selectionClick` 在系统关闭触觉时由平台忽略，未额外读系统设置（Flutter 无跨平台查询 API）。
6. **`flutter test` 缓存坑**（D88）：改源码后若测试结果与源码不符，先删 `build/` 与 `.dart_tool/`。

### 8. 你需要手动验证的清单（真机，F3 新增）

68. **悬浮底栏外观**：任意页 → 预期底栏悬浮在页面之上，左右各留 16dp、底部距手势条 16dp，四角 28dp 大圆角，底色为浅灰（surfaceContainer），**没有**半透明模糊/毛玻璃；切换浅色/深色/纯黑/动态取色后底色与文字对比度正常。
69. **选中态**：点「任务」→ 指示器胶囊 200ms 滑到任务、图标变 filled、标签加粗；再点「我的」→ 同样；三个标签**始终**可见（不因未选中而隐藏）。
70. **内容不被遮挡**：首页（有设备时）滚到最底 → 最后一项与底栏上沿仍有约 8dp 间距，不被底栏压住；任务页长列表、我的页设置列表同理；加载骨架屏时也不与底栏重叠。
71. **切页动画**：连续点三个页签 → 表现为「旧页淡出 → 新页淡入并轻微放大」，无左右滑动、无整页白闪；转场期间连点不会卡住或错页。
72. **状态保持**：首页下拉刷新出一份数据 → 切到「我的」再切回 → 数据仍在、不重新加载；任务页滚到中间 → 切换后再回来，滚动位置保持。
73. **系统「移除动画」**：设置 → 无障碍 → 移除动画（或开发者选项「动画时长 0.5x/关闭」）→ 切页应瞬间完成、无淡入淡出。
74. **TalkBack**：逐项聚焦底栏 → 读作「首页，第 1 个标签，共 3 个，已选中」之类（顺序为标签→位置→选中）；双击可切换；焦点框停在目的地本身，转场时位置不跳。
75. **宽屏/折叠屏**：平板或展开折叠屏（≥600dp）→ 底栏消失、左侧出现 `NavigationRail`；页面底部不再留底栏空白；旋转/折叠切换过程中布局不闪错。
76. **触觉**：切换页签时有轻微 selectionClick 震动；点当前页签不震动；系统关闭触觉后不再震动。
77. **无障碍字体**：系统字体调到最大 → 底栏三项文字不截断、图标不被裁切、栏高不变形；若截断请记录实际截图（见风险 1）。

### 9. 下一会话需知

- 新增页签内页面/列表时，底部内边距必须用 `NavBarScope.scrollBottomOf(context)`（或 `pagePaddingOf`），不要写死 `AppSpacing.xxl`。
- 新增导航目的地只需改 `lib/app/app_shell.dart` 的 `_navItems` + `AppTab`，图标约定 outlined/filled 成对出现。
- 悬浮底栏的 token 全部在 `app_tokens.dart`（`floatingNav*`），改尺寸/间距只改这里；设计对照在 `docs/design-spec.md` §5。
- 若要把 `TabFadeThrough` 换回 `PageTransitionSwitcher`，会**重建页面并丢状态**（D86），不要这么做。
- F 节要求的 profile + DevTools 帧耗时取证仍未做（本会话按你的要求跳过），建议下次与 F5/F6 的性能验证合并做。



## F4（阶段二）：Material 3 动效体系（按钮形变、波浪进度、刷新指示器、状态过渡）

> 会话性质：只改 Dart UI / token / 测试 / 文档。**未修改任何 CORE 文件**（两个 check 脚本均 OK），
> 未改 Pigeon 契约，未新增依赖、权限或导出组件。分支 `feature/v2-polish`，tag `f4-done`。
> 动效 token 的查证与取舍见 D89–D99；本节记录实现、验证、性能取证与遗留风险。

### 1. 查证（先查证再使用，AGENTS §E）

| 能力 | 结论 | 证据 |
|---|---|---|
| SDK 的 Material 库 | Flutter 3.50.1 通过官方 `material_ui` 1.12.0 提供 Material 组件；`pubspec.yaml` 已依赖 `^1.1.0`（解析 1.12.0） | `flutter pub deps` / pub cache `material_ui-1.12.0/pubspec.yaml` |
| M3 Expressive 动效 token | **有**：`generated/motion_defaults_m3e.g.dart`、`Springs`、`MotionScheme`（SDK 标注 “under development”） | `material_ui-1.12.0/lib/src/motion.dart`、`theme_data.dart:204-213` |
| 形状变形（shape morph） | **有**：`MaterialShapes`（35 个形状）+ `MaterialShapeBorder`（形状间 morph，带 LRU 缓存）；M3E 按钮选中态形状值在 `elevated_button_defaults_m3e.g.dart:247-305`（胶囊 ↔ 12/16dp） | `material_shapes.dart:39-380`、`material_shape_border.dart:28-130`、`button_style.dart:492-515` |
| 波浪进度 / M3E loading | **没有**：`progress_indicator.dart` 仍只有 Classic 的 determinate/indeterminate，无 wave 参数；flutter/flutter#184945（Linear progress 的 wavy）、#184089（loading indicator）、#168813（M3E 总跟踪）均未落地 | `progress_indicator.dart:428-520`；issue 链接见 D89 |
| 官方刷新指示器 | `RefreshIndicator` 仍是当前官方形态（圆形进度 + M3 配色/高度），没有 M3E loading 形状；本项目沿用并主题化 | `refresh_indicator.dart:194-250`；https://m3.material.io/components/progress-indicators/overview |
| pub.dev 第三方波浪实现 | 见 D90：候选均不满足「维护活跃 + 成熟 + 体积小」；28.6 MB 的包直接违反体积规则，其余为 0.x/1.x 单人维护、月下载 <1.3k。按优先级降到自写 CustomPainter | D90 列出的 pub.dev API 数据 |

### 2. 实现（需求 → 落点）

| 需求 | 实现 | 落点 |
|---|---|---|
| 动效 token 统一、页面只用 token | `AppMotion`：fast 150 / mid 200 / number 250 / common 300 / page 300 / dialog 404 / skeleton 1600 / morph 300 / wave 1500 / list 250；标准与 emphasized 曲线；`resolve()` 在减少动画时归零；`AppDurations`/`AppCurves` 转发兼容 | `lib/theme/motion.dart`；`lib/theme/app_tokens.dart`（export） |
| 启动/停止按钮形变 | 胶囊 1000dp ↔ 16dp 连续圆角；300ms emphasized；图标/文案 AnimatedSwitcher 同步；`minimumSize 104×48`、可见文案固定两字 → 宽度不变；进行中加载圈 + 语义「启动中/停止中」 | `lib/widgets/morph_action_button.dart`；`home_device_tile.dart` |
| 失败/超时回弹并提示 | 失败时运行态不成立 → 形状按同一 300ms 曲线回弹为胶囊；现有 Snackbar 文案不变；超时由 native OkHttp 15s 超时映射为 network 错误 | `home_controller.dart`（未改语义）+ `home_page.dart` 提示路径 |
| 设备运行中进度 | 设备号下方 8dp 不确定波浪（行高由 48dp 按钮决定，不挤动布局）；native 无进度/ETA，故不显示假进度、不加计时器 | `home_device_tile.dart`；D93 |
| 任务页进度 | 不确定波浪替换 `LinearProgressIndicator`，Semantics label=「任务执行进度」/value=「进行中」；确定模式已实现但无数据来源 | `task_status_card.dart`；D94 |
| 波浪只在可见且进行中播放 | 同时要求：`MediaQuery.disableAnimations == false` + `TickerMode.enabled` + 所在 `ModalRoute.isCurrent` + `AppLifecycleState.resumed`；否则停 Ticker，画静态波形（不确定模式停在 35%） | `wavy_progress_indicator.dart` |
| 下拉刷新单一入口 | 首页唯一入口仍是 `RefreshIndicator`；M3 配色（primary / surfaceContainerHigh）、2.5dp、elevation 0；页面无刷新按钮 | `home_page.dart` |
| 二级页 SharedAxis（≤300ms） | 官方 `SharedAxisTransition`（horizontal）+ 自写 `AppSharedAxisPageTransitionsBuilder`（300ms）；预测性返回用公开 API 的 back-gesture 转发器保留跟手 | `lib/app/shared_axis_page_transitions.dart`；`app_theme.dart` |
| 设备增删 | 按 id 差分的 `AnimatedList`（插入展开 / 移除收起，250ms）；内容就地更新不重播 | `lib/widgets/animated_item_list.dart`；`home_device_section.dart` |
| 默认设备切换 | `CommonCard` 颜色 + 连续圆角隐式动画 200ms；勾选标记保留 | `lib/widgets/common_card.dart` |
| 额度/统计数值 | 只有数值变化且可解析为数字时播放一次 250ms 过渡；首次出现、相同值、`--`/带千分位等非纯数值不播；减少动画时立即 | `lib/widgets/amount_text.dart` |
| 成功/失败状态 | 任务状态图标 200ms 缩放+淡入 + 底色过渡，尺寸不变 | `lib/widgets/animated_status_icon.dart`；`task_status_card.dart` |
| 骨架 shimmer | 保持 1600ms 脉冲，仅在 loading；错误/超时后组件被替换 → controller dispose；新增「超时后 0 帧」测试 | `loading_skeleton.dart`（未改）；`home_page_test.dart` |
| 触觉 | `AppHaptics.success/failure`（lightImpact：启动/停止成功与失败）、`selection`（账号切换，沿用底栏的 selectionClick）；系统关闭触觉由平台忽略 | `lib/theme/app_haptics.dart`；`home_page.dart`；`me_page.dart` |

### 3. 验证（本机实测，2026-12-03）

| 命令 | 结果 |
|---|---|
| `cd flutter_app && flutter pub get` | OK（无新增依赖；lock 只解析既有 `animations 3.0.0`） |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **346 通过**（基线 325 + 新增 21；其中 3 条既有测试因实现变化更新断言） |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（96 tasks；8 executed，其余 up-to-date） |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（33.2s；产物 `build/app/outputs/flutter-apk/app-debug.apk`） |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE 文件一致；4 个仅 Intent/颜色差异） |
| `bash flutter_app/tool/check_core_vs_tag.sh` | **OK**（与 pre-flutter 的差异仅 3 个基线文件） |
| `git check-ignore -v secrets.properties` / `git log --all -- secrets.properties` | 有输出（`.gitignore:37`）/ 为空 |

新增/更新的测试：

| 文件 | 覆盖 |
|---|---|
| `test/features/home/device_control_motion_test.dart`（7） | idle→running→idle 形状 1000→16→1000 与中间态；形变前后按钮矩形不变、第二台设备不位移；失败回弹+提示；形变进行中仍可点、停止 pending 防重复；按钮语义（启动/停止 + tap 动作）；启动成功 lightImpact；减少动画时立即到位且 0 持续帧 |
| `test/widgets/wavy_progress_indicator_test.dart`（4） | 确定模式静态 + 语义百分比；不确定模式启停与 TickerMode 恢复；减少动画 0 Ticker；被二级页覆盖后停止、返回恢复 |
| `test/widgets/animated_amount_text_test.dart`（3） | 变化只播一次、首次/相同值不播；非数值直接替换；减少动画立即 |
| `test/widgets/animated_item_list_test.dart`（2） | 插入/移除动画与就地更新；减少动画立即完成 |
| `test/app/shared_axis_page_transitions_test.dart`（3） | builder 类型/时长 ≤300ms；进入页使用 SharedAxis；预测性返回 start/update/cancel/commit 跟手与回位 |
| `test/features/home/home_page_test.dart`（+2） | 超时后骨架停止、错误可重试且 0 残留帧；下拉刷新唯一入口并触发一次刷新 |
| `test/features/tasks/tasks_page_test.dart`（改 1） | 运行中显示 `WavyProgressIndicator`（不再是 Linear） |
| `test/app/floating_nav_bar_test.dart`（改 1） | 设备列表改为嵌套 AnimatedList 后，外层 Scrollable 的取法 |

### 4. 性能与省电（profile + VM Service，2026-12-03）

**方法**：`flutter build apk --profile --dart-define=USE_FAKE_DATA=true`（arm64；模拟器为 x86_64 + native-bridge）；
`flutter run --use-application-binary` 启动后用 VM Service：
`setVMTimelineFlags(["Dart","Embedder","GC"])`，`Frame`（cat=Dart）begin/end 取 UI 帧耗时，
`PipelineItem`（cat=Embedder）b→e 取 raster 帧耗时，
`ext.flutter.profileWidgetBuilds` + `ext.flutter.profileUserWidgetBuilds` 取重建次数（与 DevTools 帧图 / Rebuild Stats 同源）。
两轮采集：帧耗时轮（关闭 build profiling，避免插桩开销）、重建轮（开启）。脚本在 `%TEMP%\f4perf`，未进仓库。
真机数据仍缺（见手动清单 91）；**模拟器 raster 只能作相对参考**。

| 场景 | 帧数 | UI p50 / p90 / max | raster p50 / p90 / max | 用户组件重建（B 事件） |
|---|---|---|---|---|
| 首页静止 3s | **0** | — | — | **0**（0 帧 0 重建） |
| 首页滚动 5 次 | 201 | 3.00 / 3.98 / 19.65 ms | 19.38 / 20.94 / 28.36 ms | HomePage 1、HomeDeviceTile 2、MorphActionButton 2、额度/统计卡各 1 |
| 首页下拉刷新 | 40 | 3.39 / 4.60 / 10.84 ms | 19.73 / 21.42 / 29.65 ms | HomePage 1、设备卡 2、按钮 2 |
| 设备启动（形变+运行波浪 2.6s） | 174 | 2.73 / 4.22 / 49.29 ms | 19.39 / 21.08 / 53.47 ms | HomePage 1、设备区 1、设备卡 2、Morph 2、**Wavy 1**；波浪每帧只重建 CustomPaint（AnimatedBuilder 180） |
| 页签往返（首页→任务→我的→首页） | 61 | 2.88 / 7.32 / 99.98 ms | 20.30 / 50.13 / 102.35 ms | TasksPage 4、TaskStatusCard 4、TaskAccountRecordCard 12、HomePage 3（TickerMode 切换 + 首次渲染） |
| 任务页滚动 | 121 | 2.77 / 3.47 / 5.10 ms | 19.25 / 20.76 / 22.18 ms | 0 页面级重建 |
| 任务运行中（波浪 2.6s） | 119 | 2.68 / 4.51 / 44.76 ms | 19.30 / 20.81 / 60.65 ms | TasksPage 3、TaskStatusCard 3、**Wavy 2**、记录卡 7 |
| 进入额度详情（首次 push） | 13 | 1.85 / 40.12 / 85.91 ms | 20.68 / 64.88 / 89.49 ms | QuotaPage 2（其余为转场框架） |
| 我的页滚动 | 82 | 2.68 / 3.50 / 5.62 ms | 19.30 / 20.87 / 21.61 ms | 0 页面级重建 |
| 设备运行中退后台 3s | **0** | — | — | — |

结论：
- UI 线程全部场景 p90 ≤ 7.4ms（除首次 push 的一次性 shader/glyph 抖动与页签首发），远低于 16.7ms 预算。
- **模拟器 raster p50≈19–21ms，超过 16.7ms**；即使静止后滚动也如此，说明瓶颈在模拟器 GLES/native-bridge，而非动画逻辑；页签/首次 push 的 50–102ms raster 峰值是首次绘制（shader 编译/字形图集）的一次性开销。真机必须复测（手动清单 91）。
- 首页/任务/我的在滚动时**不重建页面级组件**；运行中只有波浪 `CustomPaint` 每帧重建，且包在 `RepaintBoundary` 内。
- 静止首页 3 秒 **0 帧 0 重建**；设备运行中退后台 3 秒 **0 帧** —— 满足 AGENTS §F。

**AnimationController 清单（证明停止/释放）**

| 组件 | 控制器 | 运行时机 | 停止/释放 |
|---|---|---|---|
| `TabFadeThrough` | 显式 `AnimationController`（F3） | 仅页签切换的 300ms | `dispose()`；减少动画时 0ms；结束无 Ticker |
| `LoadingSkeleton` | 显式 `AnimationController.repeat`（F3/会话 3） | 仅加载骨架在树上时 | `dispose()`；`disableAnimations` 时 stop + 静态；隐藏页 TickerMode 静音 |
| `WavyProgressIndicator` | 显式 `AnimationController.repeat`（新） | 不确定 + 系统允许动画 + TickerMode + 路由可见 + 前台 | `_applyMotion` 停止；`dispose()`；post-frame 回调带 `mounted` 守卫；测试断言隐藏/后台/减少动画时 0 Ticker |
| `AmountText` | 显式 `AnimationController`（新） | 数值变化后 250ms 单次 | `dispose()`；减少动画/相同值直接置 1；不可解析不启动 |
| `MorphActionButton` | `TweenAnimationBuilder` 内部 | 目标形状变化后 300ms | 框架在 widget 更新/销毁时释放；减少动画 0ms |
| `AnimatedStatusIcon` | `AnimatedSwitcher`/`AnimatedContainer` 内部 | 图标/底色变化 200ms | 框架释放；尺寸固定 |
| `CommonCard` | `AnimatedContainer` 内部 | 选中/禁用颜色变化 200ms | 框架释放；减少动画 0ms |
| `AnimatedItemList` | `AnimatedList` 内部 | 插入/移除 250ms | 框架释放；减少动画 0ms |
| `MaterialApp` | `AnimatedTheme` 内部 | 主题切换 200ms | 框架释放；静态页不跑 |
| `RefreshIndicator` | 内部 | 仅下拉/刷新期间 | 框架释放；首页唯一入口 |
| `NavigationBar` | 内部指示器 | 仅选中变化 200ms | 框架释放；静止不跑 |

### 5. 风险与已知问题

1. **模拟器 raster 超标**：p50 19–21ms（>16.7ms），无法据此判断真机流畅度；需按手动清单 91 在真机 profile + DevTools 复测。
2. **预测性返回的视觉与 Android 16 规范不同**：本实现让 SharedAxis 跟手滑动（可取消、可提交，widget 测试已覆盖），而非 shared-element/scale 规范。功能不丢，但外观与系统默认不同；需 Android 14+ 真机确认手感。
3. **波浪是 M3E 的工程近似**：不确定段为 32% 宽波形平移（1500ms/周期），波幅/波长按 8dp 高、40dp 波长取值；确定模式静态。规格允许调 token，若视觉验收要求更接近 Compose，只需改 painter/token。
4. **确定进度无处可用**：bridge 没有可信总量（lane 的 `accountIndex/accountCount` 语义未核实，按规则不猜），因此应用内只有不确定模式；后续若核心补字段，给 `WavyProgressIndicator(value:)` 传值即可（会自动静态）。
5. **设备运行无计时**：故意不加每秒定时器（AGENTS §F）；用户看不到「已运行多久」，只有波浪与「接水中」。
6. **页签切换会重建任务页组件**（4 次/趟）：来自 `TasksPage.isActive`/TickerMode 与运行记录分组；可在 F5/F6 若发现卡顿再优化，但不要在 build 里加网络/排序。
7. **`AnimatedList` 嵌 `ListView`（shrinkWrap）**：设备数量少时无问题；若未来设备列表很长，应换成 `SliverAnimatedList`。
8. **数字过渡的格式边界**：`AmountText` 只对「前缀 + 纯数字 + 后缀」做过渡；带千分位、百分号混排等字符串会直接替换（当前 native 格式化不含千分位）。
9. **触觉无系统开关查询**：依赖平台忽略；无声明的“触觉设置”读法。
10. **测量脚本与截图未入库**：性能脚本在 `%TEMP%`（可复现步骤见 §4），仓库只保留结论；如需要可后续把脚本整理进 `tool/`。

### 6. 你需要手动验证的清单（真机，F4 新增）

78. **启动形变**：首页点设备「启动」→ 按钮在大约 0.3 秒内从胶囊变成 16dp 圆角、图标变停止、文字变「停止」；同一行设备号与卡片高度不跳、按钮左右边缘不移动；第二台设备按钮不受影响。
79. **停止回弹**：运行中点「停止」→ 形状回到胶囊；若原生拒绝/超时 → 形状回弹、弹出错误 Snackbar，按钮不卡在运行态。
80. **运行中波浪**：设备运行中，设备号下方出现细波浪进度；约 1.5 秒一个周期；停止后立即消失；卡片高度与按钮位置不变。
81. **任务页波浪**：任务运行中，状态卡出现波浪进度；切到别的页签/返回桌面/锁屏 → 动画停止（不耗电），回来后继续；任务结束后消失。
82. **刷新入口**：首页只有下拉刷新，没有任何刷新按钮/图标；下拉出现 M3 圆形指示器（主题色），松手刷新额度/统计/设备；失败时保留旧数据并提示。
83. **减少动画**：设置 → 无障碍 → 移除动画；再走 78–82：形状立即切换（无过渡）、波浪变静帧、页签与二级页转场立即完成、骨架屏静止。
84. **前后台**：设备运行中按 Home 退后台 → 通知栏仍显示前台服务（原生），但界面不再出帧；回前台波浪继续、数据刷新。
85. **预测性返回（Android 14+，开发者选项开启预测性返回动画）**：从额度详情/消费记录/添加设备页左侧边缘右滑 → 页面跟手横移、可取消回位、松手返回；不出现黑屏/闪白/双动画。
86. **二级页进入**：点额度卡/统计卡/添加设备 → 新页从右侧轻微滑入并淡入（SharedAxis，≤300ms），无缩放弹跳。
87. **数字过渡**：下拉刷新后额度/今日/本月/本年数字变化时有一次约 0.25 秒的滚动式过渡；数字没变时不播放；首次进入不播放；`--` 不播放。
88. **设备增删与默认切换**：删除设备 → 卡片收起、Snackbar 可撤销；撤销/添加 → 卡片展开；点「设为默认」→ 卡片底色/勾选标记平滑过渡，不超过 0.2 秒。
89. **触觉**：启动成功、启动失败、切换账号各震动一次（轻）；关闭系统「触觉反馈」后不再震；切页签仍有 selectionClick。
90. **主题与字体**：浅色/深色/纯黑/动态取色下按钮、波浪、刷新指示器对比度正常；字体 200% 时设备按钮两字不截断、不溢出，形变前后尺寸不变；窄屏/宽屏不破版。
91. **真机性能**：真机 `flutter build apk --profile` 后用 DevTools Performance 录制首页滚动、下拉刷新、设备启动、任务运行、二级页进入各 3 次，确认 UI/Raster 帧耗时 p90 < 16.7ms；若 Raster 偏高，记录设备型号与是否 Impeller。

### 7. 下一会话需知

- 任何新动效一律走 `AppMotion`（时长/曲线/`resolve`），不要写死 `Duration`/`Curve`；页面测试可引用 `AppMotion.morph` 等 token 断言。
- 需要“长时间运行”的进度条用 `WavyProgressIndicator`，它自己会在 TickerMode/路由覆盖/后台/减少动画时停 Ticker；不要再直接 `repeat()` 一个 Controller。
- 设备按钮的布局契约：可见文案固定两字（启动/停止），`minimumSize 104×48`；加长文案会破坏「形变不挤动布局」。
- 二级页转场由 `AppTheme.pageTransitionsTheme` 统一注入；不要再单独给某个 `MaterialPageRoute` 设 `PredictiveBackPageTransitionsBuilder`（会绕过 SharedAxis 或造成双动画）。
- 设备列表用 `AnimatedItemList`（不重建整页）；若改成长列表请换 `SliverAnimatedList` 并保留 id 差分。
- 性能取证方法在 §4；模拟器 raster 不可当真机结论，真机复测后把数据补进本节。
- 若后续接入确定进度（任务/接水有总量），给 `WavyProgressIndicator(value: 0..1, semanticsValue: 'n%')`；不要自己画。


## R1：改名为「大禹治水」，独立于上游

> 分支 `feature/v2-polish`；起点 tag `before-rename`（e171fef），终点 `r1-done`。
> 远端：`origin` 原本指向上游，按用户确认重命名为 `upstream`；**全程未 push**。
> 参数：显示名 大禹治水｜applicationId `com.dayu.zhishui`｜Dart 包 `dayu_zhishui`｜版本 1.0.0+1｜仓库显示名 大禹治水｜上游 nocookies111/life-798（MIT，基线 commit `86566185aac1138e80c49ff0267d42a18f3452ec`）。

### 1. 做了什么

- **Android**：`namespace`/`applicationId` → `com.dayu.zhishui`；`src/main/java`、`src/main/kotlin`、`src/test/kotlin` 三处 `git mv` 到 `com/dayu/zhishui`；package/import/全限定类名/Intent action/PendingIntent action/MethodChannel 名/NativeRoutes extra 全部机械替换（只换字符串，不改类名、方法名、变量名与逻辑）；Manifest 仍用相对类名（`.MainActivity` 等，靠 namespace 解析），本工程无 FileProvider（无 authorities 可改）；Gradle `rootProject.name = dayu_zhishui`、`base.archivesName = dayu-zhishui`（Gradle 产物 `dayu-zhishui-debug.apk`）；Pigeon 用 `tool/gen_pigeon.sh` 重新生成（Kotlin 输出路径/包名 `com.dayu.zhishui.bridge.pigeon`，通道前缀 `dev.flutter.pigeon.dayu_zhishui`）。
- **Dart**：`pubspec.yaml` 的 name/description/version 改为 `dayu_zhishui` / 大禹治水说明 / `1.0.0+1`；149 个文件的 `package:water_widget` → `package:dayu_zhishui`。
- **跟随改的硬编码旧包名/品牌串**：`User-Agent: WaterWidget/x` → `DayuZhishui/x`（IlifeApi、AppUpdates 及两个 Kotlin 测试）；`AppUpdates.kt` 更新源改占位仓库 `dayu-zhishui/dayu-zhishui`（用户确认，F9 校正）；CI 产物名 `WaterWidget-*` → `DayuZhishui-*`；CI 临时 keystore 名 `dayu-zhishui-release.jks`；`com.water.widget/native_entry` 通道名 → `com.dayu.zhishui/native_entry`。
- **刻意不动的键名/常量**（不含旧包名或品牌，或属功能/协议约定）：SharedPreferences 名 `accounts_cfg`、`usage_history_v1`、`water_usage_settings`、`auto_tasks`、`task_risk_consent`、`app_updates`、`appearance_settings`；通知渠道 ID `water_session`/`water_result`/`task_progress` 与渠道名「接水提醒/接水完成/积分任务进度」；磁贴标签「启动设备」；任务/接水动作里不含包名的常量；厂商协议串 `Android_ilife798_3.1.9`（服务端约定的 User-Agent，不是上游标识，按「独立单词」规则不匹配禁用串 life798）。
- **用户可见文案**（位置｜原文｜新文）：
  | 位置 | 原文 | 新文 |
  |---|---|---|
  | `res/values/strings.xml:app_name`（桌面/任务管理器标签） | 出水小部件 | 大禹治水 |
  | `lib/l10n/strings.dart:AppStrings.appName`（MaterialApp.title、关于页标题） | 出水小部件 | 大禹治水 |
  | 关于页「开源地址」行 | 开源地址 / github.com/nocookies111/life-798 | 上游项目 / github.com/nocookies111/life-798（改为上游致谢入口） |
  | 关于页版本行 | 当前版本 v5.5.0 | 1.0.0 · 基于 life-798（MIT）修改（`MeStrings.aboutVersionLine`） |
  | `assets/legal/disclaimer.md`、`privacy.md`（3 处） | 本应用「出水小部件」 | 本应用「大禹治水」 |
  | `flutter_app/README.md` 标题 | water_widget（Flutter 宿主） | dayu_zhishui（Flutter 宿主） |
  功能性标题（「饮水控制中心」「启动设备」「接水提醒」等）不改；本工程没有导出/备份文件名逻辑，导出文件名不适用。
- **更新检查（F9 前暂停）**：新增 `lib/app/feature_flags.dart`（`kAppUpdateCheckEnabled = false`，带 F9 TODO）；`AppShell._autoCheckUpdate` 直接返回（启动/回前台不检查）；我的页设置分组隐藏「应用更新」入口；`UpdateController`/`UpdateApi`/`update_page.dart` 保留，F9 恢复时只改开关与入口。`me_page_test` 改为断言入口不存在，`legal_gate_test` 注释同步。
- **文档**：README 开头新增「与上游项目的关系」（上游链接、所基于 commit、无隶属关系、问题在本仓库反馈、主要改动、致谢）；新建 `CHANGELOG.md`（1.0.0＝基于上游 `8656618` 的独立版本）；`NOTICE` 增加「大禹治水」来源说明与上游 MIT 全文（LICENSE 全文未改）；AGENTS 阶段二 A 参数表填值、新增阶段二 I「R1 改名授权」；`flutter_app/README.md` 同步。

### 2. CORE 改动（已登记 `docs/core-change-allowlist.md`）

- 34 个 CORE 文件：仅包名机械替换（package/import/全限定类名/Intent action 字面量）。
- `IlifeApi.java`：User-Agent 品牌串一行。
- `AppUpdates.kt`：`PROJECT_URL`/`LATEST_RELEASE_API`（占位仓库）、APK 资产名前缀、User-Agent。
- `tool/check_core_unchanged.sh` 比较前做归一化：`com.dayu.zhishui` → `com.water.widget`（包名），外加 `DayuZhishui/`、`DayuZhishui-`、占位仓库 → 上游原文三条品牌串映射；其余任何改动仍会失败。

### 3. 检查脚本

- 新增 `flutter_app/tool/check_rename.sh`：禁用 `com.water.widget`、`com/water/widget`、`water_widget`、`life-798`、`life798`（独立单词）、`nocookies111`、`WaterWidget`（独立单词，`WaterWidgetProvider` 等类名不算）；扫描 git 跟踪 + 未忽略的新文件，排除 `legacy/`（上游基线，保留旧包名做逐字节对照）、`third_party/`、`m3_reference/`；`docs/rename-allowed.txt` 逐项写理由，当前 15 个文件豁免（LICENSE、NOTICE、README、CHANGELOG、AGENTS、历史迁移 docs、关于页 l10n、法律文本致谢、两个检查脚本自身）。
- `tool/check_core_unchanged.sh` 已按上节归一化，仍保留会话 8 的 4 文件 Intent/颜色归一化。

### 4. 验证（本机实测，2026-12-03）

| 命令/检查 | 结果 |
|---|---|
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留；白名单豁免 15 个文件） |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE 文件归一化后一致） |
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **318 通过**（All tests passed!） |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（29 个测试类、**188** 个用例，0 失败） |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（`flutter-apk/app-debug.apk`；Gradle 产物 `outputs/apk/debug/dayu-zhishui-debug.apk`） |
| `aapt2 dump badging` | `package=com.dayu.zhishui`、`versionCode=1`、`versionName=1.0.0`、`application-label=大禹治水` |
| 合并 manifest 组件数（改名前→改名后） | activity 9→9、service 7→7、receiver 4→4、provider 2→2；exported 属性逐项一致（MainActivity、PayResultActivity、AlipayResultActivity、WaterTileService、ProfileInstallReceiver 为 true，其余 false） |
| APK 字符串扫描 | `classes*.dex`、`resources.arsc`、二进制 Manifest 中 `com.water.widget` / `com/water/widget` **零命中** |
| `git check-ignore -v secrets.properties` / `git log --all -- secrets.properties` | 有输出 / 为空 |

### 5. 决策与理由

- **legacy/ 保留旧包名并排除在 check_rename 外**：它是上游 Compose 基线，`check_core_unchanged.sh` 依赖它与 Flutter 副本逐字节对照；机械改名会让「与上游一致」的证据失效。用户已确认此方案。
- **AppUpdates 指向占位仓库**：用户确认先占位、F9 校正；更新入口已在 Dart 隐藏，不会触达该地址。
- **`Android_ilife798_3.1.9` 保留**：这是发给服务端的厂商协议 User-Agent，不是上游项目标识；禁用串 life798 按独立单词匹配，不会命中它。
- **关于页上游文案分两行**：卡片标题显示「大禹治水」，副标题「1.0.0 · 基于 life-798（MIT）修改」，合起来即要求的展示内容，避免同一卡片重复应用名。

### 6. 已知风险与 TODO

- **F9**：把 `AppUpdates.kt` 的占位仓库换成真实 owner/repo；恢复 `kAppUpdateCheckEnabled = true`、我的页入口与自动检查测试；确认真实 Release 资产名与 `DayuZhishui-<tag>-release.apk` 一致。
- **签名**：`.github/workflows/android.yml` 的 `EXPECTED_RELEASE_CERT_SHA256` 仍是旧证书 SHA-256；新 applicationId 不要求换签名，但若换 keystore 必须同步该常量。
- **旧包名残留**：只在 `legacy/`（刻意）与白名单文档/法律致谢中出现；`check_rename.sh` 会持续守住其他位置。
- **升级路径**：applicationId 变化意味着全新安装、与旧版可共存；不迁移旧数据（旧数据仍在旧包里）。版本号回到 1.0.0+1 是独立版本线的起点。

### 7. 你需要手动验证的清单（真机）

1. **新旧版共存**：同时安装 v5.5.0（`com.water.widget`）与本版（`com.dayu.zhishui`）→ 桌面出现两个图标，名称分别为「出水小部件」「大禹治水」；分别启动互不影响，各自数据独立。
2. **全新安装 → 须知 → 跳过登录**：卸载本版后全新安装 → 启动出现「使用须知」→ 同意 → 欢迎页 →「暂不登录，先看看」→ 进入未登录首页；杀进程重开不再弹须知。
3. **添加小部件**：长按桌面 → 小部件 →「大禹治水」→ 拖出；未配置时点按回到 App 首页；已配置时点「启动设备」触发接水。
4. **磁贴**：下拉控制中心 → 编辑 → 添加「启动设备」→ 未配置点击弹出提示并打开 App；已配置点击能启动设备。
5. **通知点击**：触发接水/任务通知 → 杀掉进程后点通知冷启动落首页；App 在二级页时点通知热启动回首页层级。
6. **扫码**：添加设备 →「扫码添加」→ 相机权限 → 扫有效二维码自动填设备号；拒绝权限时底部弹窗三项（去系统设置/重新尝试/手动输入）。
7. **充值回跳（不真实支付）**：额度详情 → 充值 → 拉起支付宝后直接返回/取消 → 应显示「已取消支付」，不出现「查询本次充值结果」；不要实际付款。

### 8. 下一会话需知

- 改名已完成；任何新增文件都不得出现禁用串（跑 `check_rename.sh`），需要保留旧串时先加 `docs/rename-allowed.txt` 并写理由。
- CORE 仍受 `check_core_unchanged.sh` 保护；新增 CORE 改动先登记 `docs/core-change-allowlist.md`。

## F5（阶段二）：系统级实时状态展示（Live Updates）

> 标签说明：仓库原有的 `f5-done` 指向 `feature/compose-m3e` 的「UI 回到 Compose」实验；经用户确认（2026-12-03），本会话把 `f5-done` 覆盖为本次 Flutter/Live Updates 提交。旧的 Compose 实验仍保留在 `feature/compose-m3e` 分支（其 F5 提交为 `e704ccc`），只是不再有同名标签。

### 1. 目标与范围

- **接水中**：设备名、已接水时长、金额（进行中显示「待结算」）、预估水量占位（遵守「显示预估水量」开关）、「停止」动作（真正下发设备停止，用户确认）。
- **积分任务中**：第 x/共 y 个账号、当前任务、已确认积分；完成后一条一次性总结并收起。
- 只改原生通知呈现层（`AppNotifications`、`TaskNotificationTextFormatter`、`TaskForegroundService`、`WaterService`）的样式、渠道、字段；触发时机、轮询、计费、任务逻辑均未改。唯一经用户批准的业务改动是通知「停止」复用页面内既有停止逻辑（D103）。
- 不在通知中出现手机号、token、cookie、完整设备标识（设备名取别名/官方名/末 6 位）。

### 2. 官方文档查证（链接与结论）

| 项目 | 结论 | 来源 |
|---|---|---|
| 置顶条件 | 标准样式（Standard/BigText/Call/`ProgressStyle`/Metric）、manifest 声明 `POST_PROMOTED_NOTIFICATIONS`、`setRequestPromotedOngoing(true)`（或 `EXTRA_REQUEST_PROMOTED_ONGOING`）、ongoing、有 contentTitle、无 RemoteViews、非 group summary、非 colorized、渠道重要性 > `IMPORTANCE_MIN` | [Create live update notifications](https://developer.android.com/develop/ui/views/notifications/live-update)、[Builder#setRequestPromotedOngoing](https://developer.android.com/reference/android/app/Notification.Builder#setRequestPromotedOngoing%28boolean%29) |
| 运行时可判定 | `NotificationManager.canPostPromotedNotifications()`（用户是否允许）、`Notification.hasPromotableCharacteristics()`（格式是否合格）、`Notification.FLAG_PROMOTED_ONGOING`（系统是否已置顶） | [canPostPromotedNotifications](https://developer.android.com/reference/android/app/NotificationManager#canPostPromotedNotifications%28%29)、[hasPromotableCharacteristics](https://developer.android.com/reference/android/app/Notification#hasPromotableCharacteristics%28%29) |
| 状态栏芯片 | `setShortCriticalText` 或 `setWhen`；芯片最大 96dp，**文本 <7 字符才完整显示**，不足一半只显示图标；倒计时/计时用 `setUsesChronometer` | [setShortCriticalText](https://developer.android.com/reference/android/app/Notification.Builder#setShortCriticalText%28java.lang.String%29)、live-update 文档「Status chip appearance」 |
| 用户可关闭 | 系统设置可按应用关闭实时更新；文档给的跳转 action 是 `Settings.ACTION_MANAGE_APP_PROMOTED_NOTIFICATIONS`，但 AOSP 实际公开的是 `Settings.ACTION_APP_NOTIFICATION_PROMOTION_SETTINGS`（两者不一致，本会话不提供跳转入口，避免使用不存在的常量） | [live-update 文档](https://developer.android.com/develop/ui/views/notifications/live-update)、AOSP `NotificationManager.java` |
| 进度样式 | `Notification.ProgressStyle` 支持确定/不确定进度、分段、节点、tracker 图标；`NotificationCompat.ProgressStyle`（core 1.17.0）在低版本自动退回普通通知 | [Notification.ProgressStyle](https://developer.android.com/reference/android/app/Notification.ProgressStyle) |

### 3. 版本与构建影响（结论：无需升级）

- **compileSdk**：现为 37（≥36），已能编译 `ProgressStyle`、`setRequestPromotedOngoing`、`canPostPromotedNotifications` 等 API，**不升级**。
- **targetSdk**：保持 35。AOSP `NotificationManagerService` 的置顶路径只检查权限、`canBePromoted`、`hasPromotableCharacteristics()` 与渠道重要性，**不检查 targetSdk**；升 36 会引入 Android 16 edge-to-edge 等[行为变更](https://developer.android.com/about/versions/16/behavior-changes-16)，对 Live Updates 无收益。Google Play 2026-08-31 起要求新更新 target 36，但本项目不走 Play 分发；将来上架需单独处理。
- **Flutter/AGP**：无影响。仅新增 androidTest 依赖与 manifest 权限；`NotificationCompat` 由既有 `androidx.core:core-ktx:1.17.0` 提供。
- **API 36.0 与 36.1 的差异（重要）**：本地 `android-36` SDK 的 `android.jar` 没有 `Manifest.permission.POST_PROMOTED_NOTIFICATIONS` 与 `Builder#setRequestPromotedOngoing`；AOSP [android-16.0.0_r1](https://android.googlesource.com/platform/frameworks/base/+/android-16.0.0_r1/core/java/android/app/Notification.java) 的 `hasPromotableCharacteristics()` 还是「必须 colorized」的原型，而 [android-17.0.0_r1](https://android.googlesource.com/platform/frameworks/base/+/android-17.0.0_r1/core/java/android/app/Notification.java) 与现行文档一致。实测：36.0 模拟器 `canPostPromotedNotifications()` 恒 false、`pm grant` 报 Unknown permission，只能降级；36.1 起完整可用。代码用 `LiveUpdateSupport.isSupported()` + `canPromote()` 双重判定，36.0 自动走普通通知，不崩溃、不弹窗。

### 4. 厂商方案（结论：均不实现）

| 厂商 | 查证结果 | 结论 |
|---|---|---|
| 小米超级岛 | 官方指南存在，但需邮件申请「焦点通知权限」、联调需设备白名单，查询/发送依赖反射与 `miui.focus.param` 私有 extras（[开发指南](https://dev.mi.com/xiaomihyperos/documentation/detail?pId=2131)、[Q&A](https://dev.mi.com/xiaomihyperos/documentation/detail?pId=2146)） | **不实现**：有白名单、依赖私有 API，触碰任务红线 |
| OPPO 流体云 | 需企业认证、联系 OPPO 确认、云侧 client_id/secret 与意图共享接入（[接入准备](https://open.oppomobile.com/documentation/page/info?id=13572)） | **不实现**：非自助公开 API，需商务/白名单 |
| 三星 Now Bar | One UI 8 起由系统读取 Android 16 Live Updates，第三方无需单独 SDK；One UI 7 及更早只有系统应用（[Samsung 社区说明](https://community.samsung.com/jp/conversations/2e73f9/now-bar%E3%82%92%E6%8B%A1%E5%BC%B5%E3%81%97%E3%81%A6%E3%81%BF%E3%82%88%E3%81%86/r1_36453880?commentId=r1_36465834&replyId=r1_36466287#M7390)） | **不单独实现**：One UI 8+ 随 AOSP Live Updates 自动生效；不引入三星私有 extras |

### 5. 实现落点

- `AppNotifications.java`：NotificationCompat 基础 Builder（小图标/强调色/PRIVATE/静音/onlyAlertOnce）；接水通知 `ProgressStyle` + `setRequestPromotedOngoing` + `setShortCriticalText` + `setUsesChronometer` + 锁屏公开版本 + 「停止」`PendingIntent.getService`；接水结果通知补公开版本；`openApp(route)` 支持 home/tasks。
- `WaterNotificationTextFormatter.kt`（新增，纯函数）：启动/接水/停止中/查询四阶段文案；金额「待结算」；预估水量仅在开关开启时出现；公开版本不含设备名。
- `WaterService.java`：通知阶段枚举、设备名只读解析、`ACTION_STOP_DEVICE` 分支（复用 `DeviceApiImpl.stopDevice`，失败 Toast 并恢复阶段）；不新增轮询/计时器。
- `WaterNotificationActions.kt`（新增）：通知动作到既有停止逻辑的适配；`DeviceApiImpl` 权限参数改为可空（通知场景无 Activity）。
- `TaskNotificationTextFormatter.kt`：标题「今日任务…」、第 x/共 y 个账号、短文本/公开版本、账号标签手机号脱敏。
- `TaskNotifications.kt`（新增）：任务通知呈现层；`TaskForegroundService` 只委托，不参与状态机。
- `NativeRoutes.kt`：补 `ROUTE_TASKS` / `ROUTE_ME`（Dart 侧已支持）。
- manifest：新增 `POST_PROMOTED_NOTIFICATIONS`（普通权限，已登记）。
- `check_core_unchanged.sh`：上述 4 个 CORE 文件改为与 `tool/core-baseline-f5/` 逐字节比较（F5 后任何改动仍会失败），其余文件继续与 legacy 比较。

### 6. 行为

- **静音**：两条渠道原本就是 `IMPORTANCE_LOW`，通知再 `setSilent(true)`；不新增声音/振动/led。渠道 ID/名称/重要性未改（避免重置用户已有设置）。
- **频率**：接水只在启动/接水中/停止中/查询四个状态变化时更新，时长由系统 chronometer 渲染，**没有每秒定时器**；任务沿用既有状态流更新。
- **结束/划掉**：完成时 `stopForeground(STOP_FOREGROUND_REMOVE)` 立即移除进行中通知，另发一次性结果通知（`autoCancel`）；用户划掉结果通知即消失。
- **点击**：接水通知/结果 → 首页；任务通知/结果 → 任务页（`route=tasks`）。
- **锁屏**：外层 `VISIBILITY_PRIVATE` + `setPublicVersion` 通用文案；设备名、金额、账号不上锁屏。
- **权限被拒**：`POST_NOTIFICATIONS` 沿用 D54 的「启动动作后申请一次」，系统在永久拒绝后不再弹；发送端捕获 `SecurityException` 继续服务，结果回退 Toast。`POST_PROMOTED_NOTIFICATIONS` 从不弹窗，未授予就只发普通通知。

### 7. 验证

| 命令/场景 | 结果 |
|---|---|
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**，31 个测试类、**199** 个用例、0 失败（新增 formatter/脱敏/版本边界用例） |
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **318 通过** |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE；F5 的 4 个文件与 F5 基线一致） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| 密钥检查 | `git check-ignore -v secrets.properties` 有输出；`git log --all -- secrets.properties` 为空 |
| **API 36.0 模拟器**（`android-36` google_apis，Android 16） | instrumentation **3 tests OK**：置顶用例被 assume 跳过、降级用例通过；`dumpsys notification` 中 `id=9911/9912` **无** `PROMOTED_ONGOING`，`id=9913` 保持 `ONGOING_EVENT`（普通前台通知）；截图 `docs/screenshots/f5-live-update-fallback-api36-0.png` |
| **API 36.1 模拟器**（`android-36.1` google_apis，Android 16 QPR） | instrumentation **3 tests OK**；`dumpsys notification` 中 `id=9911/9912` 均带 `PROMOTED_ONGOING` 且 `android.requestPromotedOngoing=true`；状态栏芯片显示「接水中」，通知卡显示设备名/计时/待结算/「停止」。截图 `docs/screenshots/f5-live-update-shade-api36.png`、`f5-live-update-chip-api36.png` |
| **API 37 模拟器**（`android-37.0`，Android 17） | instrumentation **3 tests OK**；同样带 `PROMOTED_ONGOING`。截图 `docs/screenshots/f5-live-update-shade-api37.png`、`f5-live-update-chip-api37.png` |
| **API 35 模拟器**（`android-35` google_apis，Android 15） | instrumentation **3 tests OK**（置顶用例 assume 跳过、降级用例通过）；`dumpsys notification` 中 `id=9913` 为普通 ongoing 通知、无 `PROMOTED_ONGOING`；展开通知栏为普通卡片、无状态栏芯片。截图 `docs/screenshots/f5-live-update-fallback-api35.png` |
| 低版本（API 33–34） | 无对应系统镜像；代码与 35 同一分支（`SDK_INT < 36`），由 `LiveUpdateSupportTest` 覆盖版本边界（35/34/33 = false、36/37 = true）。 |

![低版本降级（API 35 通知栏）](screenshots/f5-live-update-fallback-api35.png)

![接水实时更新（API 36.1 通知栏）](screenshots/f5-live-update-shade-api36.png)

![状态栏芯片（API 36.1）](screenshots/f5-live-update-chip-api36.png)

### 8. 你需要手动验证的清单（真机）

1. **API 36.1+/17 接水**：登录并选设备 → 启动接水 → 通知栏出现「接水中 · 设备名」、计时、「金额待结算」、开启「显示预估水量」时出现「预估水量结算后显示」；状态栏出现「接水中」芯片；无声音/振动。
2. **停止**：点通知里的「停止」→ 设备真实停止；通知先显示「正在停止设备」再转「正在查询本次消费」；断网时 Toast 报错并恢复「接水中」。
3. **接水完成**：账单出现后，进行中通知立即消失，只留一条「接水完成」结果通知（自动清除、点击回首页）；锁屏只显示通用文案。
4. **任务运行**：运行今日任务 → 通知显示「今日任务运行中 · 已确认 +N 分」「第 x/共 y 个账号 · 当前任务」；结束后变一次性总结，点击进任务页。
5. **低版本**：Android 13/14/15 上重复 1–4：应有普通前台服务通知、无状态栏芯片、无崩溃。
6. **通知权限**：拒绝通知权限后再启动接水/任务 → 服务继续运行、无通知、不反复弹窗；再次进入系统设置开启后，下一次启动恢复通知。
7. **电量/频率**：接水静置 5 分钟，通知不闪烁、不每秒刷新；计时由系统时间字段递增。
8. **脱敏**：账号没有昵称（`Account.name` 为空）时，任务通知不得出现完整手机号。

### 9. 下一会话需知

- F5 的 4 个 CORE 文件基线在 `flutter_app/tool/core-baseline-f5/`；再改它们必须同步更新基线并在 `docs/core-change-allowlist.md` 登记，否则 `check_core_unchanged.sh` 会失败。
- 通知「停止」会走网络；进程被系统回收后点「停止」不会生效（session 为空），这是既有前台服务生命周期的边界，不要为此加轮询。
- 厂商实时通知只在 One UI 8+ 随 AOSP 生效；小米/OPPO 仍不实现，除非将来它们提供无需白名单的公开 API。
- 真机验证 API 36.0 时只能看到普通通知（平台没有公开置顶 API）；要演示 Live Updates 请用 36.1+ 或 37。

## F6（阶段二）：品牌标识

### 1. 方案与资产

- 选定「空碗 + 悬停水珠」；无人物、无文字；不使用学校、慧生活798 或第三方标识。颜色：纸 `#F4EFE3`、深青 `#00677D`、碗内 `#00363F`、水珠种子色 `#0097A7`、柔光 `#7FE0EC`。
- 1024 源：`docs/logo/explorations/bowl-drop.svg`（碗体水平居中、略低于画面中心；碗托顶部压入碗身 30px，无接缝；水珠距碗口约 35px）。
- 512 展示版：`docs/logo/logo-512.svg` / `logo-512.png`；应用内版：`docs/logo/logo-mark.svg` / `logo-mark.png`、`flutter_app/assets/logo/logo-mark.png`。
- 导出脚本：`docs/logo/tools/export_logo.py`（从 1024 源生成 512 SVG/PNG、Android 矢量、应用内 PNG；位图不是唯一源）；小部件预览 PNG 由 `docs/logo/tools/render_widget_preview.py` 生成。
- 手写步骤 1 的 3 个图标候选与拼板仍保留在 `docs/logo/candidates/`、`docs/logo/preview.png`，仅作过程记录；最终采用碗+水珠。

### 2. Android 图标 / 启动页 / 小尺寸

| 项目 | 实现 |
|---|---|
| 自适应图标背景 | 固定 `#00677D`（不再跟随动态色；保证纸色前景对比） |
| 前景 | `ic_launcher_foreground.xml`：108dp，纸色碗 + 深色碗内 + 浅青水珠，落在 66dp 安全区 |
| 单色层 | `ic_launcher_monochrome.xml`：108dp 实心碗 + 水珠，系统主题着色 |
| Android 12+ 启动页 | 复用前景；`splash_icon_background` 固定 `#00677D`；启动页底色仍随浅/深色/动态中性色 |
| 通知小图标 | 保留 `ic_water_drop.xml` 的水滴单形（24dp 下比整碗清楚），纯白 alpha |
| 磁贴 / 小部件标题 | `ic_logo_mark.xml`：24dp 视口内 20dp 碗+水珠；manifest 磁贴 icon 与 `widget_water.xml` 已切换 |
| 小部件预览 | `widget_info.xml` 使用 `android:previewImage="@drawable/widget_preview"`（4×2 PNG，标题/按钮/状态；`previewLayout` 在 Pixel Launcher 上空白，已移除） |

### 3. 关于页与 README

- 关于页徽章：56dp 纸色底，`StadiumBorder`（与 `app_shell.dart` 的悬浮底栏同一形状），1dp 种子色 35% 边框，内部 40dp `logo-mark.png`；浅/深色均显示。
- README 顶部放 `docs/logo/logo-512.png`（160px 显示）并链接 `logo-512.svg`、`logo-mark.svg`、`logo-512.png`。
- 未改 applicationId、签名、存储键或 CORE；新增资源仅 `assets/logo/` 与 drawable/xml，已在 pubspec 声明。

### 4. 验证

| 命令/场景 | 结果 |
|---|---|
| `flutter analyze` | **No issues found!** |
| `flutter test` | **319 通过**（新增「关于页展示应用 Logo」） |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL** |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| 密钥检查 | `git check-ignore -v secrets.properties` 有输出；`git log --all -- secrets.properties` 为空 |
| API 37 模拟器（Android 17） | 启动页、桌面图标、最近任务、关于页浅/深色、快捷设置磁贴已截图核对；浅色关于页徽章为纸色圆底 + 种子色细边，深色同样可见 |
| 通知栏 / 小部件选择器 / 系统主题图标 | 小部件选择器已在 API 37 模拟器核对：新应用组「大禹治水」显示碗+水珠图标与 4×2 预览图（截图 `f6-widget.png`）；通知栏真实接水通知、系统主题图标开关未逐项截图，留真机复验 |

截图：

![启动页](screenshots/f6-splash.png)

![桌面图标](screenshots/f6-launcher.png)

![最近任务](screenshots/f6-recents.png)

![关于页（深色）](screenshots/f6-about-dark.png)

![关于页（浅色）](screenshots/f6-about-light.png)

![快捷设置磁贴](screenshots/f6-tile.png)

![小部件选择器预览](screenshots/f6-widget.png)

### 5. 你需要手动验证的清单（真机）

1. **桌面图标**：桌面/应用抽屉 → 圆形/圆角遮罩下碗与水珠完整；换浅色/深色壁纸后仍可辨。
2. **主题图标**：系统「壁纸和样式」开启主题图标 → 图标变为系统单色碗+水珠，不被裁切。
3. **启动页**：冷启动 → 主题色圆底 + 纸色碗/浅青水珠，进入首页无白屏。
4. **最近任务**：多任务卡片顶部显示新图标；从任务卡返回应用正常。
5. **通知**：登录并启动接水 → 通知栏小图标为纯白水滴；收起/展开、浅/深色下均可见。
6. **磁贴**：控制中心添加「启动设备」→ 图标为碗+水珠，系统着色；点击行为不变。
7. **小部件选择器**：长按桌面 → 小部件 → 找到大禹治水小部件 → 预览为真实布局（标题+按钮+状态），拖到桌面后标题左侧为碗+水珠。
8. **关于页**：我的 → 关于 → 徽章为 56dp 圆形纸底、种子色细边，与底部悬浮栏的圆角语言一致；浅/深/纯黑/动态色下均不破版。
9. **旧版覆盖**：用官方签名 release 覆盖安装 → 图标/启动页更新，旧账号与设备数据仍在（本会话未改存储键）。

### 6. 下一会话需知

- 图标背景固定为 `#00677D`，不要再恢复 `values-v31` 的动态 `ic_launcher_background`；否则纸色前景在浅动态色上对比不足。
- 小尺寸图标是刻意的「水滴单形」；若改回整碗，先在 24dp 真机/模拟器通知栏核对可辨性。
- `export_logo.py` 是唯一导出入口；改 `bowl-drop.svg` 后重跑，再核对 `logo-512`、Android 矢量与 `assets/logo/logo-mark.png` 是否同步。
- 关于页徽章用 `StadiumBorder`（与底栏一致）；若产品改为 28dp 圆角方形，需要同时改底栏与徽章，不能只改一处。

## F8（阶段二）：许可证、归属与合规

### 1. 上游核对

| 项目 | 结果 |
|---|---|
| 上游 LICENSE（`pre-flutter:LICENSE`） | **MIT License**；`Copyright (c) 2026 nocookies111` |
| 上游 commit | `86566185aac1138e80c49ff0267d42a18f3452ec` |
| 上游 commit 日期 | 2026-10-22（v5.5.0 之后，`docs: thank PR contributors and simplify feature list`） |
| 上游 README | 非官方、与「慧生活798」服务方无隶属/合作/授权；致谢 QuickieExtended（MIT）与 miuix（Apache-2.0）；含「按现状提供」免责声明 |
| MIT 原文保留 | `LICENSE-MIT` 与 `pre-flutter:LICENSE` 逐字节一致（Git blob `aa96fbe9d93b9d22843e439449634f0e77041727`；`git diff` 空） |
| 旧声明问题 | 旧 `NOTICE` 里有一段误写成 GPL 的 WaterWidget 声明；F8 改为准确的 `NOTICE.md`（上游 MIT + 本项目 GPL），上游版权行与 MIT 全文未删改 |

### 2. 许可证结论（常规工程实践，不是法律意见）

- D13 已选 **选项 A**：复用/改写 FlClash（GPL-3.0）后，项目整体 **GPL-3.0**；主 `LICENSE` 为 GPL-3.0 全文。
- 上游代码继续适用 MIT；`LICENSE-MIT` 保留全文与 `Copyright (c) 2026 nocookies111`。两层授权并存，GPL-3.0 不替代上游 MIT。
- 按用户 2026-12-04 的决定，**不新增个人版权行**；如未来需要，可在 `NOTICE.md`/`LICENSE-MIT` 旁补充，不影响现有授权。
- 发布前建议由律师复核；本节只记录工程侧核对结果。

### 3. 第三方声明与应用内许可

- `NOTICE.md`：完整版权、上游 MIT、FlClash 来源、派生文件、权利方联系；`NOTICE` 保留为兼容入口。
- `THIRD_PARTY_NOTICES.md`：逐项列上游、FlClash、`material_3_expressive`（MIT，Paa Developments）、Dart pub 包、AndroidX/Kotlin/QuickieExtended/CameraX/ML Kit/Alipay SDK/JUnit 等许可类型。
- `docs/THIRD_PARTY_REUSE.md`：FlClash、PiliPlus（仅参考未复制）、InstallerX-Revived（仅参考未复制）、pub 包、`material_3_expressive` 的复用记录。
- 应用内：
  - 关于 →「开源许可」→ Flutter `LicensePage`，自动汇总 pub 包；
  - `LicenseRegistry` 额外登记 life-798、FlClash、material_3_expressive、QuickieExtended、Alipay SDK、AndroidX/Kotlin/CameraX、ML Kit、Flutter/Dart 与本项目；
  - 关于 →「许可与来源」→ `assets/legal/licenses.md` 项目级说明；
  - 许可证章节补全但**不提升同意版本**（仍 `2026-12-03-1`），避免仅因说明更新强制全体用户重新同意；文档更新日期 2026-12-04。
- 素材检查：当前 `flutter_app/assets/` 只有法律文本与 F6 原创 Logo；未打包服务方 Logo、服务方截图或第三方字体。`legacy/` 上游基线不参与默认构建。`docs/screenshots/` 是本应用截图，不含服务方商标素材。

### 4. R1 与联系

- README「与上游项目的关系」、关于页「1.0.0 · 基于 life-798（MIT）修改」、CHANGELOG 起点说明完整；`check_rename.sh` 通过。
- README 与关于页增加「问题与权利方联系」：只使用 GitHub Issues（`https://github.com/dayu-zhishui/dayu-zhishui/issues`，仓库占位，F9 校正），不公开个人邮箱；说明收到通知后会及时核实/处理，确认侵权素材先移除或替换。
- README 明确：构建需自备 `secrets.properties`（参考 `secrets.properties.example`）；仓库不提供真实值来源。

### 5. 秘密审计与发布风险

- `git ls-files` 无 `secrets.properties`、keystore/jks/p12；`git log --all -- secrets.properties` 与 keystore 历史为空。
- `git log --all -S 'SIGN_SALT' / 'API_GATEWAY'` 只命中构建配置键、`secrets.properties.example` 占位值与历史文档，**未发现真实盐值/API 地址**；未改写历史。
- **发布风险（只记录在 PROGRESS，不写用户文档）**：Release APK 的 `BuildConfig` 内嵌 API 地址与签名盐值，可被反编译提取；是否公开发布 APK 由用户决定，发布前应假设参数可被读取并评估轮换/分发策略。

### 6. 验证

| 命令/场景 | 结果 |
|---|---|
| `flutter analyze` | **No issues found!** |
| `flutter test` | **320 通过**（新增许可证页、许可与来源、联系入口） |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| `LICENSE-MIT` vs `pre-flutter:LICENSE` | **diff 为空**（字节一致） |
| API 37 模拟器 | 关于页显示「问题与权利方联系」「开源许可（第三方软件许可证）」「许可与来源」；Flutter 许可证页可打开并列出 pub 包/原生依赖；许可与来源页可打开，显示 GPL-3.0 / 上游 MIT / 第三方组件 |

截图：

![关于页（F8 联系与许可入口）](screenshots/f8-about.png)

![Flutter 许可证页](screenshots/f8-licenses.png)

![许可与来源](screenshots/f8-license-doc.png)

### 7. 你需要手动验证的清单（真机 / 法律）

1. **真机打开**：我的 → 关于 →「开源许可」→ 许可证页可滚动、可返回；「许可与来源」→ 文档可滚动、版本与日期正确。
2. **权利方联系**：点击「问题与权利方联系」→ 系统浏览器打开 Issues；确认仓库地址在 F9 后为真实地址（当前占位）。
3. **旧版覆盖**：用官方签名 release 覆盖安装 → 关于页、许可证页和数据均正常；`LICENSE-MIT`/`NOTICE.md` 随仓库分发。
4. **法律复核**：由你或律师确认 GPL-3.0 + 上游 MIT + 第三方声明的最终文本；本会话不是法律意见。
5. **发布决策**：是否公开发布 APK、是否轮换内嵌签名参数，由你根据 §5 的风险决定。
6. **素材**：如未来加入服务方截图/Logo/字体，先确认授权并登记 `THIRD_PARTY_NOTICES.md`。

### 8. 下一会话需知

- F9 发布前把 GitHub 仓库占位地址替换为真实地址（README、关于页、NOTICE/THIRD_PARTY_NOTICES、第三方许可页注释）。
- `LICENSE-MIT` 与 `NOTICE.md` 是 F8 的合规基线；不要再把 `NOTICE` 改回单一 GPL 声明，也不要在 `NOTICE.md` 中删除上游版权行。
- `THIRD_PARTY_NOTICES.md` 与 `LicenseRegistry` 需要同步更新；新增原生依赖时先在 `build.gradle.kts` 查许可证，再登记并加入 `third_party_licenses.dart`。
- 许可证说明更新未提升 `kLegalVersion`；如未来改变用户权利义务，才需要提升并接受一次重新同意。
- 发布 APK 前再次确认 `secrets.properties` 未被跟踪、CI 只使用 Secrets，并评估反编译提取风险。

## P1（阶段二）：图标留白、移除赞助入口、发布包清洁度

> 分支 `feature/v2-polish`；tag `p1-done`。未改 Kotlin CORE；P1 只动图标源/导出工具、关于页与文案、隐私事实/说明、文档。

### 1. 图标留白（A）

- 唯一尺寸源改为 `docs/logo/explorations/bowl-drop.svg` 的 `data-icon-mark-size="50"`；`export_logo.py` 读取它生成前景/单色层，不再写死 66dp。未手改生成的 XML。
- 实测（`flutter_app/tool/check_icon_padding.py`，渲染像素后量外接矩形）：
  - 前景：**50.00 × 48.80dp**，中心 (54.00, 54.00)dp，最大半径 25.97dp（≤33dp 安全圆）。
  - 单色：同上。
  - 启动页（有底色，240dp 画布/160dp 圆）：图形 111.11dp = **69.44%**；无底色（288/192）同样 69.44%。
- 预览：`docs/logo/preview.png` 已改为最终图形的圆形/圆角方形/水滴形 × 浅色/深色/单色；由 `docs/logo/tools/build_preview.py` 生成。
- Android 12+ 启动页仍复用 `@drawable/ic_launcher_foreground` + `windowSplashScreenIconBackgroundColor`（有底色规格）。

### 2. 移除赞助入口（B）

- 删除：关于页「支持开发者」`ListItem`、`_openSupport()`、`MeStrings.aboutSupport/aboutSupportValue/aboutSupportUrl`；隐私说明与 `docs/privacy-facts.md` 的「支持开发者 / 爱发电」条目；`UI_SPEC`、`bridge-coverage`、`parity-report` 的当前描述。
- 仓库原本没有 `.github/FUNDING.yml`、二维码/海报资源与 pubspec 资源声明，无需删除；README 无赞助按钮/徽章。
- 保留：README「与上游项目的关系」、关于页「上游项目 / 1.0.0 · 基于 life-798（MIT）修改」与上游仓库链接。
- 全仓剩余命中只在 `legacy/`（上游基线，刻意不改）与历史决策记录（D61 等，已标注 P1 移除）。

### 3. 发布包清洁度（C）

- 组件画廊仅 `about_page.dart` 的 `if (kDebugMode)` 分支引用；`features/debug/gallery/**` 只有该分支可达，未发现其它 Playground/调试页。
- 本机 release 构建（无签名环境变量时临时用 `%USERPROFILE%\.android\debug.keystore` 作为四件套，仅本次 shell；未改仓库签名配置）：`flutter build apk --release --target-platform android-arm64` → 28.7 MB。
- 解出 `lib/arm64-v8a/libapp.so` 后按 ASCII/UTF-8/UTF-16LE 三种编码检索：`M3Gallery`、`M3GalleryPage`、`组件画廊`、`M3 组件画廊`、`BridgePlayground`、`Bridge Playground`、`Playground`、`调试入口`、`GalleryStrings`、`features/debug/gallery` **全部 0 命中**。
- release Manifest：`package=com.dayu.zhishui`、`versionCode=1`、`versionName=1.0.0`、minSdk 33、targetSdk 35；无 `debuggable`/`testOnly`；权限仍为原有 9 项 + `POST_PROMOTED_NOTIFICATIONS`（F5 已登记）+ SDK 自动合并的网络状态权限，无新增。

### 4. 验证（本机实测，2026-12-04）

| 命令 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **320 通过** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（96 tasks） |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `flutter build apk --release --target-platform android-arm64`（临时 debug 签名） | **成功**（28.7 MB） |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE） |
| `bash flutter_app/tool/check_core_vs_tag.sh` | **OK**（3 个基线文件） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| `python flutter_app/tool/check_icon_padding.py` | **OK**（数值见上） |
| 密钥检查 | `git check-ignore -v secrets.properties` 有输出；历史为空 |

## P2（阶段二）：第三方项目提及清理（受限执行）

> 分支 `feature/v2-polish`；tag `p2-done`。**未改任何可执行代码**，只改注释、文档与新增检查脚本。
> P2 第 1 步触发停止条件：存在明确声明的 GPL-3.0 派生源码；按用户 2026-12-04 的决定（选项 A）保留 GPL-3.0 与必要署名，只清理非必要提及。

### 1. 判定（只读）

| 证据 | 内容 |
|---|---|
| `docs/THIRD_PARTY_REUSE.md:10-19` | 上游项目 GPL-3.0，关系为「复用/改写」，派生文件 `lib/theme/*`、`lib/widgets/*` |
| `NOTICE.md:6-8,31-65` | 项目因复用该 GPL 代码整体按 GPL-3.0；`:44-63` 列出 16 个派生文件 |
| `docs/PROGRESS.md:62`（D13） | 许可证选项 [A]：复用/改写组件，`LICENSE` 改 GPL-3.0，新增 `NOTICE` |
| `LICENSE:1-2` | GPL-3.0 全文 |
| 代码头 | `app_tokens.dart:1-3`、`app_color_scheme.dart:2`、`info_header.dart:1-2` 有 “Portions derived … See NOTICE” |

> 声明与代码不完全一致：`NOTICE.md` 列 16 个派生文件，实际只有 3 个文件头有明确的 “Portions derived” 行；本次未擅自补/删声明。

### 2. 已清理的非必要提及

- `AGENTS.md` §1 背景、§7 状态管理、§D 第三方复用示例：改为中性说法，不再指名具体项目。
- `flutter_app/lib/theme/theme_controller.dart`、`lib/app/app_routes.dart`、`lib/main.dart` 的注释：去掉对照性提及，只保留功能描述。
- `docs/UI_SPEC.md` 的边距来源：改为「设计规范实测值」。
- 未改任何可执行代码、类名、方法名、变量名或行为。

### 3. 保留的必要声明（GPL-3.0 合规）

- `LICENSE`、`NOTICE.md`、`THIRD_PARTY_NOTICES.md`、`README.md`（致谢/许可段）、`CHANGELOG.md`。
- `docs/THIRD_PARTY_REUSE.md`、`docs/PROGRESS.md`（历史决策，不改写历史）、`docs/design-spec.md`（派生设计值出处）。
- 3 个派生源码文件头、`third_party_licenses.dart`、`assets/legal/licenses.md`、`assets/legal/disclaimer.md`。
- `docs/rename-allowed.txt`（改名检查的历史豁免说明）。

### 4. 检查脚本

- 新增 `flutter_app/tool/check_forbidden_terms.sh`：用字符串片段拼接搜索词，`git grep` 不区分大小写扫描已跟踪文件；命中即失败。
- 新增 `docs/forbidden-terms-allowed.txt`：14 个必要声明文件逐项写理由；脚本对每个豁免文件做 `:(exclude)`，并单独统计豁免命中数。
- 已加入 `AGENTS.md` §6 验证命令。

### 5. 历史命中数（只读，不改历史）

| 命令 | 结果 |
|---|---|
| `git log --all -i --grep="flclash" --oneline \| wc -l` | **1** |
| `git log --all -S"FlClash" --oneline \| wc -l` | **12** |
| `git tag \| grep -i flclash` | **0** |

### 6. 验证（本机实测，2026-12-04）

| 命令 | 结果 |
|---|---|
| `bash flutter_app/tool/check_forbidden_terms.sh` | **OK**（豁免外 0 命中；必要声明 69 行） |
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **320 通过** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL** |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| 密钥检查 | 忽略规则有输出；历史为空 |

## F9（阶段二）：更新迁移到我的仓库

> 分支 `feature/v2-polish`；tag `f9-done`。**唯一改写的 CORE 文件是 `AppUpdates.kt`**（已登记 `docs/core-change-allowlist.md`，`check_core_unchanged.sh` 与 `tool/core-baseline-f9/` 逐字节比较）。`AppUpdateViewModel.kt` 只存在于 `legacy/`，Flutter 工程没有该文件。
> 经用户 2026-12-04 批准，新增 `REQUEST_INSTALL_PACKAGES` 权限与非导出 `FileProvider`；无新增依赖。

### 1. 只读分析与查证

- 现有链路：`AppUpdates.kt`（GitHub latest API + 官网 HEAD 回退，资产名 `DayuZhishui-<tag>-release.apk`）→ `bridge/UpdateApiImpl.kt`（策略/检查/事件）→ `watchUpdateStatus` → `update_controller.dart`/`update_page.dart`（仅打开浏览器）。
- 现有单测：`AppUpdatesTest.kt`（版本比较、预发布/资产、自动检查、限流回退）。F9 改为新 API 并保留版本/资产/自动检查断言。
- GitHub API：`GET https://api.github.com/repos/xingyiliu615/dayu-tames-the-floods/releases/latest`（当前仓库无 Release → 404）；未认证限流约 60 次/小时；Release 对象含 `tag_name/prerelease/draft/body/assets[]`（`browser_download_url`）。
- Gitee API：`GET https://gitee.com/api/v5/repos/liu-xingyi-starrr/dayu-tames-the-floods/releases/latest`（当前无 Release → 404）；GitHub 风格 JSON，未认证限流约 60 次/小时（[Gitee API](https://gitee.com/api/v5)、[限流说明](https://apis.io/rate-limits/gitee/gitee-rate-limits/)）。
- 资产域：GitHub 为 `github.com` / `api.github.com` / `objects.githubusercontent.com` / `release-assets.githubusercontent.com` / `github-releases.githubusercontent.com`；Gitee 为 `gitee.com` / `api.gitee.com`，附件重定向到 `foruda.gitee.com`（[Gitee 附件示例](https://foruda.gitee.com/)）。
- 官方安装要求：targetSdk ≥ 26 调 `ACTION_INSTALL_PACKAGE` 需 `REQUEST_INSTALL_PACKAGES`；共享缓存 APK 需 `FileProvider`（[Google Play 权限说明](https://support.google.com/googleplay/android-developer/answer/16558241)、[FileProvider](https://developer.android.com/reference/androidx/core/content/FileProvider)）。

### 2. 实现

| 需求 | 落点 |
|---|---|
| 更新源 自动/GitHub/Gitee | `UpdateSource`；设置页单选；`readUpdateSource/setUpdateSource` |
| 自动 = 两源各约 8 秒、取高版本 | `AppUpdateClient.fetch` + `UpdateApiImpl.fetchBest`；`UPDATE_TIMEOUT_MS=8_000` |
| 语义化版本、忽略 v、预发布不提示 | `compareVersions/parseSemver`；`AppRelease.isNewerThan` |
| 自动检查最多 24h、前台/联网、可关 | `AutoUpdateCheck.isDue` 的 24h 下限；`NetworkCapabilities` 检查；`AppGate` 保证同意前不构建外壳；`AppShell` 启动/回前台触发 |
| ETag 缓存 | `app_updates.etag_<source>` + `json_<source>`；304 复用缓存 |
| 固定资产名 | `DayuZhishui-<version>-arm64-v8a.apk` + `.sha256`；`UPDATE_APK_SLUG/SUFFIX` |
| HTTPS + 主机白名单 + 每次重定向校验 | `isAllowedUpdateHost`；`UpdateDownloader.openFollowingRedirects` |
| SHA-256 | 同 Release `.sha256`；`verifySha256/parseSha256File`；不一致删除 |
| APK 身份 | `PackageManager` 解析；包名/版本码/签名证书 SHA-256；`verifyApkIdentity` |
| 系统安装器 | `FileProvider` + `ACTION_VIEW(application/vnd.android.package-archive)`；`canRequestPackageInstalls` 引导 |
| 进度/取消/重试/缓存清理 | `UpdateDownloadBus` + `watchUpdateDownload`；`WavyProgressIndicator`；取消标志；`updates/` 7 天清理 |
| 更新说明纯文本 | 继续用 `Text` 渲染，不解析链接、不执行内联链接 |
| 最少请求信息 | 仅 `User-Agent: DayuZhishui/<版本>`、`Accept`、ETag；无设备标识/账号 |

### 3. 变更文件

- CORE：`flutter_app/android/.../AppUpdates.kt`（全文；已登记 allowlist）。
- bridge：`bridge/UpdateApiImpl.kt`、`bridge/EventStreams.kt`、新增 `bridge/UpdateDownloader.kt`、Pigeon 生成文件。
- Android：`AndroidManifest.xml`（权限 + 非导出 FileProvider）、`res/xml/file_paths.xml`、`app/build.gradle.kts`（BuildConfig 仓库地址）。
- Dart：`update_repository.dart`、`update_controller.dart`、`update_page.dart`、`strings_me.dart`、`app_shell.dart`、`feature_flags.dart`、`fake_data.dart`、Pigeon 生成文件；关于页/法律文本/README 链接。
- 测试：新增 `UpdateSecurityTest.kt`（表驱动 4 个纯函数）；更新 `AppUpdatesTest.kt`（新 API）、`me_page_test.dart`（恢复入口）、`update_controller_test.dart`/`network_spy.dart`（构造参数与委托）。

### 4. 验证（本机实测，2026-12-04）

| 命令 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **320 通过** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（202 用例，含新增 4 个纯函数表驱动用例） |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `flutter build apk --release --target-platform android-arm64`（临时 debug 签名） | **成功**（28.8 MB） |
| release Manifest | `REQUEST_INSTALL_PACKAGES` 存在；`FileProvider` `exported=false`、`authorities=com.dayu.zhishui.fileprovider`；无 `debuggable/testOnly` |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE；AppUpdates 与 F9 基线一致） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| `bash flutter_app/tool/check_forbidden_terms.sh` | **OK**（豁免外 0 命中） |
| 密钥检查 | 忽略规则有输出；历史为空 |

### 5. 你需要手动验证的清单（真机）

1. 在 GitHub/Gitee 各创建一个测试 Release（资产名严格按 F10 命名 + `.sha256`），设置里分别选 GitHub、Gitee、自动 → 检查更新；自动模式两源都有时应取较高版本。
2. 断网/限流 → 显示可重试错误；自动检查失败不弹错误框。
3. 下载中 → 波浪进度、取消有效；取消后重试可重新下载。
4. 篡改 `.sha256` 或换一个签名/包名的 APK → 下载后应删除并提示，不进入安装器。
5. 正常 APK → 首次「安装更新」跳到系统「安装未知应用」设置；授权后回到应用再点安装 → 系统安装器确认，覆盖安装成功、数据保留。
6. 杀进程重开 → 下载缓存最多保留 7 天；已安装的文件不应阻止再次更新。
7. 自动检查：连续杀进程重开多次 → 24 小时内不会重复请求（可抓包/看服务端日志）。

### 6. 下一会话需知

- 更新资产命名必须与 F10 一致：`DayuZhishui-<version>-arm64-v8a.apk` + 同名 `.sha256`；Gitee Release 的附件名也必须一致。
- 换仓库只改 `app/build.gradle.kts` 的两个 BuildConfig 字段；不要散落到 Dart/README/脚本。
- `AppUpdates.kt` 改动后必须刷新 `tool/core-baseline-f9/AppUpdates.kt`，否则 `check_core_unchanged.sh` 会失败。
- 安装权限是特殊权限：用户拒绝时 `canRequestPackageInstalls()` 为 false，应用只跳设置页，不静默安装。

## F10（阶段二）：发布流水线（只写不跑）

> 分支 `feature/v2-polish`；tag `f10-done`。**没有生成 keystore、没有设置 Secrets、没有 push/打远程 tag/建 Release、没有改写历史。**
> 本地只执行了 `flutter analyze` 与一次 release 构建（可构建性验证）；workflow 未运行。

### 1. 命名规则（F9 与 CI 共用）

| 产物 | 规则 | 示例 |
|---|---|---|
| APK | `<ASCII slug>-<version>-arm64-v8a.apk` | `DayuZhishui-1.0.0-arm64-v8a.apk` |
| 校验文件 | `<APK 文件名>.sha256`，内容 `sha256  APK 文件名` | `DayuZhishui-1.0.0-arm64-v8a.apk.sha256` |

`slug=DayuZhishui` 与 R1 改名后的 Gradle 产物名、原 workflow 产物名一致；`version` 不带 `v`，tag 仍为 `v1.0.0`。

### 2. 签名（只给命令，不执行）

```bash
keytool -genkeypair -v -keystore ~/dayu-release.jks \
  -alias dayu-release -keyalg RSA -keysize 4096 -validity 10000 \
  -dname "CN=DayuZhishui, O=DayuZhishui, C=CN"
base64 -w0 ~/dayu-release.jks > ~/dayu-release.jks.base64
```

- 立即离线备份 keystore 与密码两份；丢失后无法给已安装用户发布可覆盖升级的版本。
- 第一次正式发布必须用**最终**密钥；此前 debug/测试密钥安装的版本无法覆盖，需要先卸载（会丢本机数据）。
- 仓库只保留读取环境变量的 Gradle 签名配置；不提交 keystore、base64、密码。
- CI 用 `EXPECTED_RELEASE_CERT_SHA256` 校验产物证书。

### 3. GitHub Actions（改自上游 workflow）

- PR `validate`：示例 `secrets.properties`，`flutter analyze/test`、Kotlin CORE 测试、debug 构建；不使用真实参数。
- `v*` 标签 `release`：注入 5 个业务 Secrets 与签名材料，构建 arm64 release，生成 `.sha256`，创建 Release 并同时上传 APK 与 `.sha256`；同名 Release 已存在时保持其附件不变。
- 所有第三方 Action 固定到 commit SHA：checkout `11d5960…`、setup-java `cf277c6…`、setup-android `9fc6c4e…`、setup-gradle `ed40850…`、flutter-action `1a44944…`、upload-artifact `ea165f8…`。
- `permissions` 保持最小：PR `contents: read`，release `contents: write`；无 `set -x`，不 echo secret。
- 需要手动添加的 Secrets：`API_GATEWAY`、`SIGN_SALT`、`APP_SIGN_SALT`、`MINI_SIGN_SALT`、`API_CID`、`ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`、`EXPECTED_RELEASE_CERT_SHA256`。值不用发给我。

### 4. Gitee（查证与方案）

- 能力：Gitee API v5 支持 Release 的创建/查询与 `POST /repos/{owner}/{repo}/releases/{id}/attach_files`；匿名 API 约 60 次/小时；免费账号单个 Release 附件常见上限 100 MB、单仓库附件合计 1 GB（以当前配额页为准）；仓库镜像管理可做 GitHub→Gitee 单向同步（[API](https://gitee.com/api/v5)、[镜像说明](https://help.gitee.com/repository/settings/sync-between-gitee-github)）。
- 方案：GitHub 为主仓库；代码用 Gitee 镜像或手动 `git push gitee` 单向同步；Release 用 `tool/publish_gitee_release.sh` 上传同一份 APK 与 `.sha256`。令牌只从 `GITEE_TOKEN` 读取，不写入仓库；支持 `--dry-run`，已用真实 release APK 验证 dry-run 输出与校验文件格式。
- 不在 CI 中保存 Gitee 令牌；由维护者本机执行上传。

### 5. 文档与清单

- `README.md`：简介、功能、构建（自备 `secrets.properties`）、更新来源与校验方式、免责声明、许可证与致谢、联系方式、签名/Secrets/Gitee 命令。
- `SECURITY.md`：漏洞与权利方联系渠道；明确不要粘贴 token、手机号、设备编号、keystore。
- `.github/ISSUE_TEMPLATE/bug_report.yml`：首屏警告 + 必填脱敏确认。
- `docs/RELEASE_CHECKLIST.md`：15 条手动勾选（全新安装/须知/跳过登录/登录、设备启停、钱包不真实支付、积分任务默认关闭与保护、扫码、更新检查、主题、小部件与磁贴、关于页许可、卡顿主观检查等）。

### 6. 建议不进入公开仓库的内部文件

`AGENTS.md`、`docs/PROGRESS.md`、`docs/core-vs-ui.md`、`docs/bridge-inventory.md`、`docs/bridge-coverage.md`、`docs/parity-report.md`、`docs/privacy-facts.md`、`docs/core-change-allowlist.md`、`docs/THIRD_PARTY_REUSE.md`、`docs/design-spec.md`、`legacy/`、`flutter_app/tool/core-baseline-*/`、`secrets.properties`。发布前由你决定是否保留。

### 7. 历史处理选项（等你决定，不动历史）

| 选项 | 做法 | 利 | 弊 |
|---|---|---|---|
| A. 保留历史 | 直接公开当前仓库 | 审计链完整、GPL 来源清楚 | 含上游/改名/内部文档历史；体积大；需确认历史无 secrets |
| B. 全新历史发布 | 新建 orphan 分支或新仓库，只提交当前树 | 干净、体积小、无历史泄露 | 丢失与上游 commit 的关联与逐会话审计；GPL 声明仍需保留 |
| C. 清洗历史 | `git filter-repo` 删除内部文件/敏感路径后 force-push | 保留大部分提交 | 所有 SHA/tag 改变，协作与已有克隆需重来；必须备份 |

> 三个选项都**未执行**。当前 `git log` 与 tag 不变。

### 8. 验证（本机实测，2026-12-04）

| 命令/检查 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter build apk --release --target-platform android-arm64`（临时 debug 签名，仅验证可构建） | **成功**（28.8 MB） |
| `bash tool/publish_gitee_release.sh --tag v1.0.0 --apk <temp>/DayuZhishui-1.0.0-arm64-v8a.apk --dry-run` | **通过**（打印 release/asset/checksum 计划，未联网、未读令牌） |
| GitHub Actions workflow | 只做静态审阅；未推送、未运行 |

## P4（阶段二）：1.0.1 发布前修复（登录状态、钱包缺 data、积分空态、发布）

> 只改 bridge（`AccountApiImpl`/`ScoreApiImpl`/`WalletApiImpl`）与 Dart UI/测试；**未改 CORE**。分支 `feature/v2-polish`，tag `v1.0.1`。

- 积分结论（实机证据）：无 1,5 凭据的账号任务日志为「App任务读取失败，跳过该平台: 用户不存在积分信息」——服务端没有该账号的积分档案；1,5 登录返回「请升级最新 app」。因此「验证积分功能」不可能成功，P3''/P3' 整段已回退，核心与 1.0.0 一致。
- 积分空态：`ScoreApiImpl` 在 mission 成功但无 `accScoreRsp` 时给 `ready=false` + 「该账号暂无积分信息」；`WalletApiImpl.loadAvailableScore` 把服务端「不存在积分」映射为同一中性文案。
- 钱包容错：`loadWallets` 遇到 `code=0` 且无 `data` 返回空列表（UI 空态）；`dashboardSummary` 同情况按 0 余额处理，不再提示「钱包刷新失败」。
- 登录状态闪烁：`MeController.refresh()` 不再触发状态探测（仅首次加载、登录/切换/删除后、手动「检查登录状态」探测）；自动探测按账号去重；`AccountApiImpl` 只在 `json != null` 且状态确实变化时 `record`；Dart 新增「检测失败」状态，只有服务端 `-99` 才显示「已失效」。
- 版本：`1.0.1`（versionCode 2，pubspec 与 build.gradle 同步）。
- 验证：flutter analyze 0；flutter test 325 通过；Kotlin testDebugUnitTest BUILD SUCCESSFUL；debug APK 成功；check_core_unchanged / check_core_vs_tag / check_forbidden_terms / check_rename / check_icon_padding / 密钥检查通过。
- 发布：commit + tag `v1.0.1` 推送 GitHub（Actions 构建签名 APK 并建 Release）；Gitee 用 `tool/publish_gitee_release.sh` 上传同一资产（需 `GITEE_TOKEN`）。

## P11（阶段二）：设备停止、设备名与积分档案修复

> 用户明确授权本会话修改 CORE、写服务端并用两个真实账号做只读/可逆测试。分支 `feature/v2-polish`，tag `p11-done`。所有 token/手机号均未写入仓库；测试用的模拟器账号数据已 `pm clear`，临时文件已删除。

### 1. 两个账号的只读 A/B 证据（2026-12-04）

| 探测 | 账号 A（积分可用） | 账号 B（积分不可用） |
|---|---|---|
| `/acc/view-info` | `useScore=1` | **无 `useScore`**；`arrear` 为 0 |
| `mission-lst`（1,1 / 1,5） | 5 个任务 + `dailyRSP` + **`accScoreRsp`** | 5 个任务 + `dailyRSP`，**无 `accScoreRsp`** |
| `acc-score`（1,1 / 3.1.9、1,5 / 2.0.83、1,5 / 2.0.178） | code 0，积分可读 | **code 1，`用户不存在积分信息`** |
| `score-lst`（1,1 / 1,5） | code 0，20 条 | code 0，无 data |
| `master.favos` | 4 台，均有 `name` | 5 台，均有 `name`；`account` 无 `useScore` |
| 账单详情 `dev.name` | 非空 | 非空；账单**列表**的 `dev.name` 为空 |

结论：**B 是账号侧未开通积分（`useScore` 缺失、acc-score 明确返回不存在档案），不是客户端 1,1/1,5 通道或 VersionCode 问题**；A 用同一套客户端请求可读，作为控制组。1,5 登录不是解药（B 在 1,5 头下也失败），P4 的判断成立，P3' 的 1,5 尝试不再继续。

### 2. 服务端可逆验证（已恢复原状）

用 B 的 appToken 对账单详情里的设备（`dev.id` 末 4 位 0883）执行 `/dev/favo?remove=false`：code 0；随后 `/ui/app/master` 的 `favos` 出现该设备且 `name` 非空；再执行 `remove=true` 后设备从 `favos` 消失。证明「加入官方收藏 → 拿到官方设备名」可用，测试后已恢复。

### 3. 实现（详见 D125-D130）

- **设备名**：`DeviceApi.addDevice` 成功后调用 `/dev/favo?remove=false` 并 `syncFavoriteDevices`（A1）；`syncFavoriteDevices` 对缺名设备从最近账单**详情**的 `dev.name` 回填（A2，账单列表通常无 name）；`DeviceInfo.alias` 区分别名与显示名，撤销删除只恢复真别名（A5）。
- **停止状态**：`DeviceStopResult` 区分停止成功/无会话/服务端拒绝/网络/登录失效（B2）；新增 `forceEndMonitoring()` 复用 `WaterService.ACTION_STOP_MONITORING`（B1）；`DeviceControlState.accountId` 让 Dart 只展示当前账号的会话，并提示另一账号接水中（B4）；接水中禁止删除账号（B5）；启动遇到 `ALREADY_RUNNING` 提供「结束并重试」。
- **积分**：概览与首页改用 `/acc/score/acc-score`，mission 只作任务进度（C2）；任务页/启动前读取 `useScore`，未开通账号被排除并显示原因（C3）；`scoreLst` 支持按 token 通道请求（C5）；账号卡显示历史 1,5 凭据并可清除（C6）。
- **CORE**：`IlifeApi.serverNowMillis()` + `scoreLstWithToken` 的 `useApp` 重载；`WaterService` 用服务端时间计算账单起点、按通道读积分明细、强制结束在 STARTING 阶段也释放 reservation。两个文件与 `tool/core-baseline-p11/` 逐字节比较，已登记 `docs/core-change-allowlist.md`。

### 4. 验证（本机实测，2026-12-04）

- `flutter analyze` 0 issue；`flutter test` **329 通过**；Kotlin `testDebugUnitTest` BUILD SUCCESSFUL；`flutter build apk --debug --target-platform android-arm64` 成功。
- `check_core_unchanged.sh` OK（34 个 CORE；P11 的 2 个文件与 P11 基线一致）；`check_core_vs_tag.sh` OK；`check_rename.sh` OK；`check_forbidden_terms.sh` OK；`check_icon_padding.py` OK；secrets 忽略/历史检查通过。
- 模拟器（API 35）端到端：注入 B 后首页设备 `868020042840883` 从无名称显示为官方名「单身公寓四层东侧凉水」；任务页显示「1 个账号未开通积分，当前不可运行」且按钮禁用；注入 A 后首页显示积分与额度、设备名正常。测试后已 `pm clear` 并删除临时文件/截图。

### 5. 未完成 / 风险

- **C4 历史 1,5 token 导入**：涉及敏感凭据与额外 UI，按用户要求单独审批；本次未做。
- **A3 二维码名称解析**：现有测试只证明二维码含设备 ID，未证明含 `name`；未做猜测性解析，A1/A2 已覆盖名称来源。
- **B3 查询模式自动释放**：未改 CORE 的 10 分钟窗口；用 B1 的「结束监测」和「结束并重试」兜底。
- **B6 `cata` 兼容**：未放宽 `cata=6` 判定，只改用服务端时间；若某校区账单不是 6，仍会漏单，需真实账单字段后再决定。
- **自动任务**：`AutoTasks`/`TaskForegroundService` 直接启动，绕过 C3 的任务页前置检查；未开通积分的账号仍会尝试并记录失败日志。要彻底拦截需再改 CORE（`TaskForegroundService` 预检）。
- **真机 `/dev/start`、`/dev/end`**：涉及出水和可能费用，未执行；B1/B2/B4/B5 只在单测/模拟器/假数据覆盖。需用户单独批准后做一次短接水测试。
- 两个真实 token 已在会话中出现；已建议用户重新登录换新 token。项目/仓库中没有 token/手机号。

### 6. 你需要手动验证的清单（真机）

1. **B 开通积分**：用 B 手机号打开官方 App/小程序 → 积分/签到 → 找「使用积分/开通积分」并启用；回本应用下拉刷新，首页应显示积分，任务页应可运行。
2. **A 控制组**：登录 A 后首页额度卡应显示「钱包 + 积分」，任务页可运行；与 B 对比。
3. **设备名**：扫码/手动添加后返回首页；若设备已有账单，下拉刷新或打开一次消费记录后，设备名应变为官方名；若没有账单，等首次接水后再看。若仍显示「设备 xxxx」，在设备菜单改别名可临时覆盖。
4. **物理停止同步**：启动接水 → 在设备上按停止 → 手机应在下一轮轮询（约 10–20 秒）结束运行态；若一直运行中，点「停止」失败后选「结束监测」，确认文案后应清除，并可再次启动。
5. **停止后立即启动**：若提示「已有接水会话」，点「结束并重试」，确认后应能启动。
6. **双账号**：A 接水时切到 B，B 首页不应把 A 的会话显示为运行中，应提示「另一个账号正在接水」；切回 A 应恢复。
7. **接水中删除账号**：应提示「请先停止接水，再删除账号」。
8. **历史 1,5 凭据**：有旧凭据的账号应显示提示；清除后任务应改用 appToken，登录状态/设备/钱包不受影响。

### 7. P11.1 积分开通引导（2026-12-04 追加）

- **in-app 代签到可行（已实测）**：最初用本机时钟计算 30 秒时间桶，A/B 直接请求 `/acc/score/score-send` 均返回 `code=-1 验签失败`；改用 HTTP `Date` 得到的服务端时间桶后，B 的签到返回 `code=0`，随后 `acc-score` 返回 `code=0`、`valid=5/total=5`（B 的积分档案被创建）。说明 App 内一键签到可行，关键是用户点击前先发一次 1,1/3.1.9 请求让 `IlifeApi` 校准服务端时间偏移，再用 `Signer.signApp` 签名；已实现 `ScoreApi.activatePoints()`。
- **已实现引导**：`DashboardSummary` 新增 `pointsKnown/pointsEnabled`（来自 acc-score 的明确响应；网络失败不算“未开通”）；`ScoreApi.activatePoints()` 复用 `DailySignInPlanner` + `IlifeApi.scoreSendSignIn`，成功后轮询 acc-score 最多 5 秒；`ScoreApi.openOfficialApp()` 尝试官方包 `com.cloudora.android` / `com.hnkzy.smartLife`，未安装时打开应用商店搜索；Manifest 只加两个 `<package>` 可见性声明，未新增权限/导出组件。
- **UX**：首页对 `pointsKnown && !pointsEnabled` 显示常驻卡片「积分功能尚未开通」；首次自动弹出底部引导，提供「一键开启积分（自动签到） / 去官方应用完成签到 / 我已签到，重新检测 / 稍后再说」。一键开启成功提示「积分功能已开启」并刷新；失败弹「自动开启失败」并可直接去官方；「我已签到」重检成功提示、仍失败则弹「重新登录当前账号」，可直接进入登录页（不预填完整手机号）。每个账号 7 天内最多自动弹一次，卡片始终可重新打开；键为 `flutter.points.prompt.<accountId>`。
- **新用户**：登录后首页首次拿到 `pointsKnown && !pointsEnabled` 即自动弹出；未登录不弹。
- 验证：`flutter test` **334 通过**（新增积分引导卡片/自动弹窗、一键开启、提示节流单测）；`flutter analyze` 0；Kotlin 单测成功；debug APK 成功。模拟器无官方应用，跳转分支未在真机验证。

### 8. P11.2 UI 层级与 1.1.0 发布（2026-12-04）

- 卡片默认 `surfaceContainerHigh`、底栏 `surfaceContainer` + `outlineVariant` 描边、页面 `surface`；`HomeQuotaCard` 已是 High，统一后卡片层级一致。见 D133 与 `docs/design-spec.md`。
- 版本：`1.1.0` / versionCode 3；README/CHANGELOG 同步。正式 APK 用 `C:\Users\xingy\dayu-release\dayu-release.jks`（alias `dayu-release`）签名，文件放在仓库外的 `C:\Users\xingy\dayu-release\`，不提交 keystore/密码。
- 验证：analyze 0；flutter test 334；Kotlin 单测成功；release APK 构建/签名/版本/包名/ABI 校验；详见交付说明。

## P12（阶段二）：实时更新/动态岛、物理停止同步、结算金额与每日积分

> 用户明确授权本会话修改 CORE/通知层（`WaterService.java`、`WaterConsumptionParser.kt`、`AppNotifications.java`、`TaskForegroundService.kt`、`TaskNotificationTextFormatter.kt`、`TaskMissionPlanner.kt`），并同意“今日积分 = 任务列表 score×limit + 当日签到分”的口径。分支 `feature/v2-polish`，tag `p12-done`。未新增权限/导出组件/网络域名。

### 1. 根因（代码证据）

1. **物理停止后长期“接水中”**：`WaterService` 只在启动后按固定间隔轮询；账单候选 `candidateIds` 用服务端时间窗 + `cata=6` 过滤。服务端 `Date` 偏移、账单 `utime` 落在起点前、或校区账单 `cata` 不是 6 时，本次账单会被永久过滤。待结算 `status=2` 账单没有用于展示，页面只能一直停在运行态。
2. **手动停止后的积分/账单漏查**：`pollScoreConsumption` 在 `manualStopRequested` 时直接跳过，只有 appToken、没有 billToken 的账号在手动停止后永远不查积分流水。
3. **动态岛内容异常**：任务短芯片取的是“账号序号/账号数”，单账号永远是 `1/1`；运行中强制 `ProgressStyle` 不确定进度，显示一条无意义白线；接水没有结算态，金额只在移除前台服务后另发普通结果通知，动态岛看不到。
4. **结算金额不出现**：`finishConsumption` 先 `stopForeground(REMOVE)` 再发结果通知；实时更新在金额到达前就被移除。任务完成也只发普通通知，没有“任务结束岛”。
5. **今日积分没有完成态**：`TaskUiStateFactory.canRun` 只判断“有可运行账号”，不判断今日是否已领完；任务全部完成后按钮仍可点，服务再次启动、发现 0 个任务、0 积分，造成“看似可点但不再涨分”。
6. **积分不自动更新**：任务通知只在 `TaskRunRepository.state` 变化时刷新，服务没有维护“当前项/今日积分”进度；短芯片也没有积分信息。

### 2. 实现

- **停止同步**：`WaterService` 首次轮询 4 秒，前 90 秒每 4 秒，之后 10 秒；待结算账单（`status=2`）出现即切“设备已停止 · 结算中”并清运行态；手动停止后 8 次 2 秒快速轮询；基线读取成功时账单/积分候选不再用时间窗（`since=0`），失败时只保留 60 秒容差；设备 ID 明确匹配时接受非 6 的 `cata`；手动停止后仍查积分流水。
- **结算金额**：新增 `WaterNotificationStage.QUERYING` 文案与 `waterSettled`；`finishConsumption` 把同一前台通知改成“接水完成 / 本次消费 ¥x.xx”，保持置顶 20 秒后移除；金额来自 `WaterConsumption.moneyText`（账单 `payment + promo.type=4 discount` 或积分 `spend`），不再发“金额待结算”到超时。
- **任务岛**：`TaskNotificationProgress` 携带已完成项/总项数、今日已领取/总分、当前轮次、累计积分；`TaskNotificationTextFormatter` 芯片改为 `12/30`、`3/10` 或 `+5分`（≤6 字符），去掉账号序号 `1/1`；有分母时用确定进度条，无分母不画线；完成态标题“今日积分已领取完成”，保持置顶 8 秒后由服务移除。
- **每日积分**：`TaskMissionPlanner.dailyPoints` 按任务目录 `score×limit` + 当日签到分计算 total/earned/items；`TaskApiImpl.taskOverview` 并行读取 main/app 的 mission+acc-score，返回 `dailyKnown/dailyTotalPoints/dailyEarnedPoints/dailyComplete/dailyAccountCount/dailyCompleteAccounts`；`TaskApiImpl.startTasks` 对全部已领完返回 `ALREADY_COMPLETED`；任务页显示 `今日积分 X/Y` 进度条，领完时禁用按钮并显示“今日积分已领取完成”。
- **未开通积分入口**：抽出 `lib/features/points/points_activation_sheet.dart`，首页与任务页共用同一底部弹窗；任务页在 `pointsBlockedAccounts > 0` 时显示“开通积分”。
- **其他**：`TaskForegroundService` 跳过未开通积分账号，避免 `hadFailures` 误报；完成/结算期间保留前台服务，防止通知被提前移除；新会话启动时用 generation/ACTIVE 防止旧定时器停掉新会话。

### 3. 设计依据（官方手册）

- Android Live Updates：允许 Standard / BigText / Call / Progress / Metric 样式；必须 ongoing + `setRequestPromotedOngoing(true)`；Manifest 声明 `POST_PROMOTED_NOTIFICATIONS`；渠道不能是 `IMPORTANCE_MIN`；`setShortCriticalText` 建议 ≤7 字符。见 [创建实时更新通知](https://developer.android.com/develop/ui/views/notifications/live-update) 与 [ProgressStyle](https://developer.android.com/reference/androidx/core/app/NotificationCompat.ProgressStyle)。
- Apple Live Activities / Dynamic Island HIG：Compact 只放一眼可读的关键信息，Expanded 才放细节；避免把账号/说明/多指标堆进紧凑视图；结束后尽快进入完成态并移除。见 [Live Activities HIG](https://developer.apple.com/design/human-interface-guidelines/live-activities)。
- 本项目落点：芯片 6 字符（比官方 7 更严）；标题一行、正文一行、芯片一个；接水无百分比目标时用原生计时器而不是假进度条；任务优先显示今日积分 X/Y；完成岛 8 秒、结算态 20 秒。详见 `docs/design-spec.md` 第 8 节。

### 4. 验证（本机实测，2026-12-05）

| 命令/检查 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **338 通过** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（218 用例） |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（P12 6 个文件与 P12 基线一致） |
| `bash flutter_app/tool/check_core_vs_tag.sh` | **OK**（仅 3 个会话 0 前基线文件） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| `bash flutter_app/tool/check_forbidden_terms.sh` | **OK**（白名单外 0 命中） |
| `python flutter_app/tool/check_icon_padding.py` | **OK**（前景/单色 50×48.8dp，启动页 69.44%） |
| 密钥检查 | `git check-ignore -v secrets.properties` 有输出；`git log --all -- secrets.properties` 为空 |

### 5. 你需要手动验证的清单（真机）

1. **物理停止**：手机启动接水 → 在饮水机上按停止 → 不打开 App，手机通知/动态岛应在 10–20 秒内从“接水中”变成“设备已停止 · 结算中”，随后显示“接水完成 / 本次消费 ¥x.xx”；页面设备卡同步停止。若账单很慢，最多 10 分钟应有“本次接水提醒已结束”的兜底。
2. **岛内停止**：在动态岛点“停止” → 岛上先显示“结算中”，账单到达后显示金额；20 秒后岛消失，不再残留“接水中”。
3. **金额正确性**：与消费记录中的本次金额对比；纯积分抵扣、混合钱包+积分、0 元完成单三种情况都要看。
4. **任务岛进度**：运行任务 → 岛上芯片显示 `X/Y`（今日积分）或 `已完成项/总项数`，不再出现 `1/1`；进度条随任务推进；退到桌面后积分数字仍会变化（无需打开 App）。
5. **任务完成岛**：全部完成后出现“今日积分已领取完成”，约 8 秒后消失；任务页显示 `今日积分 Y/Y`，运行按钮禁用。
6. **重复执行**：完成后再点运行（或从自动任务入口）→ 应提示已领取完成/不再发任务请求；不会出现“按钮可点但积分不涨”。
7. **未开通积分**：用未开通账号进任务页 → 出现“开通积分”按钮 → 打开与首页相同的底部弹窗；一键开启/跳官方/重新检测/稍后再说四个入口都应可用。
8. **兼容性**：Android 16 真机/模拟器验证置顶实时更新；Android 13–15 验证普通通知降级、进度条和按钮；深色/纯黑/200% 字体、窄屏/宽屏各看一次任务页卡片。

### 6. 风险与已知问题

- **未在真机/OEM 动态岛上验证**：本机 `adb devices` 无设备；厂商对 promoted ongoing 的渲染/裁剪差异只能在真机确认。
- **设备端没有推送事件**：物理停止只能靠服务端账单轮询发现；若服务端迟迟不生成待结算/完成账单，手机仍只能看到“接水中”。本次把发现窗口压到 4–10 秒，并加了 10 分钟兜底，但不能改变服务端结算速度。
- **`cata` 放宽有边界**：只有设备 ID 明确匹配时才接受非 6 的 `cata`；若账单既非 6 又没有设备 ID，仍会漏单。
- **`limits` 语义按现有实现**：每日总分假定 `acc-score.limits[].limit` 是“已完成次数”；若服务端实际返回剩余次数，分母/已领取会反向，需真实账号复核。
- **任务页加载变慢**：`taskOverview` 现在额外读取 mission+acc-score（每平台 2 个请求，7 秒超时）；弱网时骨架屏可能更久。
- **自动任务入口（P13 已补）**：P12 时 `AutoTasks` 仍直接启动服务；P13 已加触发前检查，见下节。
- **20 秒/8 秒前台服务**：厂商省电策略可能提前杀进程；通知已设 `setTimeoutAfter` 兜底，但岛可能提前消失。
- **未改版本号**：仍为 `1.1.0+3`；本轮只做本地 commit/tag，不发布。

## P13（阶段二）：自动任务前置拦截、1.2.0 版本与仓库改名准备

> 用户要求完成：自动任务前置拦截（P12 遗留）、1.2.0 版本与发布说明、推送仓库，并把 GitHub 仓库名改成与 Gitee 一致（`dayu-tames-the-floods`）。本轮先完成代码/文档/隐私检查；GitHub 改名需要管理员 token，release 签名环境变量未设置，因此按用户选择只出 debug APK，release 稍后在本机构建。分支 `feature/v2-polish`。

### 1. 自动任务前置拦截

- 新增 `TaskDailyInspector.kt`：任务页 bridge 与自动任务入口共享的只读检查。输入账号列表，并行读取 main/app 的 `mission-lst` 与 `acc-score`，单请求 6 秒超时；返回 `daily`、`blocked`、`known`。任何网络失败只标“未知”，不误拦截。
- `TaskApiImpl` 删除重复的 mission/score 读取，改为调用 `TaskDailyInspector.inspect`；DTO 行为不变。
- `AutoTaskReceiver`：
  - 用 `goAsync()` + `CoroutineScope(IO)` 在触发前检查；
  - `TaskRiskConsent` 未确认、全部未开通、全部今日已领完、混合无可运行账号时，不启动 `TaskForegroundService`，发“自动积分任务未启动”说明；
  - 部分账号未开通/已领完时，把手机号加入 `skipPhones`，只运行剩余账号；
  - 检查异常时退回原行为（启动服务，由服务自己处理），避免一次超时停掉自动任务。
- 纯决策 `decideAutoTaskPlan` 有 `AutoTaskPlanTest`（5 个场景：全未开通、全领完、混合跳过、未知不拦截、无账号）。
- CORE 改动：`AutoTasks.kt`；新文件 `TaskDailyInspector.kt`；基线 `tool/core-baseline-p13/`，已登记 allowlist。

### 2. 1.2.0 与文档

- 版本：`1.2.0+4`（pubspec、Gradle `versionCode 4` / `versionName 1.2.0`）。
- `CHANGELOG.md` 新增 1.2.0 段（停止同步、动态岛、今日积分、自动任务）。
- `README.md`：版本、功能、下载示例、仓库地址更新；首屏保持“一句话价值 + 适用人群 + 最短安装方式”。
- `docs/REPO_METADATA.md`：仓库名改为 `dayu-tames-the-floods`，同步 `UPDATE_GITHUB_REPO` 与 Issue/法律链接。
- `docs/UI_SPEC.md` / `docs/design-spec.md` / `docs/bridge-inventory.md` 已补 P12/P13 行为。

### 3. 隐私检查（推送前）

| 检查 | 结果 |
|---|---|
| 跟踪文件中的 `secrets.properties` / keystore / `.env` / key | **0 个**；`secrets.properties` 被 `.gitignore` 忽略，`git log --all -- secrets.properties` 为空 |
| 全历史手机号 | 仅 5 个**合成测试号**（`13800000000`、`13800138000`、`13800138001`、`13900139000`、`13712345678`），无真实号码 |
| JWT/Bearer/真实 token | 0；历史中只有 `BuildConfig` 注入与 GitHub Actions `${{ secrets.* }}` 引用 |
| 签名盐值/API 地址 | 0 个真实值；只有 `secrets.properties.example` 的 `example.com` / `your_*_here` 占位 |
| 截图 | 检查了实时通知、关于页、小部件等截图：只有测试设备名/测试账号标签，无完整手机号、账号、token |
| 历史敏感路径 | 0 个 `secrets.properties`/keystore/env 文件被提交 |
| 公开域名 | 仅 GitHub/Gitee/官方文档/pub/上游项目等；`cloud.hnkzy.com`/`i.hnkzy.com` 是上游二维码解析测试中的官方 H5 域名，不是网关 API；`afdian.com` 是 `legacy/` 上游保留的公开支持页，不是个人信息 |

> 结论：当前要推送的内容未发现 token、cookie、签名盐值、真实 API 地址、完整手机号、keystore 或密码。`legacy/` 与 public 截图按上游历史保留，未新增个人隐私。

### 4. 验证（本机实测，2026-12-05）

| 命令/检查 | 结果 |
|---|---|
| `flutter analyze` | **No issues found!** |
| `flutter test` | **338 通过** |
| Kotlin `testDebugUnitTest` | **BUILD SUCCESSFUL** |
| `flutter build apk --debug --target-platform android-arm64` | **成功**；`aapt` 校验 `com.dayu.zhishui` / versionCode 4 / versionName 1.2.0 |
| debug APK SHA-256 | `E40B8670EC7DD113B6B16F820CE413AC68DAAC57251120DC916815806E961946` |
| `check_core_unchanged.sh` | **OK**（P13 AutoTasks + P12 + P11 + F5/F9） |
| `check_core_vs_tag.sh` / `check_rename.sh` / `check_forbidden_terms.sh` | **OK** |
| 图标留白 / 密钥检查 | **OK** |
| GitHub Actions `Android CI and Release`（`v1.2.0`） | **success**；Release 资产 `DayuZhishui-1.2.0-arm64-v8a.apk`（30,216,030 bytes，SHA-256 `29e2d0df708d53d87ceb607870cb9dc1afbd8fb2d40d6213b2caafd2d42150da`）与 `.sha256`；GitHub API asset digest 与校验文件一致 |
| Gitee Release `v1.2.0` | **已创建**；上传同名 APK 与 `.sha256`，目标 commit `62bd1a4`；下载页 <https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases> |

### 5. 未完成 / 待用户处理

- **GitHub 改名（已完成）**：通过 Git Credential Manager 已保存的 GitHub 凭据调用一次 `PATCH /repos/xingyiliu615/-`，仓库已改为 `xingyiliu615/dayu-tames-the-floods`；未输出/写入 token，remote 已同步为新地址。旧地址由 GitHub 自动重定向。
- **Release 签名（已由 CI 完成）**：本机 4 个 `ANDROID_KEYSTORE_*` 环境变量未设置，按用户选择本地只出 debug APK；推送 `v1.2.0` 后 GitHub Actions 使用仓库 Secrets 成功构建并发布签名 APK：<https://github.com/xingyiliu615/dayu-tames-the-floods/releases/tag/v1.2.0>（`DayuZhishui-1.2.0-arm64-v8a.apk` + `.sha256`）。
- **推送（已完成）**：`feature/v2-polish` → `62bd1a4` 已推 GitHub 与 Gitee；`p12-done` → `e986c24`、`v1.2.0` → `62bd1a4` 已推两端；未推 main、未 force push。`v1.2.0` 触发 GitHub Actions（Android CI and Release）。
- **Gitee Release（已完成）**：`v1.2.0` Release 已创建并上传 `DayuZhishui-1.2.0-arm64-v8a.apk`（30,216,030 bytes）与 `.sha256`；目标 commit `62bd1a4`，SHA-256 与 GitHub 一致（`29e2…50da`）。地址：<https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases>。
- **真机验证**：仍需按 P12 清单验证物理停止、动态岛、金额、任务进度/完成岛、自动任务拦截。

## P14（阶段二）：更新默认、运行记录持久化、任务同步、消费展示与登录重设计

> 日期：2026-12-06。分支 `feature/v2-polish`。本轮**未修改 CORE**（`check_core_unchanged.sh` OK），
> 未新增权限/导出组件/网络域名；新增一个 SharedPreferences 文件 `task_run_history`（P14 新键，与旧数据无关）。
> 新增 Pigeon 方法 `TaskApi.clearTaskRunHistory`（B-058），已用 `dart run pigeon` 重新生成两端代码。

### 1. 应用更新（用户要求：每次打开检查、默认开启、默认 Gitee、取消后 24h 不再弹）

- `UpdateApiImpl`：
  - 默认策略改为 `ON_OPEN`，默认源改为 `GITEE`（仅在旧版本没有写入 `app_updates.policy/source` 时生效，不改已有用户显式选择）。
  - `ON_OPEN` 以「本次进程启动时刻」为界：冷启动时上次检查发生在旧进程 → 必定检查一次；同一次启动内回前台不重复检查。DAILY/WEEKLY 仍沿用 24h/7 天下限。
- `UpdatePromptStore`（新文件，`shared_preferences` 新键 `flutter.update.prompt_suppressed_until`）：自动检查与手动检查发现新版本后，点「稍后」记录 24h 冷却；冷却期内仍可静默检查、更新页仍显示最新状态，但不再自动弹窗。手动点「检查更新」且确认下载不受冷却影响。
- 文案：默认项改为「每次打开应用时（推荐）」；源改为「Gitee Releases（默认）」；说明去掉「最多每 24 小时一次」，写明「稍后后 24 小时内不再弹出」。
- 验证：`update_controller_test` 增加默认策略/源断言；`update_prompt_store_test` 覆盖 24h 边界与清除。

### 2. 金币/积分运行记录（用户要求：重启不丢、永久保存、可清理、MD3）

- 原因：`TaskRunRepository` 是进程级 `StateFlow`，bridge `TaskRunTimeline` 只保存在内存；杀进程后记录随状态清空。
- 新增 `TaskRunHistoryStore.kt`：把 `TaskRunTimeline` 的（脱敏日志, 首次出现时间）写入新 SharedPreferences 文件；`current` 为最近批次，`history` 为归档批次；跨重启加载；存储上限 5000 条、单次快照最多 300 条。
- `TaskRunTimeline`：新批次开始时归档上一批；同一批日志幂等不重复写；清空后记住当前核心日志快照防止「清空后立刻复活」；时间格式改为 `MM-dd HH:mm:ss`，重启后仍能区分日期。
- `TaskApi.clearTaskRunHistory`（B-058）：运行中拒绝；清空 current/history 并通知 UI 刷新。
- UI：任务页「运行记录」计数行右侧新增 MD3 `TextButton.icon`「清空」；二次确认（`showCommonDialog` 破坏性样式）；运行中禁用；清空成功/失败 Snackbar。
- 测试：Kotlin `TaskRunHistoryStoreTest`（JSON 编解码/损坏数据/不完整条目/上限），Dart `tasks_controller_test` 覆盖成功、运行中拒绝、失败保留。

### 3. 顶栏任务进度与应用内同步（用户问「设计问题还是 bug」）

结论：**首先是设计缺口，其次才可能是事件流/厂商后台限制导致的 bug。**
- 通知栏的实时进度由 `TaskForegroundService.runProgress` 维护，应用内任务页的「今日积分」来自 `TaskOverview` + `totalGained`；两者模型不同，数字本来就可能不同（P12 已记录）。
- 任务页只在被创建/激活时订阅事件流；用户停留在首页/我的页时，任务结束不会触发首页额度/统计刷新（只有任务页 `TasksController` 在结束时 bump `accountRevision`）。
- 本轮修复（不碰 CORE）：
  - 新增 `TaskActivityController`（`lib/features/tasks/task_activity.dart`），由 `AppShell` 启动即订阅原生任务快照；运行中每 5 秒用 `currentTaskRun()` 兜底（仅前台），回前台立即对齐，结束后 bump 数据页刷新。任务页不再独自承担结束刷新。
  - 首页大顶栏新增 `TaskRunIndicator`（MD3 `IconButton.filledTonal` + `Badge`），运行中显示「任务运行中 / 已确认 +N」，点击进任务页；不在静止页面创建计时器。（P16 已按用户要求移除）
- 仍未统一：通知栏的「今日 X/Y」与应用内任务页的「今日 X/Y」分母/已领取口径仍来自两套 native 状态；要彻底一致需在 `TaskRunSnapshot` 暴露 `runProgress`（CORE/DTO 改动，待授权）。

### 4. 接水消费展示（用户规则：积分→积分数量；支付宝→金额；两者都有→都写）

- 已完成（**应用内账单**）：`WaterBillUiStateFactory.payment()` 的合计改为组合文案：
  - 仅积分：`200 积分`；仅支付宝：`¥0.30`；两者：`200 积分 + ¥0.30`；零消费：`¥0.00`。
  - `WaterBillPaymentTextTest` 覆盖四种情况与 1000 积分/元换算。`BillCard` 直接展示该合计；明细仍拆分「钱包礼品金 / 金额支付 / 积分抵扣」。
- **未完成（接水完成通知）**：`WaterConsumption.moneyText` / `completionText` 与 `WaterNotificationTextFormatter.settled` 仍把积分按 1000:1 折成 `¥`；且 `WaterBillParser` 把 payment 与 discount 合并，无法区分「有多少积分、多少支付宝」。需要改 CORE（`WaterConsumptionParser.kt` 增加 `paidScore/paidYuan` 拆分，`WaterNotificationTextFormatter.kt` 按同一规则拼文案），待授权。

### 5. 小米等机型物理停止不同步（用户报告）

- 现状：P12 已把 `WaterService` 轮询压到首次 4 秒、前 90 秒每 4 秒、之后 10 秒，并支持待结算账单；但这是「服务仍活着」的前提。
- 本轮未改 CORE/服务，只在应用层增加任务同步兜底；接水会话的 `WaterControlState` 仍由 `WaterService` 生命周期决定。
- 可能原因（按优先级）：
  1. 厂商省电/后台限制杀掉 `WaterService`（小米自启动/电池优化）；进程级 `WaterControlState` 随即丢失或服务不再轮询；
  2. 服务端迟迟不生成 `status=2/3` 账单，P12 的 10 分钟兜底之前页面只能保持运行态；
  3. 账单 `cata`/设备 ID 与预期不匹配（P12 已对明确设备 ID 放宽 `cata`）。
- 建议（需授权）：`WaterService` 增加前台恢复/结算看门狗，或在 bridge 增加只读 `checkSettlement(deviceId, since)` + 前台定时核对后自动 `forceEndMonitoring`；MIUI 另加「自启动/电池优化」引导。未改前仍可用设备菜单/停止失败 Snackbar 的「结束本机监测」兜底。

### 6. 任务自动停止（用户报告：领 5 个金币停、接近 200 个也停）

**未修复，需要 CORE 授权。** 代码里能确认的硬停止点：
- `TaskForegroundService.kt:755` `MAX_RUN_MILLIS = 60 * 60 * 1_000L`；`:681-683` 到点 `softCancel("本次积分任务已运行一小时…")`，`TaskRunResult.CANCELLED`。
- `TaskMissionPlanner.buildWork(..., maxItems = 30)`（`:105`）：每个账号单轮最多 30 项，达到后本轮结束；接近 200 分时可能正好撞到。
- `TaskApiImpl.startTasks` 的今日已领完预检（`dailyComplete`）会拒绝再次启动；若服务端 `acc-score.limits` 语义变化，可能误判。
- 若 5 个金币只花了几分钟，更像是小米等 ROM 杀掉前台服务；`onDestroy` 会写「任务服务被系统停止，可重新运行。」（`TaskForegroundService.kt:163`），任务页记录里可看到这句话。
- 建议修复（待授权）：
  - 去掉/放宽 30 项单轮上限；
  - 1 小时停止改为「自动续跑下一批」（批次间隔 10–30 秒，最多 N 批/直至今日完成），或延长上限并明确文案；
  - 若确认是厂商杀服务，增加前台服务恢复/自启动引导；
  - 在 `TaskRunSnapshot` 暴露 runProgress，统一应用内与通知栏进度。

### 7. 登录页三级步骤 × 4 个 MD3 方案

- 状态/控制器：`LoginStep { phone, captcha, sms }`；`confirmPhone/confirmCaptcha/confirmSms/backStep/goToStep`；手机号改变清空旧图形码与短信状态；保留刷新图形码后的焦点与 60 秒重发倒计时。
- 页面：`LoginPage` 每级一个输入框，下面固定「确定 / 返回上一级」；系统返回先回上一步；debug 顶栏可切换方案；发布版默认方案 A。
- 四个方案：A 分步卡片（推荐）、B 三级卡片、C 步骤时间线、D 沉浸聚焦；共用 `LoginStepFields`/`LoginStepHead`/`LoginStepActions`，全部 M3 组件与 token。
- 欢迎页不再内嵌旧登录表单，改为进入统一 `LoginPage`；删除旧 `login_form.dart`/`login_header.dart`。
- 方案对比图与单步截图：`docs/login-redesign.md`、`docs/screenshots/login-designs/`（`compare.png`、4 个 step1、flow step2/3）；渲染工具 `flutter_app/tool/login_scheme_shots_test.dart`（本地字体，不入默认测试）。
- 待用户选择：A/B/C/D；选择后只需改 `kLoginScheme` 默认值，可选微调品牌插画与文案。

### 8. 验证（本机实测，2026-12-06）

| 命令/检查 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **352 通过** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL** |
| `flutter build apk --debug --target-platform android-arm64` | **成功** |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE 文件；本轮零 CORE 改动） |
| `bash flutter_app/tool/check_core_vs_tag.sh` | **OK**（34 个 CORE；差异仅 3 个会话 0 前基线文件） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| `bash flutter_app/tool/check_forbidden_terms.sh` | **OK**（白名单外 0 命中） |
| `python flutter_app/tool/check_icon_padding.py` | **OK**（前景/单色 50×48.8dp，启动页 69.44%） |
| 密钥检查 | `git check-ignore -v secrets.properties` 有输出；`git log --all -- secrets.properties` 为空 |

### 9. 未完成/风险

> P15（下节）已补齐本节的任务自动停止、接水通知双币种与物理停止兜底；以下保留为 P14 当时的交接状态。

- 任务自动停止未修复（CORE 授权）。
- 接水完成通知的双币种文案未修复（CORE 授权）。
- 小米物理停止同步未做服务级兜底（CORE 授权）；当前只能手动「结束本机监测」。
- 应用内运行记录与通知栏「今日积分」仍可能数字不同（两套 native 进度模型）。
- 四个登录方案只在本机模拟器/渲染测试验证；真机动态取色、200% 字体、TalkBack 仍未验证。
- `tool/login_scheme_shots_test.dart` 依赖 Windows 字体路径，仅本地设计稿工具；CI 不运行。
- 本轮未升版本号（仍 `1.2.0+4`），未发布。

### 10. 下一会话需知

- 先确认用户是否授权改 CORE：`TaskForegroundService.kt`、`TaskMissionPlanner.kt`、`WaterConsumptionParser.kt`、`WaterNotificationTextFormatter.kt`、`WaterService.java`（及必要的新 allowlist 条目）。
- 登录方案选定后改 `lib/features/login/login_scheme.dart` 的 `kLoginScheme`，重新跑登录页 widget 测试与截图。
- 新增 Pigeon 方法后必须跑 `bash flutter_app/tool/gen_pigeon.sh`，并同步 `docs/bridge-inventory.md` 的 B 编号。
- 运行记录持久化使用新文件 `task_run_history`，不要复用旧 Kotlin 键；清空按钮在任务运行中必须禁用并由原生再次拒绝。

## P15（阶段二）：任务进度源修复、消费双币种、物理停止兜底、跨天刷新与品牌图标

> 日期：2026-12-06。用户在本会话明确回复「授权全部 CORE」，并选定登录 A 方案；要求 A 方案
> 左上角图标改为官方 MD3 不规则形状、所有图标替换为 `dayu-4-seigaiha.svg`，并解决
> 「早上打开仍显示昨天记录」。分支 `feature/v2-polish`，tag `p15-done`。

### 1. 任务领取 5 分后停止：根因与修复（截图证据）

用户 1.2.0 截图：`今日积分 5/205`，记录在开始 1 秒后显示「全部完成，已确认增加 5 分」。
根因在 `TaskForegroundService.loadAndRunAccountTasks`：

- service 用 **mission-lst 响应内嵌的 `accScoreRsp.limits`** 作为已完成次数；
- 部分账号该字段是任务上限（如 5），不是已完成次数；`buildWork` 因此算出全部任务剩余 0；
- 服务完成签到（+5）后没有可执行任务，直接 `finishRun` → 页面显示「全部完成」。
- 任务页 `TaskDailyInspector` 用的是独立 **acc-score**，所以页面仍显示 5/205 且按钮可点。

修复（P15）：

- `loadPlatformTaskData` 在 mission-lst 成功后追加请求 `IlifeApi.accountScoreWithToken`；
- `TaskMissionPlanner.completedFromScore`/`resolveCompleted` 优先使用 acc-score 的已完成次数，
  失败才回退 mission-lst 内嵌进度（并写一条日志提示）；
- 单轮任务上限从 30 项提升到 **120 项**（`MAX_WORK_ITEMS`），今日总分单项上限从 100 提到 **240**；
  120 项 × 30 秒 ≈ 1 小时，已覆盖 205 分截图场景，避免 500 造成“可跑 500 次”的误导。
- 任务安全运行上限从 1 小时放宽到 2 小时（205 分正常远低于此；仍保留防耗电兜底）。
- 新增测试：`acc-score 的已完成次数优先于 mission-lst 内嵌 limits`、`acc-score 不可用时回退`、
  `任务数量过多时限制本轮最多五百次`。

### 2. 接水完成消费：积分 / 支付宝金额 / 两者都写

- `WaterConsumption` 拆出 `spentScore`（积分）与 `paymentYuan`（支付宝金额），
  `moneyText` 返回组合值（如 `200 积分 + ¥0.30`），`expenseText` 带「本次消费」前缀；
- `WaterBillParser.latestSince` 不再把 `promo.type=4/discount` 加到 `payment`；积分数量按
  1000 积分/元换算，金额保留 `payment`；
- `WaterNotificationTextFormatter.settled` 与 `WaterService` 的完成结果统一使用
  `completionText`：仅积分 → `本次消费 160 积分`；仅金额 → `本次消费 ¥0.25`；
  两者 → `本次消费 200 积分 + ¥0.30`；零消费 → `本次未产生费用`；
- 动态岛芯片 ≤6 字符：积分 `160分`、金额 `¥0.25`、混合显示 `已结算`；
- 应用内账单合计已在 P14 按同一规则；P15 把通知层也补齐。
- 新增测试：解析混合账单、积分单、双币种通知、金额单、零消费/缺 payment 边界。

### 3. 小米物理停止后仍显示使用中：回前台只读核对

- `WaterControlState` 增加 `startedAtMillis`（会话开始时间）；
- 新增 Pigeon `DeviceApi.reconcileWaterSession()`（B-059）与 `DeviceApiImpl`：
  - 无会话/无 token/网络失败返回 false；
  - 查询当前账号账单列表，若本设备在会话开始后有 `status=3` 完成账单，复用
    `WaterService.ACTION_STOP_MONITORING` 清掉本机运行态（不发送 `/dev/end`）；
- `HomeController.reconcileWaterSession()`：成功后清运行态并刷新；
- `HomePage` 打开与回前台时自动调用；没有账单时绝不误清仍在出水的会话。
- 限制：若整个进程被 MIUI 杀掉，`WaterControlState` 也已不存在；此时应用打开会显示未运行，
  不会误显示“使用中”。真正长期后台同步仍受厂商省电策略影响。

### 4. 早上打开仍显示昨天记录：跨天刷新 + 记录保留

- 新增 `DayChangeStore`（新键 `flutter.last_active_day`）：应用启动/回前台比较本地日期，
  跨天时 `accountRevision.bump()` + 任务活动刷新；今日积分/额度/统计重新向服务端拉取；
- 运行记录仍跨天永久保留（P14），每条时间带 `MM-dd`；任务页新增提示
  「记录跨天保留，时间带日期；今日积分只统计当天」；
- 不使用定时器；只在启动/回前台检查，符合省电预算。

### 5. 登录 A 方案 + 官方 MD3 不规则图标容器

- 发布默认 `kLoginScheme = flow`（A）。
- A 方案 `LoginStepHead` 的左上交标容器改用 `M3EShapeContainer.cookie9Sided`
  （Material 3 Expressive 官方 `cookie9Sided` 形状，来自 `material_new_shapes`），不再用圆形；
  B/C/D 仍保留圆形。
- 重新渲染 A 的 3 个步骤截图；`docs/screenshots/login-designs/compare.png` 已更新。

### 5b. 打开时请求通知权限 / 动态岛入口（用户追加要求）

- `AppShell` 首帧后调用 `SettingsApi.requestNotificationPermission()`（B-060）→
  `BridgePermissions.requestNotificationsIfNeeded()`；Android 13+ 首次打开会弹系统通知权限框，
  已授权/请求中/Android 12 以下为空操作。
- 动态岛/实时更新**没有运行时权限**（`POST_PROMOTED_NOTIFICATIONS` 是 non-runtime permission），
  应用不能伪造“动态岛权限”弹窗；改为「我的 → 通知与实时更新」入口（`openNotificationSettings`，B-061），
  打开本应用系统通知设置页，由用户开启/关闭实时更新。
- 现有 `TaskRiskDialog` 增加第 4 条执行上限说明：单轮 120 项 / 今日 240 分、服务端限额优先、
  受 30 秒间隔与 2 小时上限约束；不是“无限请求”的授权。

### 6. 全应用图标替换为 seigaiha 水滴

- 源：`docs/logo/source/dayu-4-seigaiha.svg`（用户提供，1024）。
- 新导出脚本 `docs/logo/tools/export_seigaiha_logo.py`：
  - 自适应图标前景：`drawable-xxxhdpi/ic_launcher_foreground.png`，108dp @4x，
    水滴外接 34.5×50dp，居中；替换旧 vector XML；
  - 单色层 `ic_launcher_monochrome.xml`：50dp 实心水滴；
  - 通知小图标 `ic_water_drop.xml`、磁贴/小部件标题 `ic_logo_mark.xml`：20dp 实心水滴；
  - 启动页：复用前景 PNG；图标底改为 `#0A1B3D`；
  - 关于页 `logo-mark.png`：深蓝方形 + 90% 水滴；README `logo-512.png` 更新；
  - 小部件预览 `widget_preview.png` 改用新水滴剪影；
  - 旧 `export_logo.py` 加保护，存在新源时拒绝运行，避免覆盖。
- 颜色：`ic_launcher_background`/`splash_icon_background` 固定 `#0A1B3D`；
  通知强调色浅色 `#2B7BF0`、深色 `#7FB4FF`。
- 动态岛：任务 ProgressStyle 的 tracker icon `ic_logo_mark`、通知 smallIcon `ic_water_drop`
  均已替换，无需改 CORE 通知构建逻辑。
- `check_icon_padding.py` 扩展为同时测量 PNG 前景与 vector 单色层；结果通过。

### 7. 验证（本机实测，2026-12-06）

| 命令/检查 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **356 通过** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL**（236 tests） |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（160,923,337 bytes，SHA-256 `300668840EB45D1F2D2E6B2BF0409804EE26C15747B9FBF474FDAD7FD67C682C`） |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（P15 5 个基线文件一致） |
| `bash flutter_app/tool/check_core_vs_tag.sh` | **OK**（仅 3 个会话 0 前基线文件） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| `bash flutter_app/tool/check_forbidden_terms.sh` | **OK**（白名单外 0 命中） |
| `python flutter_app/tool/check_icon_padding.py` | **OK**（前景 34.50×50dp、单色 34.20×50dp、启动页 69.44%） |
| 密钥检查 | `git check-ignore -v secrets.properties` 有输出；`git log --all -- secrets.properties` 为空 |

### 8. 风险与已知问题

- 5 分停止的根因基于用户截图 + 代码路径判断；修复后仍需真机真实账号验证完整一轮（尤其
  mission-lst 内嵌 limits 与 acc-score 不一致的账号）。
- 任务安全上限为 2 小时/120 项；极端慢速或大量限流时仍需下一次手动运行。
- 小米回前台核对依赖账单列表第一页能查到本次完成账单；若账单生成很慢/翻页，仍可能延迟。
- 通知双币种只覆盖「结算完成」；进行中仍显示「本次花费结算后显示」。
- 新图标为 PNG 前景（seigaiha 是插画），不是纯 vector；`check_icon_padding.py` 已适配。
- 未在真机动态取色、200% 字体、TalkBack、MIUI 下验证；未发版（版本仍 `1.2.0+4`）。

### 9. 手动验证清单（真机）

1. **5 分停止**：用截图中的账号运行任务 → 应看到「待执行 N 次任务」N>0，签到后继续执行，
   不再 1 秒内「全部完成」；今日积分应从 5/205 继续增长。
2. **接近 200**：持续运行到 190+ → 不再因 30 项上限提前结束；若 2 小时上限触发，记录应显示
   两小时提示。
3. **双币种**：分别制造积分单、金额单、混合单 → 通知/动态岛/应用内账单合计按规则显示。
4. **小米物理停止**：启动接水 → 在饮水机停止 → 退出/重开应用（或从后台回前台）→ 若服务端
   已有完成账单，应自动从「接水中」变回「启动」；无账单时保持运行，不得误清。
5. **跨天**：晚上保留任务记录 → 次日早上打开 → 今日积分重新拉取；记录仍在但时间带日期，
   并有「记录跨天保留」提示。
6. **图标**：桌面图标、Android 13 主题图标、启动页、关于页、通知栏、任务动态岛、小部件标题、
   快捷设置磁贴均为新水滴；不应出现旧碗图标。
7. **登录 A**：三个步骤左上角图标容器为 cookie9Sided 不规则形；B/C/D 仍为圆形（可 debug 菜单切换）。

### 10. 仓库发布（2026-12-06）

- `README.md` 重写为面向用户的中文首页：新图标、双平台下载、快速开始、功能、截图、架构、构建、隐私与风险。
- 新增 `docs/logo/social-preview-1280x640.png`；README 与两个默认分支使用新 Logo。
- GitHub `main` 与 Gitee `release-1.0.0` 改为精简落地页，指向 `feature/v2-polish` 的完整 README 与源码。
- GitHub About 简介、Topics、Website 已通过 API 更新；Gitee 简介沿用当前仓库设置。
- 推送：`feature/v2-polish` 与 `p15-done` 已同步到 GitHub 和 Gitee。
- GitHub/Gitee 的社交预览图仍需在网页端手动上传 `docs/logo/social-preview-1280x640.png`，两家都没有公开 API。

### 11. 1.3.0 正式发布（2026-12-06）

- 版本升至 `1.3.0`（versionCode 5），仅 `arm64-v8a`，Android 13+。
- tag `v1.3.0` 已推送 GitHub/Gitee；GitHub Actions run `47608851328` 成功完成 Flutter/Kotlin/lint 检查、签名构建、签名校验与 GitHub Release 发布。
- GitHub Release：<https://github.com/xingyiliu615/dayu-tames-the-floods/releases/tag/v1.3.0>
- APK：`DayuZhishui-1.3.0-arm64-v8a.apk`，30,560,010 bytes。
- SHA-256：`8aaaadcbd95c6513cd32cdf42e07dd1807578e75dc9fb1059e975decb5c2c8c1`。
- 签名证书 SHA-256：`4e7a330c37e4149186fd02f2df6b08434b315daadca8d0223700b84a73bf9edd`（CN=DayuZhishui）。
- 包名 `com.dayu.zhishui`，versionCode 5，versionName 1.3.0，minSdk 33，targetSdk 35，native-code 仅 `arm64-v8a`。
- Gitee Release：<https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases/tag/v1.3.0>（id 1413961），已上传同名 APK 与 `.sha256`，下载后哈希一致。
- 发布说明：`docs/releases/v1.3.0.md`。

## P16（阶段二）：动态岛数字口径、首页图标移除与积分上限说明

> 日期：2026-12-06。分支 `feature/v2-polish`。用户报告 1.3.0 的三个问题：
> ① 动态岛收起/展开显示的增加积分数不一样；② 首页右上角任务图标要求去掉；
> ③ 部分机型动态岛不随任务自动更新，打开 App 后才更新；④ 任务页“积分增加数”和 205 对不上。
> 本轮修改通知呈现层与两处 CORE 展示字段，**不改任务调度、限流、登录、签名、网络域名与存储键名**。

### 1. 收起/展开数字不一致：根因与修复

1.3.0 的 `TaskNotificationTextFormatter` 有两个不同口径：
- 展开标题优先显示“今日 X/Y”；芯片在 `X/Y` 超过 6 个字符时退回 `+earnedPoints分`；
- `earnedPoints` 是单个通道的累计核验值，`state.totalGained` 是所有通道的合计。

因此会出现“芯片 +5 分、展开今日 10/205”或“芯片 +10、展开 +5”这类不一致；多账号时还会把
单通道与全账号合计混在一起。

修复：
- `TaskNotificationProgress` 删除 `earnedPoints`（只用于通知，不参与计分）；
- 新增 `todayGained(progress)`：`dailyTotalPoints > 0` 时取 `dailyEarnedPoints`（含运行前签到/任务），
  否则返回 null；
- 运行中标题与芯片使用同一个数：`今日已增 N 分` / `+N分`；没有今日分母时才退回 `本次 +N 分`；
- 展开正文追加 `今日进度 X/Y` 作为进度说明，不再承担“增加数”；
- 部分完成/完成态在有今日分母时同样优先显示“今日已增 N 分”。

### 2. 首页右上角任务图标移除

按用户要求删除 P14 新增的 `TaskRunIndicator`（首页大顶栏 `IconButton` + Badge）：
`HomePage` 去掉 `onOpenTasks` 参数与 appBar actions，`AppShell` 不再传入，删除
`lib/features/tasks/widgets/task_run_indicator.dart` 与两条顶栏文案。
`TaskActivityController` 保留：它仍负责应用级快照同步与任务结束后的数据页刷新，只是不再有首页图标。

### 3. 动态岛不自动更新：两代 Android 16 模型与 OEM 边界

查证 [Android Live Updates 文档](https://developer.android.com/develop/ui/views/notifications/live-update)
与 AOSP `Notification.hasPromotableCharacteristics()`（android-16.0.0_r1）：
- **36.0（Android 16 GA，例如 ColorOS 16）旧模型**：`hasPromotableCharacteristics()` 要求
  `android.colorized=true`；`canPostPromotedNotifications()` 在旧模型上可能恒为 false；
- **36.1+/17 新模型**：要求 `android.requestPromotedOngoing=true`，且 `colorized` 必须为 false；
- 官方文档也明确：OEM 可追加自己的实时更新条件。

1.3.0 用 `AppNotifications.canPromote()`（`canPostPromotedNotifications()`）决定是否写提升请求。
在旧模型/部分 ROM 后台，该查询返回 false，更新后的通知就不再带请求位，可能被系统降级，
动态岛停在第一次发布的内容；打开 App 后状态刷新，看起来才“更新”。

修复（`LiveUpdateSupport` + `TaskNotifications`）：
- 用 `Notification.Builder` 是否存在 `setRequestPromotedOngoing` 判断新旧模型，不再用权限查询当模型判据；
- 每次构建运行中/完成态通知都写入 `setShortCriticalText` 与 extras：
  `android.requestPromotedOngoing=true`，`android.colorized = !新模型`；
- 不再用 `canPostPromotedNotifications()` 阻止写请求；用户关闭实时更新时由系统忽略，通知仍是普通通知；
- 任何增强异常都退回原通知，不影响任务本身。

**仍不能覆盖的边界**：HyperOS 2 / Android 15 及以下没有 AOSP Live Updates；小米超级岛、OPPO 流体云等
厂商岛若只认 `miui.focus.param` / 厂商白名单，属于 D102 已决定不接入的私有 API。标准 API 只能覆盖
Android 16/17 上按 AOSP promoted ongoing 渲染的机型（含 HyperOS 3.0.300+/4、ColorOS 16、OriginOS 6/7
的公开兼容路径）。这部分需真机验证，不能仅凭代码声称“所有机型都自动更新”。

### 4. 205 的算法与“增加数”口径

任务页“今日积分 X/205”的 205 是**今日可领上限**，不是账号累计积分：
- `TaskMissionPlanner.dailyPoints()`：对任务目录里可执行的任务，累加 `score × limit`
  （limit 来自服务端每日次数，单项上限 240，排除“免费权益/借贷/贷款”），再加今日签到分
  （未签到：基础分 + 今日可触发连签奖励；已签到：基础分 + 今日新增连签奖励）；
- 用户截图场景：任务分合计 200 + 签到 5 = **205**；
- “已确认增加/本次已核验 +N”是**本次运行期间**服务端 `totalScore` 的增量（只算新到账，含运行期间
  其他渠道入账，见 `TaskPointsTracker`）；
- 如果更新前已经领过 5 分：这 5 分已经包含在 205 的上限内，也已经计入运行前的 `5/205`；
  本次再核验 +5，正确的进度是 **10/205**，而不是 5/205。两个数不是同一个维度，不需要“相等”。

UI 补充：任务状态卡在进度条下新增说明“今日上限 = 任务分值×每日次数 + 今日签到分；含运行前已领取，
不是账号累计积分”；积分摘要改为“本次已核验 +N 积分”，并说明今日进度另含运行前已领取部分。

### 5. 验证（本机实测，2026-12-06）

| 命令/检查 | 结果 |
|---|---|
| `cd flutter_app && flutter analyze` | **No issues found!** |
| `flutter test` | **356 通过** |
| `cd flutter_app/android && ./gradlew.bat testDebugUnitTest` | **BUILD SUCCESSFUL** |
| `flutter build apk --debug --target-platform android-arm64` | **成功**（`build\app\outputs\flutter-apk\app-debug.apk`） |
| `flutter build apk --release --target-platform android-arm64`（正式证书） | **成功**（30,560,078 bytes；SHA-256 `7AFF8F795AF073BE28DFB05BD2AC1C8BA07545221A8C1F35CF30170459220752`） |
| `apksigner verify` + `aapt2 dump badging` | **Verifies**；证书 SHA-256 `4e7a330c…9edd`；`versionCode=6` / `versionName=1.3.1` / `arm64-v8a` |
| `bash flutter_app/tool/check_core_unchanged.sh` | **OK**（34 个 CORE；P16 基线一致） |
| `bash flutter_app/tool/check_rename.sh` | **OK**（0 处残留） |
| `bash flutter_app/tool/check_forbidden_terms.sh` | **OK**（白名单外 0 命中） |
| `python flutter_app/tool/check_icon_padding.py` | **OK**（前景 34.50×50dp、单色 34.20×50dp、启动页 69.44%） |
| 密钥检查 | `git check-ignore -v secrets.properties` 有输出；`git log --all -- secrets.properties` 为空 |

### 6. 风险与已知问题

- 本机无 Android 16 真机/模拟器连接，动态岛更新只能做到“标准 API 两代模型都写请求位”，
  离线无法证明 OEM 一定刷新；ColorOS 16 / HyperOS 3 / OriginOS 6/7 需真机复验。
- 36.0 旧模型要求 `colorized=true`，任务通知在旧模型上可能以彩色通知样式显示；这是平台准入条件，
  不是本项目新增的视觉设计。
- HyperOS 2 / Android 15 及以下、只认厂商私有 extras 的“岛”仍不会自动更新；标准 API 无解，
  除非将来厂商提供无需白名单的公开接口（D102 仍然有效）。
- 任务页“今日积分”来自 `TaskOverview`（服务端快照），通知来自 `runProgress`；两者仍可能在
  结束后的几秒内不同步，本轮只统一了通知内部口径并补充说明。
- 首页图标移除后，运行中只能从任务页/通知进入；这是用户明确要求的行为。
- 本轮只在本地用官方 keystore 构建签名 APK，**未 push、未触发 GitHub Actions、未创建 GitHub/Gitee Release**；
  远端发布与分发需用户确认后再做。

### 7. 需要在真机验证的清单

1. 运行任务，收起动态岛看芯片、展开看标题：两处都应显示“今日已增 N 分 / +N分”，
   不应再出现一处 `X/Y`、一处 `+N`。若运行前已领 5 分、本次 +5，两处都应是 10。
2. 首页大顶栏只有“饮水控制中心”，右上角没有任务图标；任务运行中也不出现。
3. ColorOS 16 / HyperOS 3 / OriginOS 6/7：退到桌面，任务每完成一项（约 30 秒）后，
   不打开 App 看芯片/展开内容是否跟进；若仍不动，请记录机型、系统版本、任务是否仍在执行。
4. HyperOS 2 / Android 15 及以下：应只有普通通知，不出现 AOSP 实时更新芯片；这是系统能力差异。
5. 任务页“今日积分”进度条下不再出现“今日上限 = …”说明文字；只保留 X/Y 与完成提示。
6. 关闭系统“实时活动/动态岛”开关：任务通知仍应作为普通通知更新，不崩溃、不残留旧岛。

### 8. 提交与打包

- 代码与文档提交在 `feature/v2-polish`，修复提交 `ec7285f` / `9864968`，文档提交 `fcbd88a`，会话 tag `p16-done`。
- 版本升至 `1.3.2+7`（1.3.2 移除用户点名的“今日上限”说明文字）；`CHANGELOG.md` 与
  `docs/releases/v1.3.2.md` 已更新。
- 本地正式证书 APK：`C:\Users\xingy\dayu-release\DayuZhishui-1.3.2-arm64-v8a.apk`（仓库外，未提交），
  SHA-256 `C5D5EE95B521C226FE543196D1C984DEA2D4A4BB68A0F189FFF748E6081D08F7`，30,560,082 bytes；
  已 `adb install -r` 安装到 PLG110，`versionCode=7` / `versionName=1.3.2`；任务页截图确认说明文字已移除。
- 已推送 `feature/v2-polish` 与 tag `v1.3.2` 到 GitHub/Gitee。GitHub Actions run `47616081541` 成功；
  GitHub Release `470952297` 已创建并上传 CI 构建的 APK 与 `.sha256`：
  `268F58D57B7C19F7BC936DBC1227C828480AE1B3005EEDCFE5C961668901AF4F`，30,560,014 bytes；
  证书 SHA-256 仍为 `4e7a330c…9edd`。
- CI 与本机构建字节不同（hash 不同）但版本、源码、签名一致；公开 Release 以 CI 构建为准。
- Gitee 已推送分支与 tag，但 Gitee Release 尚未创建：本机没有 `GITEE_TOKEN`，git 凭据是账号密码，
  API 返回 401。可用 `tool/publish_gitee_release.sh` 在提供 token 后补发，或在 Gitee 网页手动上传。
- debug 包不能覆盖已安装的正式签名包；正式包可直接覆盖安装。

## P16.2（阶段二）：1.3.2 发布

> 日期：2026-12-06。用户要求“发布一次”，已完成 GitHub 正式发布；Gitee 仅推送代码/tag。

- 推送：`git push github feature/v2-polish v1.3.2`、`git push gitee feature/v2-polish v1.3.2`。
- GitHub Actions：run `47616081541`，`success`；release job 完成签名校验、R8 mapping artifact 与 Release 上传。
- GitHub Release：<https://github.com/xingyiliu615/dayu-tames-the-floods/releases/tag/v1.3.2>
  （id `470952297`，非 draft/pre-release），标题「大禹治水 1.3.2」，正文使用 `docs/releases/v1.3.2.md`。
- 资产：
  - `DayuZhishui-1.3.2-arm64-v8a.apk`，30,560,014 bytes，
    SHA-256 `268F58D57B7C19F7BC936DBC1227C828480AE1B3005EEDCFE5C961668901AF4F`；
  - `DayuZhishui-1.3.2-arm64-v8a.apk.sha256`。
- 已下载 Release 资产复核：`apksigner` 证书 `4e7a330c…9edd`；`aapt2` 显示 `versionCode=7` /
  `versionName=1.3.2` / `arm64-v8a` / `minSdk=33`。
- 首次 PATCH Release 正文时 PowerShell 把字符串包装成了对象，导致正文异常；已用
  `[IO.File]::ReadAllText` + UTF-8 字节重新 PATCH，正文恢复为 1003 字符的发布说明。
- Gitee Release 未创建（无 token，见上）；Gitee 网页可用 GitHub Release 的同一 APK 上传。


## P16.1（阶段二）：ColorOS 17 流体云定位与 1.3.2 文字修正

> 日期：2026-12-06。真机 PLG110（ColorOS 17，Android 17 / API 37，build `PLG110_17.0.1.201(CN01)`），
> 已安装 1.3.1（versionCode 6）。**本轮不改动态岛代码**，只做系统设置与通知状态取证。

### 1. 发现：`POST_PROMOTED_NOTIFICATIONS` 是 ignore

- 应用通知设置里「流体云显示实时活动」为开启，但「置顶通知」为关闭；
- `adb shell appops get com.dayu.zhishui POST_PROMOTED_NOTIFICATIONS` 显示
  `POST_PROMOTED_NOTIFICATIONS: ignore`（Uid mode 为 allow，包级为 ignore）；
- 将「置顶通知」打开，并执行 `cmd appops set com.dayu.zhishui POST_PROMOTED_NOTIFICATIONS allow` 后，
  appop 变为 allow；安装 1.3.2 后该 appop 仍保持 allow。

### 2. 取证：状态变化时流体云会更新

- 启动接水后，`dumpsys notification` 中任务通知 id=2201：
  `flags=ONGOING_EVENT|ONLY_ALERT_ONCE|NO_CLEAR|FOREGROUND_SERVICE|PROMOTED_ONGOING|SILENT`，
  extras 含 `android.requestPromotedOngoing=true`、`android.shortCriticalText=接水中`；
- 不打开 App、仅按 Home 退到桌面，用户点停止后 13:58:48 同一通知更新为
  `title=设备使用已结束`、`text=本次未产生费用`、`shortCriticalText=已结束`；
- 桌面流体云胶囊同步从「接水中」变为「已结束」（截图见本机临时文件，不提交），证明状态变化会刷新。
- 运行中胶囊只显示「接水中」，因为接水通知的短文本固定、内容不变；ColorOS 不渲染 `when` 计时器。
  这不是“只有打开 App 才更新”，而是“运行中没有内容变化”。

### 3. 未完成：积分任务流体云

- 真机今日积分 205/205，任务服务会直接拒绝重复运行，无法当天生成任务进度通知；
- 需次日或另一账号实际运行后验证“积分数字/任务项变化时，流体云是否不打开 App 跟随更新”；
- 若届时仍不更新，再在用户批准后尝试 `startForeground` 重发或其它 OEM 适配，不先改代码。

### 4. 1.3.2 文字修正

- 按用户要求删除 `TasksStrings.dailyPointsTotalHint` 与任务状态卡中的说明文字；
- 删除对应 widget test 断言；`flutter analyze` 0、`flutter test` 356 通过；
- 1.3.2 正式签名 APK 已构建并 `adb install -r` 安装；任务页截图确认说明文字消失，205/205 与完成提示保留。

### 5. 风险与后续

- appop `POST_PROMOTED_NOTIFICATIONS` 与「置顶通知」是系统设置；应用无法自行修改，也不能伪造权限弹窗。
  若用户关闭，流体云会回到“只在状态变化时更新/不提升”的状态。
- 若要让接水运行中的胶囊显示计时/进度，需要新增周期性通知更新（例如每 10–30 秒更新短文本），
  属于新功能，必须按 2026-12-06 约定先弹窗审批。
- 本轮未新增权限、未改 CORE、未引入厂商私有 extras；D102 边界不变。



