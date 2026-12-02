# 进度与交接

## 总览
- [x] 会话0 基线与勘察
- [x] 会话1 Flutter 宿主骨架
- [ ] 会话2 Pigeon 通道层
- [ ] 会话3 设计系统与主题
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

## 已知问题与风险
- 本机模拟器为 x86_64（`ro.product.cpu.abilist` 含 arm64-v8a 转译），arm64-only APK 可安装并启动（已验证进程存活、无崩溃）；真机（arm64）尚未验证。
- Flutter 模板 `gradle.properties` 自带 `android.newDsl=false` / `android.builtInKotlin=false`，会产生 AGP 弃用警告（模板默认，保留以兼容其 `android {}` DSL）。
- 通知/磁贴/小部件点击仍指向 `ConfigActivity` 占位类（未在 manifest 声明），会话 8 需接回 Flutter 路由。
- 原仓库存在未提交改动（含若干 Compose/测试文件），本次会话未触碰；`src/test/.../ui/DashboardUiStateFactoryTest.kt` 等 UI 测试未随迁移。

## 新增依赖/权限/组件清单（含理由）
- 依赖（均 CORE 所需，无 Compose/miuix/Quickie）：`androidx.core:core-ktx:1.17.0`、`org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2`、`com.android.tools:desugar_jdk_libs:2.1.5`；测试 `junit:junit:4.13.2`、`org.json:json:20250517`。Flutter 侧 `material_ui:1.12.0`（模板默认，替代已弃用的 `flutter/material`）。
- 权限：与原工程一致（9 项 + camera uses-feature）。构建自动注入 `com.water.widget.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`（AGP 为未导出 Receiver 自动添加，signature 级）。
- 组件：与原工程一致（AutoTaskReceiver、WaterWidgetProvider、WaterService、TaskForegroundService、WaterTileService；MainActivity 为 Flutter 启动 Activity）。构建自动注入 `androidx.startup.InitializationProvider`、`ProfileInstallReceiver`（androidx 库自带，后者受 `android.permission.DUMP` 保护）。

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
