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
- [ ] 会话9 清理、回归、发布构建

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
  - CORE 单元测试：`cd flutter_app/android && ./gradlew testDebugUnitTest`（需 `JAVA_HOME=JDK21`）
  - 核心一致性：`bash flutter_app/tool/check_core_unchanged.sh`（本机 bash 位于 `C:\Program Files\Git\bin\bash.exe`）
  - 密钥检查：`git check-ignore -v secrets.properties` 有输出，且 `git log --all -- secrets.properties` 为空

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
- D45：通知/磁贴/小部件的点击改为「带路由参数打开 MainActivity」，删除会话 1 的 `ConfigActivity` 占位类。用户确认走「直接改 3 个 CORE 文件的 Intent 目标」（选项 B），因此 `check_core_unchanged.sh` 对这 3 个文件改为**归一化后逐字节一致**：只抹掉 `MainActivity`/`ConfigActivity` 类名、`NativeRoutes.EXTRA_OPEN_WATER_RECOVERY` 归属、`.putExtra(NativeRoutes.EXTRA_ROUTE, NativeRoutes.ROUTE_HOME)` 与通知颜色行，其余任何逻辑改动仍会失败；脚本另加「CORE 中不得再有 `ConfigActivity.class/EXTRA_`」检查。冷启动由 Flutter `takeInitialEntry` 取走、热启动由 `onNewIntent` 经 `MethodChannel("com.water.widget/native_entry")` 推送；页面映射、未知路由兜底首页、回根页与恢复提示都在 Dart，提示文案逐字沿用 `ConfigActivity.kt:136`。（2026-12-03）
- D46：原生周边只在「样式 + 点击目标」层改动，文案与数据来源不变：小部件文本仍由 `WaterWidgetProvider.buildViews` 设置；通知渠道 ID/名称/重要性、`TaskNotificationTextFormatter` 输出、磁贴标签与状态机均未改。样式落点见 `docs/design-spec.md` §4。（2026-12-03）
- D47：小部件配色用三层资源：`values`/`values-night` 静态种子色兜底，`values-v31`/`values-night-v31` 用系统 Material You 色调（`system_neutral1_*`/`system_accent1_*`）。minSdk 33 使 v31 始终生效，静态层仅作预览/回退。卡片圆角 24dp、按钮胶囊、标题 15sp medium、状态 12sp，内容垂直居中。（2026-12-03）
- D48：通知统一 `smallIcon=ic_water_drop` + `setColor(@color/notification_accent)`；任务通知的颜色行加在 `TaskForegroundService.buildNotification`（第 4 个 CORE 文件，仅样式一行，已纳入 check 脚本白名单）。渠道文案与强度不变：改渠道名会改变用户已有渠道设置，且属「文案逻辑」。（2026-12-03）
- D49：新增 bridge `WidgetRefresh`：设备新增/删除/设为默认成功后发送标准 `APPWIDGET_UPDATE` 广播，补回原 `ConfigActivity.updateWidgets()` 的刷新时机（原 onResume 与 L381-423）；小部件触发条件、文案与数据来源均未改。仅发广播、不调用包内私有 `buildViews`，因此无需改 CORE。（2026-12-03）
- D50：应用图标改 Adaptive Icon（`mipmap-anydpi-v33`，含 Android 13+ `monochrome`），启动页用 Android 12+ SplashScreen API（`windowSplashScreenBackground/AnimatedIcon/IconBackgroundColor`）。framework 没有 `android:postSplashScreenTheme`（首次构建即报错），首帧后切 `NormalTheme` 仍由 Flutter embedding 的 meta-data 负责。（2026-12-03）

## 已知问题与风险
- 本机模拟器为 x86_64（`ro.product.cpu.abilist` 含 arm64-v8a 转译）。会话 3 复验：`--target-platform android-arm64` 的 debug APK 可安装，但启动时 `FlutterLoader` 在 `lib/x86_64` 找不到 `libflutter.so` 而崩溃；画廊改用含 x86_64 的 fat debug APK（`flutter build apk --debug`）验证。真机（arm64）尚未验证。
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

## 新增依赖/权限/组件清单（含理由）
- 依赖（均 CORE 所需，无 Compose/miuix/Quickie）：`androidx.core:core-ktx:1.17.0`、`org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2`、`com.android.tools:desugar_jdk_libs:2.1.5`；测试 `junit:junit:4.13.2`、`org.json:json:20250517`。Flutter 侧 `material_ui:1.12.0`（模板默认，替代已弃用的 `flutter/material`）。
- 依赖（会话 2 新增，bridge 的 Android 能力）：`com.alipay.sdk:alipaysdk-android:15.8.16`（B-017 支付宝充值，Dart 只拿结果）、`com.github.T8RIN.QuickieExtended:quickie-bundled:1.18.1`（B-014 扫码）+ JitPack 仓库（D7）。
- 依赖（会话 2 新增，Flutter）：`pigeon:^30.0.4`（dev，类型安全通道生成）、`flutter_riverpod:^3.0.0`（repository 的 Pigeon/Fake 切换）、`meta:^1.19.0`（Pigeon 生成代码 import meta）。
- 依赖（会话 3 新增，Flutter）：`dynamic_color:^2.1.0`（Android 12+ 动态取色）、`shared_preferences:^2.5.6`（主题设置持久化，独立键）。两者均为 pub.dev 稳定版，无新增权限。
- 会话 5 未新增依赖/权限/导出组件。bridge 仅新增通道方法（非依赖）：`UpdateApi.checkUpdateIfDue / appVersion / openExternalUrl`（`docs/bridge-coverage.md` B-033~B-035）。
- 会话 6 未新增依赖/权限/导出组件。bridge 仅扩展通道契约（非依赖）：`TaskApi.taskOverview()`（B-036）与 `TaskRunSnapshot.records` / `TaskRunRecord`（B-037），并新增 `TaskRunTimeline` 适配类（只观察核心状态，不改任务执行）。
- 会话 7 未新增依赖/权限/导出组件。bridge 仅扩展通道契约（非依赖）：`DeviceApi.inspectDevice`、`ScanApi.openAppSettings` + `ScanResult.permissionDenied`、`WalletApi.loadExchangeOptions/exchangeQuote`、`RechargeCheckResult` + `AlipayResultData.orderId`、`ScoreApi.loadScoreOverview`、账单水量/明细字段、`AccountSummary.hasAppToken`（B-038~B-044）。
- 会话 7 新增 Flutter 本地键：`flutter.wallet.pending_recharge.<accountId>`（待核对充值订单，仅新键；旧 Kotlin 键与存储文件均未改）。
- 会话 8 未新增依赖/权限/导出组件。删除未在 manifest 声明过的 `ConfigActivity` 占位类（无导出变化）；新增 bridge 文件 `WidgetRefresh`（包内工具，非通道方法，B-046）；新增 Flutter 文件 `lib/app/native_entry.dart`、`lib/app/native_entry_source.dart`（MethodChannel `com.water.widget/native_entry`，B-045）。
- 会话 8 新增资源（均为样式，非组件）：`mipmap-anydpi-v33/ic_launcher.xml`（adaptive + monochrome）、`drawable/ic_launcher_foreground.xml`、`ic_launcher_monochrome.xml`、`widget_button_bg.xml`、`values-v31/colors.xml`、`values-night-v31/colors.xml`、`values-v31/styles.xml`、`values-night-v31/styles.xml`；删除 `drawable/ic_launcher.xml` 与 `drawable/btn_start_gradient.xml`（被替换）。
- 权限：与原工程一致（9 项 + camera uses-feature），未新增权限。
- 组件：与原工程一致（AutoTaskReceiver、WaterWidgetProvider、WaterService、TaskForegroundService、WaterTileService；MainActivity 为 Flutter 启动 Activity，会话 2 改为继承 FlutterFragmentActivity）。Quickie 的 `QRScannerActivity` 已声明进 manifest（tools:replace 竖屏）。会话 8 删除未声明的 `ConfigActivity` 占位，未新增任何组件。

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
- 做了什么：加入 pigeon 30.0.4（pub.dev 当前稳定版，确认 Kotlin/`@async` suspend/`@EventChannelApi` 事件流支持）；在 `flutter_app/pigeons/bridge_api.dart` 按领域定义 9 个 `@HostApi`（Login/Account/Device/Scan/Wallet/Task/Stats/Settings/Update）+ 1 个 `@EventChannelApi`（4 事件流），DTO 只带脱敏手机号/不透明 accountId/金额字符串/状态枚举；`flutter_app/tool/gen_pigeon.sh` 一键生成 Dart 与 Kotlin（幂等无 diff 漂移）。Kotlin 适配层 `com.water.widget.bridge` 覆盖 bridge-inventory.md 全部 B-001~B-032（注释 `// moved from ...:行号`）；BOUNDARY 纯逻辑文件逐字复制到 bridge（LoginUiState/ScoreUiState/TaskUiState/WaterBillUiState）；AppUpdateViewModel 逻辑搬进 UpdateApiImpl；错误统一映射为稳定 code（NETWORK/AUTH_EXPIRED/RISK_CONSENT_REQUIRED/RATE_LIMITED/INVALID_INPUT/UNKNOWN）的 PlatformException。新增支付宝 SDK 与 Quickie 依赖（D7）；MainActivity 改继承 FlutterFragmentActivity（D8）；事件流：设备状态/任务进度/登录状态/更新结果。Dart 侧 `lib/data/` 建 9 个 repository（接口 + Pigeon 实现 + Fake 实现）、`Result`/`AppError`、Riverpod 切换（`--dart-define=USE_FAKE_DATA=true`）、debug 专属 Bridge Playground 页（只读按钮 + 副作用二次确认 + 事件流订阅，标注「会话 9 移除」）。测试：Kotlin 单测（BridgeSupport/EnumMaps/LoginUiStateFactory）+ Dart Fake 契约测试（55 个）。
- 验证：`gen_pigeon.sh` 幂等（两次运行 hash 一致）；`check_core_unchanged.sh` 通过（34 个 CORE 文件逐字节一致）；`flutter analyze` 0 issue；`flutter test` 55 通过；`./gradlew testDebugUnitTest` BUILD SUCCESSFUL；`flutter build apk --debug --target-platform android-arm64` 成功。
- 改了哪些文件：新增 `flutter_app/pigeons/bridge_api.dart`、`flutter_app/tool/gen_pigeon.sh`、`flutter_app/lib/data/**`、`flutter_app/lib/features/debug/bridge_playground.dart`、`flutter_app/lib/data/generated/bridge_api.g.dart`、`flutter_app/android/app/src/main/kotlin/com/water/widget/bridge/**`（含 pigeon 生成代码）、`flutter_app/android/app/src/test/kotlin/com/water/widget/bridge/**`、`flutter_app/test/data/**`、`docs/bridge-coverage.md`；修改 `flutter_app/pubspec.yaml`、`flutter_app/analysis_options.yaml`、`flutter_app/lib/main.dart`、`flutter_app/android/app/build.gradle.kts`、`flutter_app/android/build.gradle.kts`、`flutter_app/android/app/src/main/AndroidManifest.xml`、`flutter_app/android/app/src/main/kotlin/com/water/widget/MainActivity.kt`；更新 `docs/PROGRESS.md`。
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
- 做了什么：① 跳转：通知（接水进行中/完成、任务进度）/ 磁贴未配置 / 小部件未配置的 Intent 目标由已删除的 Compose `ConfigActivity` 改为 `MainActivity` + `NativeRoutes`（`EXTRA_ROUTE=home`、恢复标记沿用原 key），删除会话 1 的占位类；`MainActivity` 新增 `com.water.widget/native_entry` 通道，冷启动 `takeInitialEntry`、热启动 `onNewIntent` 推送，Extras 消费后移除；Dart 侧 `NativeEntry` 解析路由、未知/缺失兜底首页，`AppShell` 收到入口先回根页再切页，恢复标记显示逐字沿用 `ConfigActivity.kt:136` 的提示；② 小部件：`widget_water.xml` 重做（24dp 卡片、胶囊主按钮 52dp、15sp/12sp `sans-serif-medium`、垂直居中），配色改资源（浅/深静态 + `values(-night)-v31` 动态取色），文案与 `WaterWidgetProvider.buildViews` 数据来源不变；③ 磁贴：图标/状态样式随主题（系统着色），标签、`STATE_INACTIVE/ACTIVE`、点击逻辑不变；④ 通知：统一 smallIcon + `setColor(notification_accent)`，渠道与文案不变；⑤ 图标：Adaptive Icon + `monochrome`（anydpi-v33），manifest `icon/roundIcon` 指向 `@mipmap/ic_launcher`；启动页改 Android 12+ SplashScreen API（浅/深各一套），`launch_background` 用主题底色；⑥ bridge 新增 `WidgetRefresh`，恢复设备新增/删除/设为默认后的小部件刷新。
- 验证：`flutter analyze` 0 issue；`flutter test` **258 通过**（新增 native_entry 解析 5 项、通道 3 项、外壳深链 3 项）；`flutter_app/android ./gradlew testDebugUnitTest` BUILD SUCCESSFUL；`flutter build apk --debug --target-platform android-arm64` 成功；`check_core_unchanged.sh` 通过（34 个 CORE 文件一致，其中 4 个仅允许 Intent/颜色差异，且无 `ConfigActivity` 残留）；`gen_pigeon.sh` 未涉及（无 Pigeon 变更）；manifest/资源/APK dex 逐项核对无 `ConfigActivity`。模拟器（x86_64 fat debug）：冷启动 `am start -e EXTRA_ROUTE tasks` 落到任务页、热启动 `--ez EXTRA_OPEN_WATER_RECOVERY true` 回首页并显示恢复提示、磁贴 `cmd statusbar click-tile` 打开 App、小部件添加/渲染（浅色+深色）/点击打开 App、SplashScreen 与自适应图标截图核对。
- 改了哪些文件：新增 `flutter_app/android/.../kotlin/com/water/widget/{NativeRoutes.kt,bridge/WidgetRefresh.kt}`、`flutter_app/lib/app/{native_entry,native_entry_source}.dart`、`test/app/{native_entry_test,native_entry_source_test}.dart`、`test/support/fake_native_entry_source.dart`、`res/mipmap-anydpi-v33/ic_launcher.xml`、`res/drawable/{ic_launcher_foreground,ic_launcher_monochrome,widget_button_bg}.xml`、`res/values-v31/{colors,styles}.xml`、`res/values-night-v31/{colors,styles}.xml`；修改 `MainActivity.kt`、`AppNotifications.java`、`WaterTileService.java`、`WaterWidgetProvider.java`、`TaskForegroundService.kt`（样式行）、`bridge/DeviceApiImpl.kt`、`res/layout/widget_water.xml`、`res/drawable/{widget_card_bg,launch_background}.xml`、`res/drawable-v21/launch_background.xml`、`res/values(-night)/colors.xml`、`AndroidManifest.xml`、`flutter_app/lib/app/app_shell.dart`、`lib/l10n/strings.dart`、`test/app/app_shell_test.dart`、`flutter_app/tool/check_core_unchanged.sh`；删除 `ConfigActivity.kt`、`res/drawable/{ic_launcher,btn_start_gradient}.xml`；更新 `docs/PROGRESS.md`、`docs/bridge-coverage.md`、`docs/design-spec.md`。
- 下一会话需知：会话 9 做清理/回归/发布构建。删除 debug 专属入口（`lib/features/debug/**`、Bridge Playground、`--dart-define=USE_FAKE_DATA` 分支）前先确认清单；`check_core_unchanged.sh` 的 `ALLOWED` 白名单是会话 8 的刻意例外，发布前请复核 4 个文件的 diff；release 构建需验证 R8 不裁剪 `NativeRoutes`/`MainActivity` 的反射使用（`PendingIntent` 直接引用类，通常安全）与图标/启动页资源；真机仍需复验通知点击与小部件/磁贴启动真实设备。


## 你需要手动验证的清单（真机，逐条步骤与预期）

> 前提：真机安装 debug APK 并登录真实账号。Playground 只在 debug 构建可见：首页 →「我的」→「调试入口」→「Bridge Playground」；release 构建使用同一外壳但没有调试入口。以下「Playground」指这里。

0. **组件画廊（模拟器/真机均可，会话 3）**：debug 启动 →「组件画廊」→ 逐屏检查浅色/深色/纯黑三段的字体 1.0×/1.5×/2.0×：卡片、指标、列表、开关、Chip、空态、骨架、底部弹窗、对话框均不截断、不溢出；底部弹窗可拖到 90% 再回弹；纯黑背景为 `#000000`；右上勾选标记只在选中卡出现。
0b. **主题持久化（会话 3）**：调试入口切换「深色/纯黑/动态取色」→ 杀掉进程重开 → 预期仍是上次选择；旧版本 `appearance_settings` 不受影响（覆盖安装后旧键仍在，但新 UI 不读取）。
0c. **动态取色（Android 12+ 真机，会话 3）**：设置动态取色开 → 换系统壁纸 → 预期主色跟随；关闭后回到青蓝种子色。

1. **登录（必须真机真实账号）**：Playground「LoginApi」→ `loadCaptcha`（输入真实手机号）→ 预期返回图片字节并在页面显示；`sendSms`（输入手机号+图形码+captchaKey）→ 预期手机收到短信；`login`（手机号+短信码+platform=app）→ 预期返回「用水登录已完成…」或「设备与积分登录均已完成」。
2. **读取账号（脱敏）**：`AccountApi.listAccounts` → 预期列表含 `maskedPhone`（如 138****8000）、`accountId`（64 位 hex），**绝不出现完整手机号或 token**；`dashboardSummary` → 预期额度/积分/设备/登录状态文案正确。
3. **设备列表（必须真机）**：`DeviceApi.syncFavoriteDevices` → 预期返回服务器收藏设备；`addDevice`（输入设备编号）→ 预期「设备已保存」；`editDeviceAlias`/`selectControlCenterDevice`/`removeDevice` 按序验证。
4. **启停设备（必须真机，需实体设备）**：`startDevice`（选设备）→ 预期返回 STARTED 且设备出水/前台通知出现；`stopDevice` → 预期返回空串（成功）或错误文案；退到后台任务应继续跑（前台服务 + 通知）。
5. **扫码（必须真机，需相机）**：`ScanApi.scanDevice` → 预期拉起竖屏扫码页，扫有效二维码返回归一化设备编号；拒绝相机权限返回「需要相机权限才能扫码…」。
6. **钱包余额（必须真机真实账号）**：`WalletApi.loadWallets` → 预期返回余额字符串（`¥x.xx`）；`loadRechargeProducts`（endpointId）→ 预期返回充值产品；`loadAvailableScore` → 预期返回可用积分。
7. **统计/账单（必须真机）**：`StatsApi.refreshRecentWaterBills` → 预期「近期账单已同步」或部分同步文案；`loadBills(accountId, 0)` → 预期返回接水消费记录；`loadBillPayment(accountId, billId)` → 预期支付明细。
8. **任务（必须真机，需真实账号与风险确认）**：`TaskApi.isRiskConfirmed`（false）→ `confirmRisk` → `startTasks` → 预期返回 STARTED 且前台通知出现；订阅 `TaskRunStream` 观察进度日志（脱敏）与结果。
9. **设置/更新（可在模拟器）**：`SettingsApi.read/saveWaterUsageSettings`、`readAppearanceSettings/setThemeMode/setDynamicColor`、`readAutoTaskSettings/setAutoTaskEnabled/setAutoTaskTime` 逐项读写；`UpdateApi.checkUpdate` 预期返回更新检查结果；`readUpdatePolicy/setUpdatePolicy` 读写。
10. **事件流（真机/模拟器均可）**：分别订阅 device/task/login/update 四个流，触发对应动作，预期收到事件。
11. **副作用二次确认**：Playground 中有副作用的接口点击后应弹出二次确认，确认后才执行；只读接口直接返回结果。
12. **支付宝充值（必须真机真实账号，且需已签约/有余额）**：`WalletApi.startRecharge(endpointId, ownerId, productId)` → 预期拉起支付宝，支付后返回「充值订单已付款」/「支付结果确认中…」/「已取消支付」等结果；`checkRecharge(orderId)` 可核对。**注意：真实扣款，仅在有真实充值需求时测试。**
13. **覆盖安装兼容（真机）**：从 v5.5.0 原包覆盖安装 debug APK，确认旧登录/设备/设置数据仍在（applicationId/键名/签名一致）。

14. **应用外壳与导航（会话 4，模拟器/真机）**：启动 → 首页顶栏只有「饮水控制中心」，无头像/账号入口；底部 NavigationBar 三个目的地；点「任务」「我的」显示占位页；在「任务/我的」按系统返回 → 预期先回首页、再按才退出；横屏/平板宽度 ≥600dp → 预期左侧 NavigationRail、内容最大宽度 720 居中；从首页进入额度详情/消费记录/添加设备 → 预期是占位页，返回键/预测性返回手势（Android 14+ 开发者选项「预测性返回动画」）可返回且手势有跟手预览。
15. **首页数据（会话 4，必须真机真实账号）**：额度卡大字显示额度，下一行是「钱包 ¥… + 积分 …（≈¥…）」，底部只读 chip 是脱敏手机号（138****8000），整卡可点进额度详情；三张统计卡显示今日/本月/本年的 ¥ 金额 + 水量，点任一张进消费记录；信息图标弹出「水量按统一比例估算，不区分设备」等说明；整页**没有**刷新按钮、没有头像、没有账号切换。
16. **设备启停（会话 4，必须真机真实账号 + 实体设备）**：点某设备「启动」→ 按钮立刻禁用并显示「启动中」+ 进度，随后变「停止」，设备出水、原生前台通知出现；启动失败（如未完成用水登录）→ 底部 Snackbar 显示原生失败文案；点「停止」→ 按钮显示「停止中」再回「启动」，原生通知给出本次消费结果，首页额度/统计自动刷新（无需手动刷新）。
17. **设备菜单（会话 4，必须真机真实账号）**：右上角「⋮」→「设为默认」（当前默认项禁用）→ 预期该卡变成选中底色 + 图钉图标；「改别名」→ 输入新名称保存 → 列表名称更新（留空保存 → 恢复默认名称）；「删除」→ 二次确认 → 设备消失 + Snackbar「设备已从本地移除」+「撤销」→ 点撤销后设备回来、别名与默认设备恢复；接水中点删除 → 预期提示「请先停止接水，再删除设备」且设备仍在。
18. **登录失效（会话 4，模拟器可造）**：服务端 token 失效后下拉刷新首页 → 预期整页显示「登录已失效」+「去『我的』页」按钮；点按钮切到「我的」页；重新登录后回首页下拉刷新恢复数据。
19. **外观与无障碍（会话 4）**：浅色/深色/纯黑/动态取色开（Android 12+）下首页均正常（纯黑为 `#000000`）；系统字体放大到 200% → 首页与外壳不截断、不溢出；系统「移除动画」开启 → 骨架屏静止、页面转场明显缩短；TalkBack 下额度卡/统计卡/设备卡有完整标签，启动/停止按钮状态可读。

20. **我的页账号卡与空态（会话 5，真机/模拟器）**：登录后进入「我的」→ 当前账号卡显示首字母头像、脱敏手机号、用水/积分两个状态 Chip；未登录时显示「尚未完成用水登录」+ 说明 + 空态「添加账号」，设置分组仍可用。**首页不得出现账号切换**。
21. **添加账号（会话 5，必须真机 + 可收短信的手机号）**：我的 →「添加账号」→ 输入手机号 → 点刷新加载图形验证码（图片出现，焦点自动跳到「填写图形验证码」）→ 输入图形码 → 发送短信（按钮进入 60 秒倒计时，期间不可再次发送；手机收到短信）→ 输入短信码 → 完成用水登录 → 预期回到「我的」，新账号出现在列表并成为当前账号；首页额度卡账号标签变成新账号的脱敏手机号。
22. **重新登录用水 / 积分（会话 5，必须真机）**：对某账号点「用水登录」行的「重新登录」→ 预期登录页标题「重新完成用水登录」、默认选中「用水登录」并显示该账号脱敏手机号；返回后再点「积分登录」行的「重新登录」→ 预期标题「重新完成积分登录」、默认选中「积分登录」；各自完成验证码流程后只更新对应通道状态，另一通道凭据不被覆盖。
23. **切换账号一致性（会话 5，必须真机）**：在账号列表点另一个账号 → 该卡出现选中标记 + Snackbar「已切换当前账号」；切到首页 → 额度卡、统计与设备均来自新账号；切到任务页（会话 6 上线后）与桌面小部件/快捷磁贴 → 目标账号/设备与新账号一致（原生共享 `AccountStore`）。
24. **删除账号二次确认（会话 5）**：账号「⋮」→「删除账号」→ 弹出「删除账号？」并显示脱敏手机号；点「取消」→ 账号保留；再删并确认 → 账号移除、出现 Snackbar「账号已删除」；若删除的是当前账号 → 自动回退到剩余第一个账号（或空态）。
25. **外观（会话 5）**：我的 →「外观」→ 种子色：打开色板选「靛蓝」→ 全应用主色立即变化；动态取色：Android 12+ 可开/关（开启后提示主题色由系统壁纸决定；Android 12 以下应显示「当前系统不支持…」且开关禁用）；深色模式三档「跟随系统/浅色/深色」逐档切换；纯黑开关打开 → 背景为 `#000000`。杀掉进程重开 → 以上选择保留。
26. **水量显示与兑换比例（会话 5，真机/模拟器）**：我的 →「水量显示与兑换比例」→ 关闭「显示预估水量」→ 保存 → 首页统计与完成通知不再显示水量，设置分组摘要变「已隐藏预估水量」；金额输入 `0` → 保存 → 预期显示来自 Kotlin 的错误「请输入大于 0 的有效金额」且不退出页面；改 `0.2` / `500` → 保存成功 → 分组摘要变「¥0.2 对应 500 ml · 统一比例」；「恢复默认比例」→ 0.16 / 500。
27. **应用更新（会话 5，真机/模拟器）**：我的 →「应用更新」→ 确认「当前版本 v5.5.0」；点「检查更新」→ 显示「正在检查更新…」→ 有新版弹「发现新版本 vX」+ 更新内容 +「前往下载」（跳到系统浏览器）/「稍后」；无新版提示「当前已是最新正式版」；断网检查 → 显示「检查更新失败：…」且可重试。切换「自动检查更新」为「每次打开应用/每天一次/每周一次/关闭」→ 重开应用后按策略检查（关闭时不自动检查；仍有上次结果时下拉刷新可读策略）。**应用内不下载 APK**。
28. **登录表单（会话 5，模拟器可验证）**：登录页手机号键盘为电话键盘、验证码为数字键盘；粘贴 `138 0013 8000` 之类的文本 → 只保留数字；输错首位（如 2 开头）或不足 11 位 → 发送/登录按钮禁用并显示具体错误；空手机号点刷新 → 提示「请输入正确的手机号」；刷新图形码后焦点回到图形码输入框；发送短信后 60 秒内按钮显示倒计时且不可点；用 `adb logcat` 检索手机号/验证码 → 预期无日志输出。
29. **复制登录信息（会话 5，真机）**：账号「⋮」→「复制用水登录信息 / 复制积分登录信息」→ 先弹出「复制敏感登录信息？」确认 → 确认后 Snackbar「已复制敏感凭据」；粘贴到别处应得到 token（本清单不要求查看/记录 token），未登录通道的菜单项为禁用。
30. **我的页无障碍与宽屏（会话 5）**：系统字体 200% → 当前账号卡、账号卡（状态 Chip/重新登录按钮/菜单）、设置分组不截断不溢出；横屏/平板 ≥600dp → 内容最大宽度 720 居中；TalkBack 下当前账号卡、账号单选（selected）、状态 Chip、重新登录按钮、删除确认均有完整语义；触控目标 ≥48dp。

31. **任务页风险提示（会话 6，真机/模拟器）**：清空应用数据后进入「任务」→ 预期立即弹出「积分任务风险提示」，含三条风险与免责声明（逐字）；按返回键/点对话框外部 → 预期不关闭；点「我已阅读并确认」→ 弹窗关闭；杀进程重开再进任务页 → 预期不再弹出。
32. **任务页运行与通知栏一致（会话 6，必须真机 + 真实账号）**：至少 1 个已完成登录的账号 → 任务页显示「可运行账号 N 个」；点「运行今日任务」→ 按钮变「任务执行中」并禁用、显示进度条与逐账号当前任务，通知栏出现「积分任务进度」；运行中退到后台 1–2 分钟再回来 → 预期进度与逐账号状态继续/已更新（不是空白或从零开始）；结束后记录区按账号出现「时间 + 结果 + 已核验 +N 分」，与通知栏结果一致；「请求成功」与「已确认增加」分开显示，不出现「一定到账」措辞。
33. **任务页频控与失败（会话 6，必须真机 + 真实账号）**：连续运行至出现频率限制 → 预期运行记录显示核心原文（如「请求过于频繁，60秒后重试一次」「再次尝试仍被拒绝，跳过…」），状态卡显示「任务间隔 30 秒；受限后等 60 秒重试一次，仍受限则跳过。」；出现失败时状态卡显示「部分任务未完成或到账未确认」且不显示虚假成功；若通道返回 RATE_LIMITED（预留）→ Snackbar 显示原文 +「这是官方接口的频率限制…不会提高请求频率」。
34. **任务页后台恢复与账号切换（会话 6，真机）**：任务运行中切到「我的」再切回任务页 → 进度仍在；运行/结束后切换账号 → 任务页可运行账号数按新账号刷新（运行中的批次仍由原生继续）。
35. **任务页外观与无障碍（会话 6，模拟器/真机）**：浅色/深色/纯黑/动态取色下任务页对比度足够、状态卡与记录卡不破版；系统字体 200% → 状态卡/记录行/按钮不截断；横屏/平板 ≥600dp → NavigationRail + 内容限宽 720 居中；TalkBack 下运行按钮、进度、状态 Chip（已核验 +N 分）、失败图标均有可读语义。

36. **添加设备（会话 7，必须真机 + 相机/真实账号）**：首页「设备」右侧加号 → 添加设备页。点「扫码添加」首次应申请相机权限并拉起 Quickie 扫码；扫有效二维码 → 输入框自动填入原生归一化设备号，底部提示「已识别设备编号：…」；扫无效二维码 → 提示「二维码中未找到有效设备编号」。拒绝相机权限 → 底部弹窗含「去系统设置 / 重新尝试扫码 / 改为手动输入」；选「去系统设置」应打开本应用设置页。手动输入已存在设备号 → 保存后提示「该设备已在设备列表中，已设为控制中心默认设备」并返回首页；输入新设备号 → 提示「设备已保存」、返回首页且设备列表刷新并出现新设备；断网时设备列表读取失败显示原生错误 + 重试，仍可手动保存（保存失败给出明确文案）。
37. **钱包与充值（会话 7，必须真机 + 真实账号；真实支付由你决定）**：首页额度卡 → 额度详情 → 钱包段：wallet 余额与产品来自服务端；选择最小金额产品 →「充值 ¥…」→ 确认框显示钱包/金额 →「确认并前往支付宝」应拉起支付宝；取消支付 → 页面提示「已取消支付」且不出现「查询本次充值结果」；支付成功 → 提示「充值订单已付款」并刷新余额；若返回「充值订单尚未确认付款…」或核对失败 → 保留「查询本次充值结果」按钮，点击后按服务端状态显示已付款/失败/取消/待确认，不自动重复扣款。未完成用水登录时显示「需要用水登录」说明且不请求钱包。**不要由代理自动发起真实支付。**
38. **积分段与兑换（会话 7，必须真机 + 真实账号）**：额度详情 → 积分段：显示已获取可用积分合计与「N/M 个账号已获取」、每个账号可用/累计积分与最近记录；记录超过 8 条可「查看更多记录」，超过 20 条以服务端返回为准。选择兑换档位（100/1000 积分）→ 对话框输入份数：超过可用份数/非数字时确认按钮禁用并显示「请输入 1～N 之间的整数份数」；合法份数显示合计消耗积分与金额；确认后按原生结果提示兑换完成/待确认，并刷新钱包与积分。
39. **消费记录翻页（会话 7，必须真机 + 真实账号）**：首页任一统计卡 → 消费记录。顶部账号卡可切换（只列出完成用水登录的账号）；列表仅显示接水消费，金额与估算水量由核心结果展示；滚动到底点「加载更多账单」→ 追加下一页，页码/「已加载 N 页」/「已加载全部」状态正确；无记录 → 空态与原生说明；断网 → 第一页错误可重试，加载更多失败保留已有记录并可重试；展开「查看支付明细」→ 显示本次总花费与各支付渠道/积分抵扣拆分，失败可重试。
40. **三页外观与无障碍（会话 7，模拟器/真机）**：浅色/深色/纯黑/动态取色下三页均可读；系统字体 200% → 额度卡、钱包/产品卡、积分记录、消费记录、添加设备表单与对话框不截断不溢出；横屏/平板 ≥600dp → 内容限宽 720 居中；TalkBack 下钱包/产品选择（selected）、充值/查询按钮、积分记录、账单展开与账号切换均有可读语义；触控目标 ≥48dp。

41. **桌面小部件外观（会话 8，模拟器/真机）**：长按桌面 →「小部件」→「出水小部件」→ 拖到桌面。预期：卡片圆角 24dp、无描边；标题「出水控制」+ 水滴图标；主按钮为胶囊、填充主题色、白字「点击设置」；下方状态「未配置 · 点击设置」；内容垂直居中，不同尺寸（4×2 拉高/拉宽）不截断。**文案与旧版一致，数据仍来自当前账号/设备**。
42. **小部件深浅色与动态取色（会话 8，Android 12+）**：切系统深色 → 小部件卡片变深色、文字/按钮对比度足够；换系统壁纸色或「壁纸与样式」主题色 → 小部件按钮/通知强调色跟随系统色调（Android 11 及以下用应用种子色青蓝，仅预览/兜底）。
43. **小部件点击（会话 8，真机 + 真实账号）**：未配置时点整卡/按钮 → 打开 App 首页（无崩溃、无「Activity 不存在」）；已配置时点「启动设备」→ 按钮下方出现「设备启动中…」/「已有接水会话正在监测」/「启动失败，请稍后重试」，与旧版一致；App 已在后台时点小部件 → 直接回到 App 首页层级（不会停在额度详情等二级页）。
44. **快捷设置磁贴（会话 8，真机）**：下拉控制中心 → 编辑 → 添加「启动设备」磁贴；未配置时点击 → Toast「请先在 App 中登录并选择设备」并打开 App 首页；已配置时点击 → 设备启动、磁贴短暂显示「启动中…」约 1.2 秒后回到「启动设备」。磁贴图标随系统主题着色，浅/深色下均可见。
45. **通知点击（会话 8，真机 + 真实账号，冷/热各一次）**：触发起水/接水完成通知或任务进度通知 → 杀掉进程后点通知（冷启动）→ App 打开并落在首页（任务进度通知同样落首页，与原 ConfigActivity 行为一致）；App 停留在二级页时点通知（热启动）→ 回到首页层级；接水失败通知（recovery）→ 首页底部出现「控制中心出水失败，请检查用水登录信息、设备与签约状态」。通知小图标为水滴剪影，强调色为主题色。
46. **图标与启动页（会话 8，Android 12+ 真机）**：桌面/应用抽屉图标为圆形自适应图标（青蓝底白水滴），开启系统「主题图标」后变为单色 themed 图标；冷启动 App → 先显示主题色底 + 应用图标的系统启动页（深色模式为深色底），随后直接进入 Flutter 首页，无白屏闪烁。


