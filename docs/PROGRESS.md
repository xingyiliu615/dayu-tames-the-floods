# 进度与交接

## 总览
- [x] 会话0 基线与勘察
- [x] 会话1 Flutter 宿主骨架
- [x] 会话2 Pigeon 通道层
- [x] 会话3 设计系统与主题
- [ ] 会话4 应用外壳 + 首页
- [ ] 会话5 我的 + 账号 + 登录
- [ ] 会话6 任务页
- [ ] 会话7 设备添加、额度详情（钱包/积分）、消费记录
- [ ] 会话8 原生周边（小部件/磁贴/通知/图标/启动页）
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

## 已知问题与风险
- 本机模拟器为 x86_64（`ro.product.cpu.abilist` 含 arm64-v8a 转译）。会话 3 复验：`--target-platform android-arm64` 的 debug APK 可安装，但启动时 `FlutterLoader` 在 `lib/x86_64` 找不到 `libflutter.so` 而崩溃；画廊改用含 x86_64 的 fat debug APK（`flutter build apk --debug`）验证。真机（arm64）尚未验证。
- Flutter 插件的 buildscript 会绕过工程镜像直连 `maven.google.com`；已在根 `android/build.gradle.kts` 注入镜像（D20），首次构建若仍慢需检查网络。
- Flutter 模板 `gradle.properties` 自带 `android.newDsl=false` / `android.builtInKotlin=false`，会产生 AGP 弃用警告（模板默认，保留以兼容其 `android {}` DSL）。
- 通知/磁贴/小部件点击仍指向 `ConfigActivity` 占位类（未在 manifest 声明），会话 8 需接回 Flutter 路由。
- 会话 2 为 bridge 重新引入支付宝 SDK 与 Quickie（原工程「仅 UI 需要」的依赖），Quickie bundled 含 ML Kit 模型使包体增大；release 混淆/包体在会话 9 复验。debug 构建已验证编译与运行。
- 会话 2 把 `MainActivity` 从 `FlutterActivity` 改为 `FlutterFragmentActivity`（为 ActivityResult API）；行为等价，但需真机复验启动与 insets 无回归。
- 原仓库存在未提交改动（含若干 Compose/测试文件），本次会话未触碰；`src/test/.../ui/DashboardUiStateFactoryTest.kt` 等 UI 测试未随迁移。

## 新增依赖/权限/组件清单（含理由）
- 依赖（均 CORE 所需，无 Compose/miuix/Quickie）：`androidx.core:core-ktx:1.17.0`、`org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2`、`com.android.tools:desugar_jdk_libs:2.1.5`；测试 `junit:junit:4.13.2`、`org.json:json:20250517`。Flutter 侧 `material_ui:1.12.0`（模板默认，替代已弃用的 `flutter/material`）。
- 依赖（会话 2 新增，bridge 的 Android 能力）：`com.alipay.sdk:alipaysdk-android:15.8.16`（B-017 支付宝充值，Dart 只拿结果）、`com.github.T8RIN.QuickieExtended:quickie-bundled:1.18.1`（B-014 扫码）+ JitPack 仓库（D7）。
- 依赖（会话 2 新增，Flutter）：`pigeon:^30.0.4`（dev，类型安全通道生成）、`flutter_riverpod:^3.0.0`（repository 的 Pigeon/Fake 切换）、`meta:^1.19.0`（Pigeon 生成代码 import meta）。
- 依赖（会话 3 新增，Flutter）：`dynamic_color:^2.1.0`（Android 12+ 动态取色）、`shared_preferences:^2.5.6`（主题设置持久化，独立键）。两者均为 pub.dev 稳定版，无新增权限。
- 权限：与原工程一致（9 项 + camera uses-feature），未新增权限。
- 组件：与原工程一致（AutoTaskReceiver、WaterWidgetProvider、WaterService、TaskForegroundService、WaterTileService；MainActivity 为 Flutter 启动 Activity，会话 2 改为继承 FlutterFragmentActivity）。Quickie 的 `QRScannerActivity` 已声明进 manifest（tools:replace 竖屏）。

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

## 你需要手动验证的清单（真机，逐条步骤与预期）

> 前提：真机安装 debug APK 并登录真实账号。Playground 只在 debug 构建可见；release 构建仍是占位页。以下「Playground」指 debug 启动后的 Bridge Playground。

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

