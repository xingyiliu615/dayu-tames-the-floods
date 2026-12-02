# CORE vs UI 文件分类（会话 0 勘察产物）

> 本清单是后续所有会话划分「复制 / 不复制 / 桥接」的唯一权威依据。勘察方法：逐一阅读 `src/main/java` 与 `src/main/kotlin` 下全部 59 个源文件（含 `ui/` 子包）。
> 「UI 框架 import」列标注该文件是否 import 了 Compose / miuix / Quickie（Quickie=io.github.g00fy2.quickie，扫码库）。

## 1. 分类标准

| 类别 | 定义 |
|---|---|
| **CORE** | 纯逻辑：API、签名、存储、任务规划与执行、解析、格式化等，无界面依赖 |
| **UI** | Activity 的界面部分、@Composable、ui 包的纯界面、主题、通用组件 |
| **ANDROID-COMPONENT** | Service、TileService、AppWidgetProvider、Receiver、通知 |
| **BOUNDARY** | 混合文件：Activity 里夹杂业务逻辑、ViewModel、含业务映射的 UiState 工厂 |

## 2. 统计

- CORE：27 个
- UI：11 个
- ANDROID-COMPONENT：6 个
- BOUNDARY：15 个
- 合计 59 个 ✓

## 3. 逐文件分类

### 3.1 Java（src/main/java/com/water/widget/）— 10 个

| 文件 | 分类 | UI 框架 import | 理由 |
|---|---|---|---|
| Account.java | CORE | — | 账户数据模型（token/设备/别名 JSON 序列化） |
| AccountStore.java | CORE | — | 多账户 SharedPreferences 存储 + 旧版迁移 |
| AppNotifications.java | ANDROID-COMPONENT | — | 通知渠道 + 通知构建；持有指向 `ConfigActivity` 的 PendingIntent |
| IlifeApi.java | CORE | — | 服务端 API 封装（登录/任务/设备/钱包/充值/积分） |
| Signer.java | CORE | — | 签名算法（依赖 BuildConfig 盐值） |
| UI.java | UI | — | 系统栏工具（状态栏/导航栏颜色），仅被 Activity 调用 |
| WaterApi.java | CORE | — | 出水逻辑门面（委托 IlifeApi + AccountStore） |
| WaterService.java | ANDROID-COMPONENT | — | 接水前台 Service（轮询消费流水）；import `ui.UsageHistoryStore` |
| WaterTileService.java | ANDROID-COMPONENT | — | 快捷设置磁贴 TileService；持有 `ConfigActivity` 引用 |
| WaterWidgetProvider.java | ANDROID-COMPONENT | — | 桌面小部件 AppWidgetProvider；持有 `ConfigActivity` 引用 |

### 3.2 根包 Kotlin（src/main/kotlin/com/water/widget/）— 29 个

| 文件 | 分类 | UI 框架 import | 理由 |
|---|---|---|---|
| AccountsActivity.kt | BOUNDARY | Compose | 账户管理 Activity，含网络探测/状态映射/剪贴板写（见 §4） |
| AccountExecutionPlanner.kt | CORE | — | 账户任务并发分通道规划 |
| AppUpdates.kt | CORE | — | 更新检查（HttpURLConnection + JSON 解析），无 UI |
| AppUpdateViewModel.kt | BOUNDARY | — | ViewModel：策略写 prefs + 网络检查映射（见 §4） |
| AutoTasks.kt | ANDROID-COMPONENT | — | 含 `AutoTaskReceiver`（BOOT_COMPLETED 等）+ 自动任务调度 |
| AutoTaskSchedule.kt | CORE | — | 下次自动任务时间计算（java.time） |
| ConfigActivity.kt | BOUNDARY | Compose | 主页 Activity，承载任务/积分/账单/设备等大量业务（见 §4） |
| DailySignInPlanner.kt | CORE | — | 每日签到规划 |
| DeviceAddActivity.kt | BOUNDARY | Compose+Quickie | 添加设备：内联 Compose 屏 + 扫码 + 保存校验（见 §4） |
| DeviceIdParser.kt | CORE | — | 设备编号解析/归一化 |
| LoginActivity.kt | BOUNDARY | Compose | 登录 Activity，网络登录/状态映射全在 Activity（见 §4） |
| LoginStatusStore.kt | CORE | — | 登录状态内存态（coroutines flow） |
| ScoreActivity.kt | BOUNDARY | Compose | 积分/账单页 Activity，网络与状态映射全在 Activity（见 §4） |
| TaskExecutionCoordinator.kt | CORE | — | 任务执行并发协调（租约） |
| TaskForegroundService.kt | ANDROID-COMPONENT | — | 积分任务前台 Service |
| TaskMissionPlanner.kt | CORE | — | 任务清单规划 |
| TaskNotificationTextFormatter.kt | CORE | — | 通知文本格式化；import `ui.TaskLogFormatter` |
| TaskRiskConsent.kt | CORE | — | 风险同意存储（SharedPreferences） |
| TaskRunRepository.kt | CORE | — | 任务运行仓库/归约器；import `ui.TaskLogFormatter` |
| ThemeSettings.kt | CORE | — | 主题偏好 SharedPreferences 存储 + isDark 纯计算 |
| TokenImportResolver.kt | CORE | — | Token 导入解析（inspect/resolve） |
| TokenTaskRateLimiter.kt | CORE | — | Token 任务限流 |
| TokenValidity.kt | CORE | — | Token 有效性枚举 |
| WalletActivity.kt | BOUNDARY | Compose+alipay | 钱包 Activity，内联 WalletScreen + 钱包/充值/兑换/支付宝（见 §4） |
| WalletModels.kt | CORE | — | 钱包/积分模型 + `ScoreExchangeParser`/`WalletResponseParser` |
| WaterConsumptionParser.kt | CORE | — | 消费流水解析 + `WaterBillParser` + `WaterConsumption` |
| WaterControlState.kt | CORE | — | 接水会话进程内状态（coroutines flow） |
| WaterEstimate.kt | CORE | — | 水量估算数据类 |
| WaterUsageSettings.kt | CORE | — | 用水量估算设置存储 |

### 3.3 ui/ 包 Kotlin（src/main/kotlin/com/water/widget/ui/）— 20 个

| 文件 | 分类 | UI 框架 import | 理由 |
|---|---|---|---|
| AccountsScreen.kt | UI | Compose | 纯 @Composable 账户屏 + DTO/maskToken 纯格式化 |
| AppUpdateDialogs.kt | UI | Compose | 纯 @Composable 更新设置/结果对话框 |
| AutoTaskSettings.kt | BOUNDARY | Compose | @Composable 内直接调度系统闹钟/权限（见 §4） |
| DashboardScreen.kt | UI | Compose | 纯 @Composable 主页三页签（仅风险确认门控写一次 prefs） |
| DashboardUiState.kt | BOUNDARY | — | UiState 工厂含业务聚合映射；其中 `WaterUsageUiState` 被 CORE 引用（见 §4） |
| DashboardViewModel.kt | BOUNDARY | — | ViewModel：stopDevice 网络 + selectAccount + publish 聚合（见 §4） |
| LoginScreen.kt | UI | Compose | 纯 @Composable 登录屏 |
| LoginUiState.kt | BOUNDARY | — | UiState 工厂：手机号校验/可发送/可登录（见 §4） |
| ScoreDashboardScreen.kt | UI | Compose | 纯 @Composable 积分/消费列表屏 |
| ScoreUiState.kt | BOUNDARY | — | UiState 工厂：JSON→UI 启发式解析（见 §4） |
| TaskLogFormatter.kt | CORE | — | 纯字符串/正则格式化（虽在 ui 包，被 CORE 引用） |
| TaskRiskDialog.kt | UI | Compose | 纯 @Composable 风险提示对话框 |
| TaskScreen.kt | UI | Compose | 纯 @Composable 任务屏 |
| TaskUiState.kt | BOUNDARY | — | UiState 工厂：可运行/双通道/汇总计算（见 §4） |
| UsageHistoryStore.kt | CORE | — | 用水历史 SharedPreferences 存储（虽在 ui 包，被 WaterService 引用） |
| WaterAdaptive.kt | UI | Compose | 通用响应式布局组件 |
| WaterBillUiState.kt | BOUNDARY | — | UiState 工厂：账单/消费 JSON 解析与过滤（见 §4） |
| WaterPullRefresh.kt | UI | Compose+miuix | 通用下拉刷新组件（包装 miuix PullToRefresh） |
| WaterTheme.kt | UI | Compose | 主题 tokens（配色/形状/间距/字体/动效） |
| WaterUsageSettings.kt（ui） | BOUNDARY | Compose | UI 组件内夹比例校验 + 核心 save（见 §4） |

## 4. BOUNDARY 文件业务逻辑行号明细

| 文件 | 业务逻辑位置 |
|---|---|
| AccountsActivity.kt | L93-110 refresh 映射；L112-133 checkLogins 网络探测 + LoginStatusStore.record；L135-140 凭据写剪贴板 |
| AppUpdateViewModel.kt | L30-33 setPolicy 写 prefs；L39-67 check 网络 + 失败映射 |
| AutoTaskSettings.kt | L31-46 AutoTasks 读/调度；L55-59 setTime+schedule；L68-72 setEnabled+schedule+通知权限；L79-89 精确闹钟/电池优化 Intent |
| ConfigActivity.kt | L132-138 恢复意图；L140-149 onResume 拉取；L169-204 任务启动与通知权限；L206-234 任务完成/切账号；L236-305 积分/钱包刷新；L307-375 账单同步；L381-423 设备编辑/移除/默认；L425-508 设备同步；L510-549 启停与 Widget 刷新 |
| DashboardUiState.kt | L51-110 `DashboardUiStateFactory.from`（账户/积分/钱包聚合）；L112-148 usageFrom 消费汇总；L150-170 金额/类型/登录态映射 |
| DashboardViewModel.kt | L107-135 stopDevice 网络 + WaterService 查询；L137-143 selectAccount；L145-189 publish 聚合映射 |
| DeviceAddActivity.kt | L72-88 saveDevice 校验 + AccountStore 写入；L121-129 扫码结果经 DeviceIdParser 映射 |
| LoginActivity.kt | L78-103 loadCaptcha；L105-134 sendSms；L136-204 doLogin/handleLoginResult/fetchUidAsync；L211 手机号校验 |
| LoginUiState.kt | L28-43 nextHint、`phone.matches(Regex("^1\\d{10}$"))`、canSendSms/canLogin |
| ScoreActivity.kt | L39-129 refreshScores/loadBillPage/loadBill/loadMoreBills 网络与状态映射 |
| ScoreUiState.kt | L38-69 from；L83-175 parseLogs/readScore/readIncome/readTitle 启发式解析 |
| TaskUiState.kt | L22-51 runnable/dual/canRun/summary 计算 |
| WalletActivity.kt | L112-465 钱包/充值/兑换/支付宝网络与状态；L533-538 SHA-256 账户键（L544-890 为内联 WalletScreen 界面） |
| WaterBillUiState.kt | L24-68 records/payment/consumption 的 JSON 解析、type=91/cata=6/status=3 过滤与金额校验 |
| WaterUsageSettings.kt（ui） | L70-74 金额/水量/比例校验；L51-52 WaterUsageSettings.save |

## 5. 关键交叉依赖（改造时的决策点）

- `WaterService.java`（ANDROID-COMPONENT）→ `ui.UsageHistoryStore`（CORE，ui 包内）→ `ui.DashboardUiState` 的 `WaterUsageUiState`。
- `TaskRunRepository.kt` / `TaskNotificationTextFormatter.kt`（CORE）→ `ui.TaskLogFormatter`（CORE，ui 包内）。
- `AppNotifications.java` / `WaterTileService.java` / `WaterWidgetProvider.java`（ANDROID-COMPONENT）→ `ConfigActivity.class` + `ConfigActivity.EXTRA_OPEN_WATER_RECOVERY`（BOUNDARY/UI）。

## 6. 资源清单（随核心/组件复制的资源）

| 路径 | 用途 |
|---|---|
| res/drawable/ic_launcher.xml | 应用图标 |
| res/drawable/ic_water_drop.xml | 通知 smallIcon、磁贴 icon、小部件布局 |
| res/drawable/widget_card_bg.xml | 小部件卡片背景 |
| res/drawable/btn_start_gradient.xml | 小部件按钮背景 |
| res/layout/widget_water.xml | 小部件布局（WaterWidgetProvider） |
| res/xml/widget_info.xml | 小部件配置（manifest appwidget.provider） |
| res/values/strings.xml | app_name「出水小部件」等 |
| res/values/colors.xml、system_bars.xml、styles.xml | widget 配色 / AppTheme |
| res/values-night/{colors,styles,system_bars}.xml、values-v27/styles.xml、values-night-v27/styles.xml | 夜间与版本化主题 |

不复制：`drawable/ic_scan_device.xml`、`drawable-nodpi/reward_afdian.jpg`（仅 UI 引用）。
