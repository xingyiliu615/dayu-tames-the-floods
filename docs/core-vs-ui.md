# CORE vs UI 文件分类（会话 0 勘察产物）

> 本清单是后续所有会话划分「复制 / 不复制 / 桥接」的唯一权威依据。任何后续会话不得凭记忆重划。
> 勘察方法：逐一阅读 `src/main/java` 与 `src/main/kotlin` 下全部 59 个源文件（含 `ui/` 子包），依据 import 与顶层声明归类。

## 1. 分类标准

| 类别 | 定义 | 会话 1 处置 |
|---|---|---|
| **CORE** | 网络、签名、账号、任务、存储、桌面小部件、快捷设置磁贴、前台服务、通知、解析等纯业务/非 UI 逻辑；不 import Compose / miuix / Quickie，也不是 ComponentActivity/ViewModel | 原样复制到 `flutter_app/android/app/src/main/`，包名与内容不变 |
| **CORE 依赖（ui 包纯逻辑）** | 位于 `com.water.widget.ui` 包，但无任何 Compose/miuix/quickie import，且被 CORE 文件硬引用（不复制则 CORE 无法编译） | 原样复制（保持 `ui` 包名），内容不变 |
| **UI** | import Compose / miuix / Quickie，或 ComponentActivity 子类，或含 `@Composable`，或纯系统栏工具 | 不复制 |
| **BOUNDARY** | 纯逻辑但本质是「核心数据 → UI 呈现」的桥接：AndroidX ViewModel、UiState 数据类/工厂、格式化器 | 会话 1 不复制，登记后留给会话 2 |

## 2. 分类统计

- CORE（复制）：30 个（Java 9 + 根包 Kotlin 21）
- CORE 依赖（ui 包纯逻辑，必须随 CORE 复制）：3 个
- CORE 依赖（根包 formatter，被前台服务硬引用）：1 个
- UI（不复制）：19 个
- BOUNDARY（不复制，会话 2）：6 个
- 合计 59 个 ✓

## 3. 逐文件分类

### 3.1 Java（src/main/java/com/water/widget/）— 10 个

| 文件 | 类别 | 说明 |
|---|---|---|
| Account.java | CORE | 账户数据模型（token/设备/别名 JSON 序列化） |
| AccountStore.java | CORE | 多账户 SharedPreferences 存储 + 旧版迁移 |
| AppNotifications.java | CORE ⚠️ | 通知渠道与通知构建；**引用 Compose 的 `ConfigActivity`**（见 §4） |
| IlifeApi.java | CORE | 服务端 API 封装（登录/任务/设备/钱包/充值）；引用 `ScoreExchangeParser`(WalletModels)、`TokenValidity`（均为 CORE） |
| Signer.java | CORE | 签名算法（依赖 BuildConfig 盐值） |
| UI.java | UI | 系统栏工具（状态栏/导航栏颜色），仅被 Compose Activity 调用 |
| WaterApi.java | CORE | 出水逻辑门面（委托 IlifeApi + AccountStore） |
| WaterService.java | CORE ⚠️ | 接水前台服务；**import `ui.UsageHistoryStore`**（见 §4） |
| WaterTileService.java | CORE ⚠️ | 快捷设置磁贴；**引用 Compose 的 `ConfigActivity`**（见 §4） |
| WaterWidgetProvider.java | CORE ⚠️ | 桌面小部件 Provider；**引用 Compose 的 `ConfigActivity`**（见 §4） |

### 3.2 根包 Kotlin（src/main/kotlin/com/water/widget/）— 29 个

**UI（6 个 Activity，不复制）**：AccountsActivity、ConfigActivity、DeviceAddActivity、LoginActivity、ScoreActivity、WalletActivity。

**CORE（21 个，复制）**：

| 文件 | 说明 |
|---|---|
| AccountExecutionPlanner.kt | 账户任务并发分通道规划（并查集） |
| AppUpdates.kt | 版本更新检查（网络+解析）；引用 `BuildConfig.VERSION_NAME` |
| AutoTasks.kt | 自动任务编排 + `AutoTaskReceiver`（manifest 已注册）；经 `AppNotifications.openApp` 间接引用 `ConfigActivity` |
| AutoTaskSchedule.kt | 下次自动任务时间计算（java.time） |
| DailySignInPlanner.kt | 每日签到规划 |
| DeviceIdParser.kt | 设备 ID 解析 |
| LoginStatusStore.kt | 登录状态内存态（coroutines flow） |
| TaskExecutionCoordinator.kt | 任务执行协调（并发租约） |
| TaskForegroundService.kt | 积分任务前台服务；引用 `TaskNotificationTextFormatter` + `AppNotifications` |
| TaskMissionPlanner.kt | 任务清单规划 |
| TaskRiskConsent.kt | 任务风险同意存储（SharedPreferences） |
| TaskRunRepository.kt | 任务运行仓库/归约器；**import `ui.TaskLogFormatter`**（见 §4） |
| ThemeSettings.kt | 主题偏好存储 + isDark 纯计算（无 Compose） |
| TokenImportResolver.kt | Token 导入解析 |
| TokenTaskRateLimiter.kt | Token 任务限流 |
| TokenValidity.kt | Token 有效性枚举 |
| WalletModels.kt | 钱包/积分模型 + `ScoreExchangeParser`（被 IlifeApi 引用） |
| WaterConsumptionParser.kt | 消费流水解析 + `WaterBillParser` + `WaterConsumption` |
| WaterControlState.kt | 接水会话进程内状态（coroutines flow） |
| WaterEstimate.kt | 水量估算数据类 |
| WaterUsageSettings.kt | 用水量估算设置存储 |

**CORE 依赖（根包 formatter，1 个，复制）**：

| 文件 | 说明 |
|---|---|
| TaskNotificationTextFormatter.kt | 通知文本格式化器；被 CORE `TaskForegroundService` 硬调用，必须随 CORE 复制；**import `ui.TaskLogFormatter`** |

**BOUNDARY（1 个，不复制，会话 2）**：

| 文件 | 说明 |
|---|---|
| AppUpdateViewModel.kt | `AndroidViewModel` + UiState；引用 `BuildConfig.VERSION_NAME`、`AppUpdates` |

### 3.3 ui/ 包 Kotlin（src/main/kotlin/com/water/widget/ui/）— 20 个

**UI（12 个，不复制）**：AccountsScreen、AppUpdateDialogs、AutoTaskSettings、DashboardScreen、LoginScreen、ScoreDashboardScreen、TaskRiskDialog、TaskScreen、WaterAdaptive、WaterPullRefresh、WaterTheme、WaterUsageSettings。

**CORE 依赖（ui 包纯逻辑，3 个，必须随 CORE 复制，保持 `ui` 包名）**：

| 文件 | 说明 | 被谁引用 |
|---|---|---|
| TaskLogFormatter.kt | 纯字符串/正则格式化器，零 Compose import | `TaskRunRepository`（CORE）、`TaskNotificationTextFormatter` |
| UsageHistoryStore.kt | 用水历史存储（SharedPreferences 合并）；零 Compose import | `WaterService`（CORE） |
| DashboardUiState.kt | 定义 `WaterUsageUiState`（被 UsageHistoryStore 引用）等 UiState 数据类 + 工厂；零 Compose import | `UsageHistoryStore` |

**BOUNDARY（5 个，不复制，会话 2）**：

| 文件 | 说明 |
|---|---|
| DashboardViewModel.kt | `AndroidViewModel` |
| LoginUiState.kt | UiState 数据类 + 工厂 |
| ScoreUiState.kt | UiState 数据类 + 工厂 |
| TaskUiState.kt | UiState 数据类 + 工厂 |
| WaterBillUiState.kt | UiState 工厂 |

## 4. 关键交叉依赖（会话 1 必须处理的决策点）

以下 CORE 文件引用了「UI 层 / ui 包」内容。**这些不是 `import Compose/miuix/Quickie`，但会阻碍「只复制 CORE 即可编译」，需在进入会话 1 前确定处置方案。**

### 4.1 CORE → `ui` 包纯逻辑类（无 Compose，可直接复制解决）

| CORE 文件 | 引用目标（ui 包） | 传递依赖 |
|---|---|---|
| WaterService.java | `ui.UsageHistoryStore` | → `ui.DashboardUiState`（`WaterUsageUiState`）+ `WaterEstimate` + `WaterUsageSettings`（后两者为 CORE） |
| TaskRunRepository.kt | `ui.TaskLogFormatter` | 无 |
| TaskNotificationTextFormatter.kt（随 CORE 复制） | `ui.TaskLogFormatter` | 无 |

> **结论**：`TaskLogFormatter.kt`、`UsageHistoryStore.kt`、`DashboardUiState.kt` 三个「ui 包纯逻辑」文件必须随 CORE 一起复制（保持 `com.water.widget.ui` 包名与内容不变），CORE 才能编译。它们不含任何 Compose/miuix/quickie。

### 4.2 CORE → Compose Activity（`ConfigActivity`，需 stub/桥接）

| CORE 文件 | 引用点 | 用途 |
|---|---|---|
| AppNotifications.java | `new Intent(context, ConfigActivity.class)` + `ConfigActivity.EXTRA_OPEN_WATER_RECOVERY` | 通知点击「打开 App」 |
| WaterTileService.java | `new Intent(this, ConfigActivity.class)` + `ConfigActivity.EXTRA_OPEN_WATER_RECOVERY` | 磁贴未配置时「打开 App」 |
| WaterWidgetProvider.java | `new Intent(context, ConfigActivity.class)` | 小部件未配置时「打开 App」 |
| AutoTasks.kt / TaskForegroundService.kt | 经 `AppNotifications.openApp()` 间接 | 任务通知点击「打开 App」 |

- `ConfigActivity.EXTRA_OPEN_WATER_RECOVERY = "com.water.widget.EXTRA_OPEN_WATER_RECOVERY"`（`const val`，Java 侧可 `ConfigActivity.EXTRA_OPEN_WATER_RECOVERY` 直接访问）。
- `ConfigActivity` 是 Compose 启动 Activity，按任务要求**会话 1 不复制、manifest 不声明**。但 CORE 有 3 个文件直接持有 `ConfigActivity.class` 字面量，没有该类则无法编译。
- **需要决策**（见下方「需你确认」）：会话 1 是否新增一个最小占位 `ConfigActivity`（纯 `Activity` 空实现 + 同名常量，不写 manifest，仅保证编译；真实「打开 App → Flutter 页」路由留会话 8）。这会在 `bridge` 包之外新增一个 `com.water.widget.ConfigActivity` 占位类。

## 5. 随 CORE 复制的资源清单

| 路径 | 用途 | 引用方 |
|---|---|---|
| res/drawable/ic_launcher.xml | 应用图标 | manifest `android:icon` |
| res/drawable/ic_water_drop.xml | 水滴图标 | 通知 smallIcon、磁贴 icon、小部件布局 |
| res/drawable/widget_card_bg.xml | 小部件卡片背景 | widget_water.xml |
| res/drawable/btn_start_gradient.xml | 小部件按钮背景 | widget_water.xml |
| res/layout/widget_water.xml | 小部件布局 | `R.layout.widget_water`（WaterWidgetProvider） |
| res/xml/widget_info.xml | 小部件配置 | manifest `android:appwidget.provider` |
| res/values/strings.xml | `app_name` 等 | manifest `android:label` |
| res/values/colors.xml | widget 配色 | widget 布局/主题 |
| res/values/system_bars.xml | `system_bar` 颜色 | styles.xml |
| res/values/styles.xml | `AppTheme` | manifest `android:theme` |
| res/values-night/{colors,styles,system_bars}.xml | 夜间配色/主题 | 同上 |
| res/values-v27/styles.xml、res/values-night-v27/styles.xml | 版本化主题 | 同上 |

**不复制**：`drawable/ic_scan_device.xml`、`drawable-nodpi/reward_afdian.jpg`（仅被 Compose UI 引用）。

## 6. 单元测试对应关系

随 CORE 复制、需要在新工程运行通过的单元测试（`src/test/kotlin/com/water/widget/`）将在会话 1 按「CORE 对应测试」原则筛选；UI 层测试（`ui/*FactoryTest`、androidTest）不复制。
