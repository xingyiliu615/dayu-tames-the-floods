# 功能对齐（Parity）审计报告 · F0

> 审计对象：迁移前的 Jetpack Compose 工程（`legacy/`）与当前 Flutter 工程（`flutter_app/`）。
> 审计范围：仓库根 `README.md`「## 功能」11 条 bullet 与「## 积分任务风险」段落，以及迁移前的 6 个 Activity、9 个 Composable 屏/对话框/设置组件。
> 本报告只做取证与结论，**不修复任何缺口**，不修改任何源码。

## 0. 方法学

### 0.1 取证步骤

1. 读 `README.md`「## 功能」与「## 积分任务风险」，把 11 条 bullet 与 1 段风险提示作为功能基线（A 部分）。
2. 逐文件读 `legacy/src/main/kotlin/com/water/widget/` 下的 Activity 与 `ui/` 下的 Composable，只记录**用户能点到/看到**的东西：按钮、菜单项、对话框、空态、错误/成功提示、权限引导、状态徽标（B 部分）。
3. 在 Dart 侧逐个找入口：先读 `flutter_app/lib/app/app_routes.dart`（命名路由表）与 `app_shell.dart`（三页签外壳），再按页签进入 `lib/features/**` 的具体页面/组件，确认入口是否存在、文案与数据来源是否一致。
4. 文案与行为以代码为准（`lib/l10n/strings*.dart`、各 `*_controller.dart`），不采信 `docs/PROGRESS.md` 的表格；`PROGRESS.md`「会话 9」只用于交叉比对，发现两处不一致时以代码为准。
5. 平台侧能力（通知、小部件、磁贴、支付宝、扫码）核对 `flutter_app/android/app/src/main/**` 中的 Kotlin/Java 与 Pigeon 契约；判定「新工程是否有 UI 调用」时，同时查 `lib/**` 与 `pigeons/bridge_api.dart`。
6. 每条状态都必须落到 `文件:行`；无法从代码确认的写「需人工复核」，不猜测。

### 0.2 路径缩写

| 缩写 | 实际路径 |
|---|---|
| `L/` | `legacy/src/main/kotlin/com/water/widget/` |
| `F/` | `flutter_app/lib/` |
| `FA/` | `flutter_app/android/app/src/main/kotlin/com/water/widget/` |
| `FAJ/` | `flutter_app/android/app/src/main/java/com/water/widget/` |

路由：命名路由只有 `/quota-detail`、`/consumption`、`/add-device`（`F/app/app_routes.dart:13-22`）；登录、外观、自动任务、水量、更新、关于等二级页用 `Navigator.push(MaterialPageRoute)`，**没有命名路由**，下文写「push」。

### 0.3 状态定义

| 状态 | 定义 |
|---|---|
| `完整` | 新工程存在对应入口，且行为/数据来源与原文一致（仅视觉重排、组件替换不算差异）。 |
| `缺失` | 新工程没有对应入口或对应能力（包括：能力只在 Kotlin 侧存在但没有任何 UI 调用）。 |
| `行为不同` | 有入口，但行为、文案、校验时机、数据来源或入口层级与原文不一致。 |
| `需人工复核` | 代码无法判定（例如需要真机、真实账号或历史版本才能确认）。按用户要求，未猜测；此类条目在「状态」列保留三值之一，并在「差异说明」列末尾标注「**需人工复核**」。 |

刻意差异（由既有决定记录确认，**不算缺陷**，但仍如实列出并标注「刻意」）：

- D14 旧主题键（`appearance_settings`）不迁移，Flutter 用 `flutter.theme.*`。
- D22 无逐设备冷/热图标（核心无该属性）。
- D28 重新登录不预填完整手机号。
- D39 钱包/积分合并到额度详情，接水消费独立成消费记录页。
- D61 支持开发者只保留爱发电主页链接（二维码海报未复制）。
- 未登录首页为整页空态。
- 无应用内 APK 下载/安装（原实现也只有跳浏览器）。

### 0.4 已核实的关键事实（用于 C 部分定级）

- `StatsApi.refreshRecentWaterBills`（原账单补齐）在 Dart 侧**只有** repository 定义与契约测试，**没有任何页面调用**：`F/data/repositories/stats_repository.dart:22`，`flutter_app/test/data/repositories_contract_test.dart:369`；`F/features/**` 内无匹配。
- `WidgetRefresh.request` 只有 3 个调用点（设备新增/删除/设为默认）：`FA/bridge/DeviceApiImpl.kt:87,107,120`；小部件 `updatePeriodMillis="0"`（`flutter_app/android/app/src/main/res/xml/widget_info.xml:7`）。
- 通知权限申请已接回：`FA/bridge/BridgePermissions.kt:36-46`，调用点 `FA/bridge/DeviceApiImpl.kt:136-138`、`FA/bridge/TaskApiImpl.kt:38-42`、`FA/bridge/SettingsApiImpl.kt:82-84`。

---

## A. README 功能清单逐条核对

| # | README 功能（原文摘要） | 新入口（Dart 页面/路由） | 状态 | 证据（原代码 → Dart/Kotlin 位置） |
|---|---|---|---|---|
| A1 | 饮水设备一键启动/停止，接水结束后通知本次消费与估算水量 | `F/features/home/widgets/home_device_tile.dart`（首页页签，无命名路由）；通知由原生 `WaterService`/`AppNotifications` 构建 | 完整 | `L/ConfigActivity.kt:510-543`（启动校验与结果）、`FAJ/WaterService.java:296`、`FA/WaterConsumptionParser.kt:34-35`（「本次消费 … · 水量约 …」）；`F/features/home/widgets/home_device_tile.dart:164-188`、`F/features/home/home_controller.dart:201-244` |
| A2 | 自动同步设备名称，支持设备别名、快捷移除和控制中心默认设备切换 | `F/features/home/home_controller.dart:113-137`（同步）、`F/features/home/home_page.dart:231-280`（别名/删除）、`F/features/home/widgets/home_device_tile.dart:107-120`（设为默认） | 完整 | `L/ConfigActivity.kt:431-508`（fetchDevices/applyDeviceSyncResult）、`:381-409`（别名/移除）、`:411-423`（默认设备）；`F/features/home/home_controller.dart:270-337`、`F/features/home/home_page.dart:223-280` |
| A3 | 短信登录与账户管理，分别检测用水与积分登录状态，支持重新验证对应端 | `F/features/login/login_page.dart`（push）；`F/features/me/me_page.dart:145-163` + `F/features/me/widgets/account_tile.dart` | 完整 | `L/LoginActivity.kt:136-192`、`L/AccountsActivity.kt:112-133`（两端检测）、`L/ui/AccountsScreen.kt:231-287`；`F/features/me/widgets/account_tile.dart:131-143`（两状态 Chip）、`:224-227`（分通道重新登录）、`:152-156`（检查状态） |
| A4 | 查看校园钱包余额、通过支付宝充值，并核对服务端充值订单 | `F/features/quota/quota_page.dart`（`/quota-detail`）→ `F/features/quota/widgets/wallet_section.dart` | 完整 | `L/WalletActivity.kt:112-188`（钱包）、`:338-424`（支付宝）、`:426-465`（订单核对）、`:633-643`（待核对按钮）；`F/features/quota/widgets/wallet_section.dart:89-99,150-160`、`F/features/quota/wallet_controller.dart:294-320` |
| A5 | 扫描二维码或手动添加设备编号 | `F/features/device_add/add_device_page.dart`（`/add-device`） | 完整 | `L/DeviceAddActivity.kt:112-209`、`:72-88`（保存）；`F/features/device_add/add_device_page.dart:77-136,214-233`、`FA/bridge/DeviceApiImpl.kt:79-88` |
| A6 | 每日签到、积分任务与按账号分组的执行记录，通知栏显示进度及已核验积分变化 | `F/features/tasks/tasks_page.dart`（任务页签）；通知/执行由原生 `TaskForegroundService` | 完整 | `L/ui/TaskScreen.kt:82-239`、`FA/TaskForegroundService.kt:612` 起（通知）；`F/features/tasks/tasks_page.dart:128-231`、`F/features/tasks/widgets/task_status_card.dart`、`task_record_card.dart` |
| A7 | 自动任务：每天按设定时间触发全部账号签到与积分任务，可授权精确闹钟、忽略电池优化 | `F/features/me/auto_task_page.dart`（我的 → 自动任务，push） | 完整 | `L/ui/AutoTaskSettings.kt:51-93`、`L/AutoTasks.kt:58`；`F/features/me/auto_task_page.dart:98-217`、`FA/bridge/SettingsApiImpl.kt:67-95` |
| A8 | 本地优先的今日/本月/本年消费统计，支持按账号翻页查看消费记录 | `F/features/home/widgets/home_metrics_section.dart`；`F/features/consumption/consumption_page.dart`（`/consumption`） | 行为不同 | 统计卡读的是原生本地账本（`FA/bridge/AccountApiImpl.kt:69-70`），但原工程「每次回前台/切账号/刷新都补齐最近 20 笔账单明细写入账本」的 `refreshRecentWaterBills`（`L/ConfigActivity.kt:145,231,244,319-375`）在新工程**没有任何 Dart 调用**（仅 `F/data/repositories/stats_repository.dart:22` 与契约测试）。分页与账号筛选本身完整：`F/features/consumption/consumption_controller.dart:107-158`、`FA/bridge/StatsApiImpl.kt:45-83` |
| A9 | 可隐藏预估水量或自定义金额与水量的统一兑换比例（不区分账号与设备） | `F/features/me/water_usage_page.dart`（我的 → 水量显示与兑换比例，push） | 完整 | `L/ui/WaterUsageSettings.kt:38-126`、`L/WaterUsageSettings.kt`（核心）；`F/features/me/water_usage_page.dart:76-206`、`FA/bridge/SettingsApiImpl.kt:30-49` |
| A10 | 桌面小部件、设备启动快捷设置磁贴 | 原生 `WaterWidgetProvider` / `WaterTileService`（点击回 Flutter 首页/对应页签） | 行为不同 | 能力与文案未变（`FAJ/WaterWidgetProvider.java`、`FAJ/WaterTileService.java`），但小部件刷新时机变少：原 `L/ConfigActivity.kt:147`（onResume）、`:233`（切换账号）、`:507`（设备同步后）都会 `updateWidgets()`；新工程只在设备增/删/设为默认后触发（`FA/bridge/DeviceApiImpl.kt:87,107,120`），且 `widget_info.xml:7` 的 `updatePeriodMillis="0"` 表示系统不会周期性刷新 |
| A11 | 浅色、深色和跟随系统的显示模式 | `F/features/me/appearance_page.dart`（我的 → 外观，push） | 完整 | `L/ui/DashboardScreen.kt:1052-1099`（外观对话框）、`L/ThemeSettings.kt`；`F/features/me/appearance_page.dart:84-117`（系统/浅色/深色 + 纯黑）、`F/app/app.dart:32-38` |
| A12 | 「积分任务风险」段落：首次进入积分任务页需阅读并确认风险提示 | `F/features/tasks/widgets/task_risk_dialog.dart` + `F/features/tasks/tasks_page.dart:257-297` | 完整 | `L/ui/TaskRiskDialog.kt:20-44`、`L/ui/DashboardScreen.kt:324-330`、`L/TaskRiskConsent.kt`；`F/features/tasks/widgets/task_risk_dialog.dart:23-78`、`F/features/tasks/tasks_page.dart:257-297`、`FA/bridge/TaskApiImpl.kt:25-31` |

A 部分小计：**完整 10 / 缺失 0 / 行为不同 2**（共 12 行）。

---

## B. 逐 Activity / Composable 用户可见功能

### B.1 `ConfigActivity.kt`（Activity 层反馈：Toast、权限、恢复提示）

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| Android 13+ 通知运行时权限申请；拒绝后提示「未开启通知权限，功能仍会运行，但通知栏不会显示进度」 | 原生 `BridgePermissions`，启动设备/启动任务成功后与开启自动任务时触发 | 完整 | `L/ConfigActivity.kt:55-62,193-204` → `FA/bridge/BridgePermissions.kt:36-46`、`FA/bridge/DeviceApiImpl.kt:136-138`、`FA/bridge/TaskApiImpl.kt:38-42`、`FA/bridge/SettingsApiImpl.kt:82-84` |
| 控制中心出水失败时打开应用，提示「控制中心出水失败，请检查用水登录信息、设备与签约状态」 | `F/app/app_shell.dart:84-90`（SnackBar） | 完整 | `L/ConfigActivity.kt:132-138` → `F/l10n/strings.dart:25`（逐字沿用） |
| 切换账号提示「已切换到 <账号>」；账号不存在时「账号不存在」 | `F/features/me/me_page.dart:220-225` | 行为不同 | 文案改为「已切换当前账号」（`F/l10n/strings_me.dart:36`），不再带账号名；失败文案为「切换账号失败：…」。原 `L/ConfigActivity.kt:224-234` |
| 保存设备别名提示「设备名称已保存」 | `F/features/home/home_page.dart:231-259` | 完整 | `L/ConfigActivity.kt:381-388` → `F/l10n/strings.dart:60-61`（另补「已恢复默认名称」） |
| 移除设备提示「设备已从本地移除」「本地已移除，服务器收藏未同步」；接水中拦截「请先停止接水，再移除设备」 | `F/features/home/home_page.dart:261-280`、`F/features/home/home_controller.dart:302-337` | 完整 | `L/ConfigActivity.kt:390-409` → `FA/bridge/DeviceApiImpl.kt:98-111`、`F/l10n/strings.dart:62-66`；新增「撤销（仅恢复本地记录）」 |
| 设为控制中心默认设备提示「已设为控制中心默认设备」；已是默认时「已是控制中心默认设备」 | `F/features/home/widgets/home_device_tile.dart:107-120` + `F/features/home/home_controller.dart:246-268` | 完整 | 原文 `L/ConfigActivity.kt:411-423`；新工程在菜单里把「设为默认」置灰（`enabled: !isDefault`），因此「已是默认」Toast 不再出现，能力等价 |
| 设备同步反馈：「正在同步设备…」「已同步 N 台设备」「暂无已收藏设备」「同步失败：…」 | 下拉刷新触发同步（`F/features/home/home_controller.dart:113-137`）；失败显示 `InlineErrorNotice` | 行为不同 | 原文 `L/ConfigActivity.kt:431-508` 的 4 类 Toast 全部消失，只剩失败时的行内提示；成功无「已同步 N 台设备」反馈 |
| 启动设备前校验：「请先登录」「请用同一手机号再次短信登录，并选择用水登录」「请先选择设备」「已有接水会话正在监测，请勿重复启动」「设备启动失败，请稍后重试」 | `F/features/home/home_controller.dart:201-221` + SnackBar（`home_page.dart:284-299`） | 完整 | `L/ConfigActivity.kt:510-543` → `FA/bridge/DeviceApiImpl.kt:123-146`（文案逐字） |
| 首页「刷新」按钮（顶栏刷新图标） | 仅下拉刷新 | 行为不同 | 原文 `L/ConfigActivity.kt:236-247` + `L/ui/DashboardScreen.kt:414-418`；新仅 `F/features/home/home_page.dart:72-73` 的 `RefreshIndicator`，无按钮 |
| 回前台自动刷新额度/统计/设备 | `F/features/home/home_page.dart:46-58`（2 秒去抖） | 完整 | `L/ConfigActivity.kt:140-149` → `F/features/home/home_page.dart:46-58`、`F/features/home/home_controller.dart:58-138` |
| 「补齐近期消费记录」的同步说明（「正在补齐近期消费记录…」「近期账单已同步」「部分记录未同步，下拉可重试」「仅统计已获取的记录」） | 无（`StatsApi.refreshRecentWaterBills` 无任何页面调用） | 缺失 | 原文 `L/ConfigActivity.kt:326,331,336,358`；新工程侧栏说明恒为 `WaterUsageUiState.syncNote` 默认值「仅统计已获取的记录」（`FA/ui/DashboardUiState.kt:38`），回填逻辑在 `FA/bridge/StatsApiImpl.kt:19-43` 但 Dart 侧无调用（`F/data/repositories/stats_repository.dart:22`） |

### B.2 `ui/DashboardScreen.kt`（控制/任务/我的三页签 + 全部对话框）

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 三页签「控制 / 任务 / 我的」+ 顶栏标题「饮水控制中心 / 积分任务 / 我的」 | `F/app/app_shell.dart:19,171-196`（首页/任务/我的）+ 各页 AppBar | 完整 | `L/ui/DashboardScreen.kt:105-109,412` → `F/app/app_shell.dart:177-193`、`F/features/home/home_page.dart:66`（首页标题沿用「饮水控制中心」）；任务页标题为「任务」 |
| 顶栏「刷新」图标（仅控制页） | 无 | 行为不同 | `L/ui/DashboardScreen.kt:414-418`；下拉刷新替代（`F/features/home/home_page.dart:72-73`） |
| 顶栏账号图标（我的页：切换账号/登录） | 我的页账号列表（唯一入口） | 完整 | `L/ui/DashboardScreen.kt:419-426,469-474` → `F/features/me/me_page.dart:145-163`；入口从顶栏收敛到列表 |
| 额度卡：可用额度、构成说明、未登录文案「登录后查看额度与消费统计」 | `F/features/home/widgets/home_quota_card.dart` | 完整 | `L/ui/DashboardScreen.kt:500-529` → `F/features/home/widgets/home_quota_card.dart:22-97`、`F/l10n/strings.dart:30-34` |
| 消费统计：今日/本月/本年 金额 + 水量 | `F/features/home/widgets/home_metrics_section.dart:22-89` | 完整 | `L/ui/DashboardScreen.kt:951-979` → 同上；三张卡都进消费记录页（原文无点击） |
| 「水量按统一比例估算，不区分设备」+ 同步说明（InfoCard subtitle） | 信息图标弹窗「统计说明」 | 行为不同 | 原文 `L/ui/DashboardScreen.kt:952,958-961`；新把说明移到弹窗（`F/features/home/widgets/home_metrics_section.dart:91-106`），页面上不再常驻显示 |
| 设备分区：「设备」标题、「N 台 · 点击卡片选择控制中心设备」、「暂无设备」 | `F/features/home/widgets/home_device_section.dart:44-81` | 行为不同 | 原文 `L/ui/DashboardScreen.kt:568-579`；新无设备台数、无「点击卡片选择默认设备」提示，空态改为「还没有设备／点击「设备」右侧的加号…」（`F/l10n/strings.dart:49-50`） |
| 「同步设备」图标按钮 | 无（下拉刷新内自动同步） | 行为不同 | `L/ui/DashboardScreen.kt:580-582`；见 B.1「设备同步反馈」 |
| 「添加设备」图标按钮 | `F/features/home/widgets/home_device_section.dart:52-56` | 完整 | `L/ui/DashboardScreen.kt:583-585` → 同上，进 `/add-device` |
| 设备卡片：名称、设备号、「控制中心默认」文字徽标 | `F/features/home/widgets/home_device_tile.dart:52-91` | 完整 | `L/ui/DashboardScreen.kt:727-757`；默认标记改为图钉图标 + `Semantics` 文案（`F/l10n/strings.dart:51`），视觉上不再有文字徽标 |
| 设备卡片「启动 / 停止」按钮（进行中禁用、显示进度） | `F/features/home/widgets/home_device_tile.dart:164-188` | 完整 | `L/ui/DashboardScreen.kt:760-768` → 同上（新增「启动中/停止中/接水中」文案与进度圈） |
| 设备卡图标：原文设备行只有名称/设备号，无冷/热区分图标 | 统一水滴图标（不区分冷热） | 完整（刻意 D22） | 原文 `L/ui/DashboardScreen.kt:726-737` 无图标；新 `F/features/home/widgets/home_device_tile.dart:63-67` 用统一 `Icons.water_drop_outlined`。核心 `WaterControlState`/设备模型没有冷热属性，按 D22 不伪造 |
| 「管理设备」对话框：设备号、显示名称输入、保存、移除 | `F/features/home/home_page.dart:231-280`（拆成「修改设备名称」对话框 + 独立删除确认） | 行为不同 | 原文 `L/ui/DashboardScreen.kt:639-674`；新对话框不再显示设备号，保存与移除不再在同一对话框内 |
| 移除确认对话框「移除 <名称>？」+「将从此手机移除设备，并取消官方账号中的收藏。」 | `F/features/home/home_page.dart:267-273` | 完整 | `L/ui/DashboardScreen.kt:675-688` → `F/l10n/strings.dart:62-63`（文案逐字） |
| 接水中禁止移除（对话框内灰字提示 + 按钮禁用） | 点击删除时 SnackBar「请先停止接水，再删除设备」 | 完整 | `L/ui/DashboardScreen.kt:655,684` → `F/features/home/home_page.dart:262-266` + `F/l10n/strings.dart:64` |
| 配置提示卡：「尚未登录账号」「尚未完成用水登录」「暂无设备」及对应说明 | `F/features/home/widgets/home_notice.dart` + `home_device_section.dart:72-81` | 行为不同 | 原文 `L/ui/DashboardScreen.kt:774-792`；新文案重写为「尚未完成用水登录／请前往「我的」页，用同一手机号再次短信登录…」（`F/l10n/strings.dart:76-79`），且「尚未登录账号」「暂无设备」两种提示改为整页/设备空态 |
| 未登录时控制页仍显示额度卡、设备卡与配置提示 | 整页空态「尚未登录／登录后即可查看额度与消费统计，并控制设备。」+「去「我的」页」 | 行为不同（刻意） | 原文 `L/ui/DashboardScreen.kt:166-297`；新 `F/features/home/home_page.dart:91-101`、`F/l10n/strings.dart:85-86` |
| 我的页账号卡：头像首字、当前账号、切换账号/去登录、用水登录与积分登录两行 + 各自「登录/重新登录」 | `F/features/me/widgets/current_account_card.dart` + `F/features/me/widgets/account_tile.dart:131-143,224-227` | 完整 | `L/ui/DashboardScreen.kt:850-948`；新账号卡只读，切换与重新登录移到下方账号列表 |
| 「账户管理」设置行（切换账号、删除、复制登录信息） | 我的页内「账号管理」分组 | 完整 | `L/ui/DashboardScreen.kt:819` → `F/features/me/me_page.dart:109-164` + `account_tile.dart` |
| 「积分与消费记录」设置行（查看积分收支和接水花费） | 首页额度卡 → `/quota-detail` 积分段；首页统计卡 → `/consumption` | 完整 | `L/ui/DashboardScreen.kt:821`；拆分方式见 D39（`F/features/quota/quota_page.dart:80-98`、`F/features/home/widgets/home_metrics_section.dart:81`） |
| 「钱包与充值」设置行（查看余额、充值与积分兑换） | 首页额度卡 → `/quota-detail` 钱包段 | 完整 | `L/ui/DashboardScreen.kt:823-824` → 同上；全应用唯一入口 |
| 「自动任务」分组（行 + 对话框） | `F/features/me/widgets/me_settings_section.dart:65-71` → `F/features/me/auto_task_page.dart` | 完整 | `L/ui/DashboardScreen.kt:826-828`；能力见 B.13 |
| 「预估水量设置」行（¥X 对应 Y ml · 统一比例 / 已隐藏预估水量） | `F/features/me/widgets/me_settings_section.dart:58-64` → `F/features/me/water_usage_page.dart` | 完整 | `L/ui/DashboardScreen.kt:830` → `F/features/me/widgets/me_settings_section.dart:93-98` |
| 「外观设置」行（副标题显示当前主题） | `F/features/me/widgets/me_settings_section.dart:51-57` | 行为不同 | 原文副标题为 `themeMode.label`（`L/ui/DashboardScreen.kt:832`）；新副标题固定为「主题色、动态取色、深色模式与纯黑」（`F/l10n/strings_me.dart:46`），不再反映当前模式 |
| 「检查更新」行（副标题显示版本/检查状态） | `F/features/me/widgets/me_settings_section.dart:72-78` → `F/features/me/update_page.dart` | 完整 | `L/ui/DashboardScreen.kt:834` → `F/features/me/update_controller.dart:42-48`、`update_page.dart:51-57` |
| 「自动检查更新」行（打开频率选择对话框） | `F/features/me/update_page.dart:118-147` | 完整 | `L/ui/DashboardScreen.kt:836` → 同上，选项四档与原文一致 |
| 「项目地址」行（GitHub · nocookies111/life-798） | `F/features/me/about_page.dart:96-102` | 完整 | `L/ui/DashboardScreen.kt:838` → `F/l10n/strings_me.dart:163-165` |
| 「支持开发者」对话框：说明、爱发电二维码海报、「查看爱发电主页」、「前往赞助」 | `F/features/me/about_page.dart:108-114`（单行「支持开发者」链接） | 行为不同（刻意 D61） | 原文 `L/ui/DashboardScreen.kt:840,1101-1137`（含 `R.drawable.reward_afdian` 海报与赞助下单链接）；新只有主页链接（`F/l10n/strings_me.dart:168-170`） |
| 我的页底部版本号「WaterWidget vX」 | `F/features/me/about_page.dart:78-85`（版本号移入关于页） | 完整 | `L/ui/DashboardScreen.kt:842-847` → 同上 |
| 账号切换对话框（账号列表单选、当前账号勾选、取消） | 我的页账号列表点卡片切换 | 完整 | `L/ui/DashboardScreen.kt:1011-1050` → `F/features/me/me_page.dart:145-163`、`account_tile.dart:43-47` |
| 外观设置对话框：显示模式三档单选、动态取色开关、「完成」 | `F/features/me/appearance_page.dart` | 完整 | `L/ui/DashboardScreen.kt:1052-1099` → `F/features/me/appearance_page.dart:84-117`（另加种子色色板与纯黑开关） |
| 控制页下拉刷新（WaterPullRefresh 指示器） | `F/features/home/home_page.dart:72-73` | 完整 | `L/ui/DashboardScreen.kt:202-206` |

### B.3 `ui/TaskScreen.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 「今日任务」状态卡 + 状态副标题（运行中/已完成/部分未完成/已停止/失败/摘要） | `F/features/tasks/widgets/task_status_card.dart:36-80,179-188` | 完整 | `L/ui/TaskScreen.kt:82-113`；新增「可运行账号 N 个」（`F/l10n/strings_tasks.dart:9-10`） |
| 「已确认增加 N 积分」+「按官方累计积分确认，包含运行期间从其他途径获得的积分。」 | `F/features/tasks/widgets/task_status_card.dart:117-127` | 完整 | `L/ui/TaskScreen.kt:115-121,152-156` → `F/l10n/strings_tasks.dart:28-29`（逐字） |
| 「暂未确认有积分增加」 | `F/features/tasks/widgets/task_status_card.dart:128-131` | 完整 | `L/ui/TaskScreen.kt:122-126` → `F/l10n/strings_tasks.dart:30` |
| 运行中逐账号 lane（账号名/当前任务）+ 进度条 | `F/features/tasks/widgets/task_status_card.dart:104-116,146-177` | 完整 | `L/ui/TaskScreen.kt:127-151`；lane 文本由原生 `TaskApiImpl.kt:100-111` 提供 |
| 「任务间隔 30 秒；受限后等 60 秒重试一次，仍受限则跳过。」 | `F/features/tasks/widgets/task_status_card.dart:115` | 完整 | `L/ui/TaskScreen.kt:141-143` → `F/l10n/strings_tasks.dart:35`（逐字） |
| 运行按钮四态：「运行今日任务／任务执行中／请先添加账户／请先完成登录」 | `F/features/tasks/widgets/task_status_card.dart:133-140,201-207` | 完整 | `L/ui/TaskScreen.kt:64-69,157-159` → `F/l10n/strings_tasks.dart:20-24` |
| 运行记录标题/条数副标题/空态（「暂无记录」「没有失败记录」「运行任务后显示结果」） | `F/features/tasks/tasks_page.dart:176-216` | 行为不同 | 原文 `L/ui/TaskScreen.kt:166-178,189-195`；新文案为「还没有运行记录／运行一次任务后…」「最近 N 条 · 按账号分组」（`F/l10n/strings_tasks.dart:40-49`），措辞与层级不同 |
| 「仅看失败」FilterChip + 「N 条失败记录」 | `F/features/tasks/tasks_page.dart:184-193,195-206` | 完整 | `L/ui/TaskScreen.kt:180-187` → 同上（D52 补回） |
| 运行记录按账号分组卡片 + 「展开全部 N 条记录／收起记录」 | `F/features/tasks/widgets/task_record_card.dart:38-110` | 完整 | `L/ui/TaskScreen.kt:197-239` → `F/l10n/strings_tasks.dart:46,50-51` |
| 记录行图标分级：失败 / 等待确认 / 已确认 / 成功 / 信息 | `F/features/tasks/widgets/task_record_card.dart:112-188` | 行为不同 | 原文 `L/ui/TaskScreen.kt:242-295` 为 5 档（含「等待确认」「成功」）；新只区分失败 / 已核验 / 信息 3 档，等待与成功类日志归入「信息」 |
| 运行记录最多显示 80 条（`MAX_VISIBLE_TASK_LOGS`） | 无对应截断 | 行为不同 | 原文 `L/ui/TaskScreen.kt:46-47,61,229`；新 `F/features/tasks/tasks_page.dart:134-139` 直接渲染 bridge 返回的全部记录。**需人工复核**（长时间运行后记录可能很长） |
| 加载骨架 / 错误可重试 / 空态 | `F/features/tasks/tasks_page.dart:102-121`、`F/features/tasks/widgets/tasks_skeleton.dart` | 完整 | 原工程无独立骨架（直接渲染状态卡），属新增四态 |
| 未确认风险时不能运行（点击后弹风险提示） | `F/features/tasks/tasks_page.dart:247-255,257-297` | 完整 | `L/ui/DashboardScreen.kt:252-254,324-330` → 同上 |

### B.4 `ui/TaskRiskDialog.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 不可关闭的风险提示（返回键/点外部均无效） | `F/features/tasks/widgets/task_risk_dialog.dart:23-32`（`PopScope(canPop:false)` + `barrierDismissible:false`） | 完整 | `L/ui/TaskRiskDialog.kt:22-24` → `F/features/tasks/tasks_page.dart:271-277` |
| 风险条目 1/2/3（积分损失、无法获取积分、账号风控） | `F/l10n/strings_tasks.dart:75-80` | 完整 | `L/ui/TaskRiskDialog.kt:33-35`（逐字） |
| 使用建议句「请谨慎使用重要账号…」 | `F/l10n/strings_tasks.dart:81-82` | 完整 | `L/ui/TaskRiskDialog.kt:36` |
| 「免责声明」标题 + 免责声明全文 | `F/features/tasks/widgets/task_risk_dialog.dart:53-65` | 完整 | `L/ui/TaskRiskDialog.kt:37-38` → `F/l10n/strings_tasks.dart:83-85`（逐字） |
| 「我已阅读并确认」按钮（唯一操作） | `F/features/tasks/widgets/task_risk_dialog.dart:67-72` | 完整 | `L/ui/TaskRiskDialog.kt:41` → `F/l10n/strings_tasks.dart:86` |
| 确认结果落盘（`TaskRiskConsent`） | `FA/bridge/TaskApiImpl.kt:25-31` | 完整 | `L/ui/DashboardScreen.kt:326-327` → 同上（写原生 `task_risk_consent`） |
| 弹出时机：任务页签 settled 即弹（与数据加载无关） | 数据加载完成（data/empty）后弹 | 行为不同 | 原文 `L/ui/DashboardScreen.kt:324-330`；新 `F/features/tasks/tasks_page.dart:257-280`（加载失败/加载中不弹；此时也不能运行，风险覆盖不降低） |

### B.5 `LoginActivity.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 按入口预设通道（用水登录 / 积分登录） | `F/features/login/login_page.dart:19-27`；`F/features/me/me_page.dart:227-232` | 完整 | `L/LoginActivity.kt:37,50-52` → 同上（`initialPlatform`） |
| 重新登录入口（用水/积分分别进入） | `F/features/me/me_page.dart:227-232` + `F/features/login/widgets/login_header.dart:44-52` | 行为不同（刻意 D28） | 原文 `L/LoginActivity.kt:45-48` 会预填完整手机号；新只显示脱敏号并要求重新输入 |
| 手机号格式校验「请输入正确的手机号」 | `F/features/login/login_state.dart:52-62` + `F/l10n/strings_login.dart:18` | 完整 | `L/LoginActivity.kt:78-81,105-108,211` → 同上（11 位、1 开头） |
| 图形码加载成功/失败提示（「图形码已加载，请填写后发送短信」「获取图形码失败: …」「图形码解析失败」） | `F/features/login/login_controller.dart:76-124` | 完整 | `L/LoginActivity.kt:78-103` → `F/l10n/strings_login.dart:24,38-39` |
| 发送短信校验与结果（「请输入图形验证码」「发送出错: …」「短信已发送，请查收」「发送失败: …」） | `F/features/login/login_controller.dart:126-164` | 完整 | `L/LoginActivity.kt:105-134` → `F/l10n/strings_login.dart:27,34,40` |
| 短信验证码登录与结果提示（「请输入短信验证码」「登录出错…」「登录失败: …」、成功按通道提示） | `F/features/login/login_controller.dart:166-198` + `F/features/login/login_page.dart:127-136` | 行为不同 | 原文 `L/LoginActivity.kt:136-192` 全部用 Toast；新失败走表单内联错误（`login_form.dart:128-137`），只有成功弹 SnackBar（`login_page.dart:138-144`） |
| 登录成功写入账号（App 通道登录凭据、uid/eid）并关闭页面 | `FA/bridge/LoginApiImpl.kt` + `F/features/login/login_page.dart:127-136` | 完整 | `L/LoginActivity.kt:157-192` → 同上（写入规则在原生，未改） |
| 登录后通知其他页面刷新账号数据 | `F/features/login/login_controller.dart:188-189`（`accountRevisionProvider.bump()`） | 完整 | `L/AccountsActivity.kt:38-41`（返回后 refresh）→ 同上 |

### B.6 `ui/LoginScreen.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 标题「登录账户」+ 返回按钮 | `F/features/login/login_page.dart:66-67`（AppBar 返回） | 完整 | `L/ui/LoginScreen.kt:213-221` |
| 说明「先完成用水登录，即可接水和使用钱包；积分登录可稍后添加。」 | `F/l10n/strings_login.dart:4` | 完整 | `L/ui/LoginScreen.kt:222-226`（逐字） |
| 用水登录 / 积分登录通道切换（SegmentedButton） | `F/features/login/widgets/login_header.dart:54-67`（ChoiceChip） | 完整 | `L/ui/LoginScreen.kt:228-237`；切换后需重发短信的规则保留（`F/features/login/login_controller.dart:37-46`） |
| 手机号输入框（电话键盘、单行） | `F/features/login/widgets/login_form.dart:47-67` | 完整 | `L/ui/LoginScreen.kt:106-115` → 同上（数字过滤 + 11 位限制） |
| 图形验证码图片 / 占位「图形验证码」/ 刷新按钮 | `F/features/login/widgets/login_form.dart:69-89,189-230` | 完整 | `L/ui/LoginScreen.kt:122-151` → `F/l10n/strings_login.dart:21-23` |
| 图形码输入框 + 刷新成功后焦点回到图形码 | `F/features/login/widgets/login_form.dart:91-105` + `F/features/login/login_page.dart:60-64` | 完整 | `L/ui/LoginScreen.kt:81-87,154-162` |
| 「发送短信验证码」按钮 | `F/features/login/widgets/login_form.dart:107-112` | 完整 | `L/ui/LoginScreen.kt:164-170` |
| 短信验证码输入框 | `F/features/login/widgets/login_form.dart:114-127` | 完整 | `L/ui/LoginScreen.kt:172-180` |
| 登录按钮 loading 态（「处理中…」+ 进度圈） | `F/features/login/widgets/login_form.dart:139-151,165-187` | 完整 | `L/ui/LoginScreen.kt:182-194` → `F/l10n/strings_login.dart:36` |
| 按钮可用性规则（手机号 11 位才可加载图形码；有图形码才可发短信；发过短信且有验证码才可登录） | `F/features/login/login_state.dart:64-69` | 完整 | `L/ui/LoginUiState.kt`（原文规则）→ 同上 |
| 重新发送短信 60 秒倒计时 | `F/features/login/login_controller.dart:200-217` | 行为不同 | 原文 `L/LoginActivity.kt:105-134` 无倒计时（可立即重发）；新加 60 秒限制（`F/l10n/strings_login.dart:47-49`） |
| 隐私说明「手机号只用于接收验证码，不会写入日志或本地缓存。」 | `F/l10n/strings_login.dart:45` | 行为不同 | 原文无该说明；新为新增文案（`F/features/login/widgets/login_header.dart:89-94`） |

### B.7 `AccountsActivity.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 从登录页返回后提示「登录已保存；同一手机号的两项状态会显示在同一账户中」 | 无 | 行为不同 | 原文 `L/AccountsActivity.kt:38-41`；新只有登录页的成功 SnackBar（`F/features/login/login_page.dart:138-144`） |
| 进入/回前台时对所有账号批量检测登录状态 | 首载、下拉刷新、账号变化时检测 | 行为不同 | 原文 `L/AccountsActivity.kt:58-62,112-133`（`onResume` 每次全量检测）；新 `F/features/me/me_controller.dart:244-252` 只在上述时机检测，我的页无生命周期监听 |
| 「设为当前」切换账户 + 提示「已切换当前账户」 | `F/features/me/me_page.dart:220-225` | 完整 | `L/AccountsActivity.kt:45` → `F/l10n/strings_me.dart:36` |
| 复制登录信息：明文展示对话框 + 「复制登录信息」+ 剪贴板敏感标记 + 提示「已复制敏感凭据」 | 账号菜单 → 二次确认后直接复制（不展示明文） | 行为不同 | 原文 `L/AccountsActivity.kt:64-79,135-140`；新 `F/features/me/me_page.dart:242-256`、`F/l10n/strings_me.dart:26-30`、`FA/bridge/AccountApiImpl.kt:114-123`（不再把 token 显示在 UI） |
| 删除账户确认「确认删除 <手机号>？将移除本机保存的登录信息和设备…」+「已删除」 | `F/features/me/me_page.dart:258-271` | 完整 | `L/AccountsActivity.kt:80-88` → `F/l10n/strings_me.dart:32-35`（文案改写为「删除账号？…」并展示脱敏号） |
| 头部「账户管理」标题 + 「已保存 N 个账号…」/「还没有保存账号…」 | `F/features/me/me_page.dart:44-45,109-134` | 完整 | `L/ui/AccountsScreen.kt:145-167` |
| 账号详情对话框（用水/积分状态与说明、重新登录、检查状态、复制、删除） | `F/features/me/widgets/account_tile.dart`（状态行 + 溢出菜单） | 完整 | `L/ui/AccountsScreen.kt:244-313` → 同上（信息与操作齐全，改为列表内直接可见） |
| 设备摘要「N 台设备 / 暂无设备」 | `F/features/me/widgets/account_tile.dart:98-106` | 完整 | `L/AccountsActivity.kt:104-107` → 同上（D51 会话补显示） |

### B.8 `ui/AccountsScreen.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 「短信登录 / 补充登录」「短信登录」按钮 | `F/features/me/me_page.dart:117-123`（添加账号） | 完整 | `L/ui/AccountsScreen.kt:109-121` |
| 「当前账户 / 备用账户」徽标 | `F/features/me/widgets/account_tile.dart:68-74`（单选图标 + 语义标签） | 完整 | `L/ui/AccountsScreen.kt:218-229`；新用单选图标替代文字徽标 |
| 「用水登录 / 积分登录 / 设备」三行信息 | `F/features/me/widgets/account_tile.dart:131-143` | 完整 | `L/ui/AccountsScreen.kt:231-233` |
| 「设为当前 / 正在使用」按钮 | 点卡片切换（当前账号卡片禁用） | 完整 | `L/ui/AccountsScreen.kt:235-237` → `F/features/me/widgets/account_tile.dart:43-47` |
| 「账号详情」按钮 | 溢出菜单（检查状态/复制/删除） | 完整 | `L/ui/AccountsScreen.kt:238-240` → 同上 |
| 「登录/重新登录用水账号」「重新完成积分登录」 | `F/features/me/widgets/account_tile.dart:224-227`（每通道一个） | 完整 | `L/ui/AccountsScreen.kt:257-281` |
| 「检查登录状态」 | `F/features/me/widgets/account_tile.dart:152-156` | 完整 | `L/ui/AccountsScreen.kt:284-287` |
| 「复制用水登录信息 / 复制积分登录信息」二级展开 | `F/features/me/widgets/account_tile.dart:157-166` | 完整 | `L/ui/AccountsScreen.kt:289-303`（D29：复制前二次确认） |
| 「删除账号」（错误色） | `F/features/me/widgets/account_tile.dart:167-173` | 完整 | `L/ui/AccountsScreen.kt:307-311` |
| 空态「暂无账户 / 可通过短信登录或手动填写登录信息来添加。」 | `F/features/me/me_page.dart:126-134` + `F/l10n/strings_me.dart:16-17` | 行为不同 | 原文 `L/ui/AccountsScreen.kt:181-188`；新文案只提「用手机号短信登录，添加第一个账号」，删掉了「手动填写登录信息」的说法（该入口在原工程也从未接线，见 D 部分） |

### B.9 `DeviceAddActivity.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 标题「添加设备」+ 说明「扫描二维码或填写设备编号」+ 返回 | `F/features/device_add/add_device_page.dart:49,145-180` | 完整 | `L/DeviceAddActivity.kt:212-235` |
| 「设备编号 / 二维码内容」输入框 + 「扫码后会自动填入」 | `F/features/device_add/add_device_page.dart:81-92` | 完整 | `L/DeviceAddActivity.kt:169-185` → `F/l10n/strings_device_add.dart` |
| 「扫码添加」按钮 + 相机权限申请 | `F/features/device_add/add_device_page.dart:96-112,214-233` + `FA/bridge/ScanApiImpl.kt` | 完整 | `L/DeviceAddActivity.kt:186-198` |
| 扫码结果自动填入；「二维码中未找到有效设备编号」「扫码失败：…」 | `F/features/device_add/add_device_page.dart:214-233` | 完整 | `L/DeviceAddActivity.kt:119-145` |
| 相机权限被拒提示「需要相机权限才能扫码，可改为手动输入设备编号」 | 底部弹窗三选项：去系统设置 / 重新尝试 / 改为手动输入 | 行为不同 | 原文 `L/DeviceAddActivity.kt:137-151`（Toast）；新 `F/features/device_add/add_device_page.dart:235-276`（增强引导，文案与交互不同） |
| 「保存设备」+ 校验「请先登录账户后再添加设备」「请输入有效的设备编号」+ 成功「设备已保存」 | `F/features/device_add/add_device_page.dart:117-129,278-294` + `FA/bridge/DeviceApiImpl.kt:79-88` | 完整 | `L/DeviceAddActivity.kt:72-88`；成功文案为原生返回（`F/l10n/strings_device_add.dart`） |
| 「取消」按钮 | `F/features/device_add/add_device_page.dart:131-136` | 完整 | `L/DeviceAddActivity.kt:205-207` |
| 重复设备预览（原文无） | `F/features/device_add/add_device_page.dart:182-204`、`F/features/device_add/add_device_controller.dart:170-178` | 行为不同 | 新增能力：输入时提示「已在设备列表中」并在保存后提示「设备已在列表中」；原工程保存同编号不提示（`L/DeviceAddActivity.kt:72-88`） |

### B.10 `WalletActivity.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 返回 + 标题「钱包充值 / 积分兑换」+ 当前账号名 | `/quota-detail` 标题「额度详情」 | 行为不同 | 原文 `L/WalletActivity.kt:591-607`；新 `F/features/quota/quota_page.dart:60-61`，且不再显示账号名（PROGRESS 已记录的信息级差异） |
| 「充值 / 积分兑换」分段切换 | 分段「钱包 / 积分」 | 完整 | `L/WalletActivity.kt:671-681` → `F/features/quota/quota_page.dart:80-98`（兑换移到积分段，D39） |
| 「选择钱包」列表 + 名称 + 「余额 ¥X」+ 单选 | `F/features/quota/widgets/wallet_section.dart:100-115,192-244` | 完整 | `L/WalletActivity.kt:687-710,915-927` → 同上 |
| 「暂无可充值钱包」 | `F/l10n/strings_quota.dart:10` + `wallet_section.dart:409-419` | 完整 | `L/WalletActivity.kt:692-697` |
| 「选择充值金额」产品卡（名称、描述、现价、划线原价） | `F/features/quota/widgets/wallet_section.dart:116-148,246-314` | 完整 | `L/WalletActivity.kt:754-779,930-978` |
| 充值按钮「请选择充值金额 / 充值 ¥X」 | `F/features/quota/widgets/wallet_section.dart:150-160` | 完整 | `L/WalletActivity.kt:781-803` → `F/l10n/strings_quota.dart:23-24` |
| 「确认充值」对话框（钱包、金额、说明、「确认并前往支付宝」、「取消」） | `F/features/quota/quota_page.dart:155-185` | 完整 | `L/WalletActivity.kt:865-889` → `F/l10n/strings_quota.dart:25-29`（逐字） |
| 拉起支付宝、取消/失败/待确认结果 | `F/features/quota/wallet_controller.dart` + 原生 `WalletApiImpl.kt` | 完整 | `L/WalletActivity.kt:338-424` → 同上（成功/取消/失败/处理中分支保留） |
| 「查询本次充值结果」（待核对订单按钮） | `F/features/quota/widgets/wallet_section.dart:89-99` | 完整 | `L/WalletActivity.kt:633-643` → `F/l10n/strings_quota.dart:33-34` |
| 订单状态文案（已付款/付款失败/已取消/尚未确认，提示勿重复充值） | `F/features/quota/wallet_controller.dart` | 完整 | `L/WalletActivity.kt:449-462` |
| 缺用水登录：「需要用水登录」+ 说明 +「前往账户管理」 | `F/features/quota/widgets/wallet_section.dart:371-407` | 完整 | `L/WalletActivity.kt:645-667` → `F/l10n/strings_quota.dart:15-18`（D53 补回，说明文案改为「请先在「我的」页…」） |
| 错误卡 / 状态卡（errorContainer / tertiaryContainer） | `F/features/quota/widgets/wallet_section.dart:62-88,316-369` | 完整 | `L/WalletActivity.kt:618-631,980-992` |
| 「积分兑换」卡：可用积分、「兑换到：<钱包>」、各档位「N 积分兑 ¥X / 份」 | `F/features/quota/widgets/score_section.dart:154-230` | 完整 | `L/WalletActivity.kt:712-752` → `F/l10n/strings_quota.dart:57-75` |
| 「确认积分兑换」对话框（份数、+/-、可用与上限、合计、确认/取消） | `F/features/quota/widgets/exchange_dialog.dart` | 完整 | `L/WalletActivity.kt:810-863` → 同上（合计由原生 `exchangeQuote` 计算） |
| 兑换进行中/结果提示（「正在兑换并更新余额，请稍候…」「兑换已完成…」） | `F/features/quota/widgets/score_section.dart:216-224` | 完整 | `L/WalletActivity.kt:273-301` |
| 兑换结果待确认提示（「请先核对官方记录，勿重复兑换」） | `F/features/quota/wallet_controller.dart` + 原生 `WalletApiImpl.kt` | 完整 | `L/WalletActivity.kt:278,287` |

### B.11 `ScoreActivity.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 按账号加载积分（mission + score 双接口、登录失效提示） | `/quota-detail` 积分段 → `F/features/quota/widgets/score_section.dart` | 完整 | `L/ScoreActivity.kt:39-64` → `FA/bridge/ScoreApiImpl.kt`、`F/features/quota/score_controller.dart` |
| 接水记录按账号分页（每页 20 条、hasMore、错误文案） | `/consumption` → `F/features/consumption/consumption_controller.dart:107-158` | 完整 | `L/ScoreActivity.kt:74-100` → `FA/bridge/StatsApiImpl.kt:45-83`（文案逐字） |
| 逐笔支付明细按需加载 + 失败重试 | `F/features/consumption/widgets/bill_card.dart:84-119,127-195` | 完整 | `L/ScoreActivity.kt:102-124` → `F/features/consumption/consumption_controller.dart:165-190` |
| 「积分明细 / 接水消费」在同一页切换 | 拆为「额度详情·积分段」与「消费记录页」 | 行为不同（刻意 D39） | `L/ui/ScoreDashboardScreen.kt:109-112`；新 `F/features/quota/quota_page.dart:80-98` + `/consumption` |

### B.12 `ui/ScoreDashboardScreen.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 标题「积分与消费记录」+ 说明「积分收支与接水花费，分开查看更清楚」+ 返回 | 两页各自标题：`F/features/quota/quota_page.dart:61`（额度详情）、`F/features/consumption/consumption_page.dart:39`（消费记录） | 行为不同 | 原文 `L/ui/ScoreDashboardScreen.kt:93-108`；标题与说明句被拆分页取代，无「分开查看更清楚」说明 |
| 「积分明细 / 接水消费」FilterChip 切换 | 积分段 / 独立消费页 | 行为不同（刻意 D39） | `L/ui/ScoreDashboardScreen.kt:109-112` → 同上 |
| 积分概览卡（已获取可用积分合计、加载中/暂不可用、「N/M 个账号已获取」） | `F/features/quota/widgets/score_section.dart:82-152` | 完整 | `L/ui/ScoreDashboardScreen.kt:165-200` → `F/l10n/strings_quota.dart:42-48`（逐字） |
| 每账号：名称、可用积分、「可用 · ¥X」、累计积分 | `F/features/quota/widgets/score_section.dart:232-334` | 完整 | `L/ui/ScoreDashboardScreen.kt:202-253` → `F/l10n/strings_quota.dart:51-55` |
| 最近记录列表 + 「查看更多记录（剩余 N 条）」/「已展示 N 条」 | `F/features/quota/widgets/score_section.dart:335-392` | 完整 | `L/ui/ScoreDashboardScreen.kt:255-298` |
| 账号不可查询原因（「暂不可查询：…」） | `F/features/quota/widgets/score_section.dart:267-278` | 完整 | `L/ui/ScoreDashboardScreen.kt:220-224`（文案改为「暂不可用：…」） |
| 接水记录行：标题/时间/金额或「金额加载中…/金额暂不可用」、展开「查看支付明细」、重试、合计与分项、未扣费提示 | `F/features/consumption/widgets/bill_card.dart` | 完整 | `L/ui/ScoreDashboardScreen.kt:341-398` → `F/l10n/strings_consumption.dart:24-33`（逐字） |
| 「加载更多账单 / 正在加载账单…」 | `F/features/consumption/consumption_page.dart:175-187` | 完整 | `L/ui/ScoreDashboardScreen.kt:320-331` |
| 「接水记录包含积分与金额支付，不代表完整钱包收支。」 | `F/l10n/strings_consumption.dart:34` | 完整 | `L/ui/ScoreDashboardScreen.kt:332-336`（逐字） |
| 空态「暂无可查询账号 / 请先登录账号…」 | `F/features/quota/widgets/score_section.dart:44-48`、`F/l10n/strings_consumption.dart:16-17` | 完整 | `L/ui/ScoreDashboardScreen.kt:129-151` → 同上（消费页另有「没有可查询的账号」） |
| 消费记录按账号筛选（原文无） | `F/features/consumption/consumption_page.dart:100-136,201-231` | 行为不同 | 新增能力：顶部账号卡 + 底部弹窗选择账号；原 `L/ScoreActivity.kt` 只能看全部账号 |

### B.13 `ui/AutoTaskSettings.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 设置行「自动积分任务」+ 副标题（已关闭 / 待授权 / 每天 HH:mm） | `F/features/me/widgets/me_settings_section.dart:65-71,99-107` | 完整 | `L/ui/AutoTaskSettings.kt:52-54` → 同上（逐字） |
| 对话框说明「每天运行全部账号的签到和积分任务。」+「自动执行」开关 | `F/features/me/auto_task_page.dart:98-129` | 完整 | `L/ui/AutoTaskSettings.kt:60-72` → `F/l10n/strings_me.dart:104-105` |
| 「每日执行时间 HH:mm」+ 时间选择器对话框（确定/取消） | `F/features/me/auto_task_page.dart:120-127,201-217`（系统 `showTimePicker`，24 小时制） | 完整 | `L/ui/AutoTaskSettings.kt:74-76,97-114` |
| 精确闹钟未授权时：「允许设置闹钟与提醒后，即可按时运行。」+「允许定时执行」 | `F/features/me/auto_task_page.dart:131-160` | 完整 | `L/ui/AutoTaskSettings.kt:77-83` → `F/l10n/strings_me.dart:109-110` |
| 「忽略电池优化 / 已忽略电池优化」按钮 | `F/features/me/auto_task_page.dart:162-183` | 完整 | `L/ui/AutoTaskSettings.kt:84-89` |
| 从系统设置返回后重新读取授权状态 | `F/features/me/auto_task_page.dart:36-42` | 完整 | `L/ui/AutoTaskSettings.kt:39-50`（`ON_RESUME` 重读） |
| 开启开关时申请通知权限 | `FA/bridge/SettingsApiImpl.kt:80-85` | 完整 | `L/ui/AutoTaskSettings.kt:71` |

### B.14 `ui/WaterUsageSettings.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 设置行「预估水量设置」+ 摘要（¥X 对应 Y ml · 统一比例 / 已隐藏预估水量） | `F/features/me/widgets/me_settings_section.dart:58-64,93-98` | 完整 | `L/ui/WaterUsageSettings.kt:46-48` → `F/l10n/strings_me.dart:47-48,98-99`（逐字） |
| 「显示预估水量」开关 | `F/features/me/water_usage_page.dart:84-95` | 完整 | `L/ui/WaterUsageSettings.kt:83-87` |
| 「金额（元）」「对应水量（ml）」输入（小数键盘） | `F/features/me/water_usage_page.dart:100-148` | 完整 | `L/ui/WaterUsageSettings.kt:89-108` |
| 逐字段校验：「请输入大于 0 的有效金额/水量」+ 保存按钮禁用 + 比例异常提示 | 保存时才校验，失败显示在页面内 | 行为不同 | 原文 `L/ui/WaterUsageSettings.kt:95-107,109-111,121-123` 为即时 `isError` + 保存按钮 `enabled = ratioValid`；新 `F/features/me/water_usage_controller.dart:135-155` 由原生返回错误文案，保存按钮始终可点 |
| 「恢复默认比例」（0.16 元 / 500 ml） | `F/features/me/water_usage_page.dart:133-139` + `F/features/me/water_usage_controller.dart:126-133` | 完整 | `L/ui/WaterUsageSettings.kt:112-114`（数值一致，新为填入表单后需保存） |
| 说明「适用于全部账号和设备…冷热水单价不同的设备混用时，建议关闭显示。」 | `F/l10n/strings_me.dart:91-93` | 完整 | `L/ui/WaterUsageSettings.kt:115-117`（逐字，逗号「，」与「，」差异可忽略） |
| 「保存 / 取消」 | `F/features/me/water_usage_page.dart:167-192`（保存后返回） | 完整 | `L/ui/WaterUsageSettings.kt:120-125` |

### B.15 `ui/AppUpdateDialogs.kt`

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 「自动检查更新」对话框：说明 + 四档单选 + 「完成」 | `F/features/me/update_page.dart:118-147` | 完整 | `L/ui/AppUpdateDialogs.kt:26-40` → `F/l10n/strings_me.dart:134-140`（四档一致） |
| 「发现新版本 vX」对话框：更新内容（可滚动）、「前往下载」、「稍后」 | `F/app/app_shell.dart:104-133`（启动/回前台）+ `F/features/me/update_page.dart:169-207`（手动） | 完整 | `L/ui/AppUpdateDialogs.kt:43-50`、`L/ConfigActivity.kt:79-80` → 同上 |
| 「前往下载」跳系统浏览器；无应用内 APK 下载/安装 | `F/features/me/update_page.dart:209-215` + 原生 `openExternalUrl` | 行为不同（刻意） | 原文 `L/ConfigActivity.kt:151-157` 本来也只是 `ACTION_VIEW`；新在更新页明写「下载与安装由系统浏览器完成（沿用原有流程，应用内不下载 APK）」（`F/l10n/strings_me.dart:150`） |
| 检查失败/无更新对话框（「检查更新 / 知道了」） | `F/features/me/update_page.dart:187-195` | 完整 | `L/ui/AppUpdateDialogs.kt:51-53` |
| 启动/回前台按策略自动检查（频率判断在 Kotlin） | `F/app/app_shell.dart:94-124`、`F/features/me/update_controller.dart:130-152` | 完整 | `L/ConfigActivity.kt:143`、`L/AppUpdateViewModel.kt` → `FA/bridge/UpdateApiImpl.kt:29-40` |

### B.16 原生周边（自查补充，不属于上述 15 个文件）

| 原功能（用户可见） | 新入口 | 状态 | 差异说明 / 原代码位置 |
|---|---|---|---|
| 桌面小部件在回前台/切换账号/设备同步后刷新内容 | 仅设备增/删/设为默认后刷新 | 行为不同 | 原 `L/ConfigActivity.kt:147`（onResume）、`:233`（切换账号）、`:507`（设备同步后）都调用 `updateWidgets()`；新只有 `FA/bridge/DeviceApiImpl.kt:87,107,120`，且 `widget_info.xml:7` 的 `updatePeriodMillis="0"` 表示无周期刷新。影响：切换账号或改名后，小部件可能继续显示旧账号/旧名称，直到再次增删设备、设为默认或在小部件内操作 |

B 部分小计：**完整 125 / 缺失 1 / 行为不同 34**（共 160 行。计数说明：B.1 的「补齐近期消费记录同步说明」判为 `缺失`，因为该能力在 Kotlin 侧存在但新工程没有任何 UI 调用；其余为行为不同）。

---

## C. 缺失与行为不同汇总

> 只列 `缺失` 与 `行为不同`；`完整` 条目不在此重复。定级：P0 = 核心功能不可用/数据错误/隐私或合规风险；P1 = 功能退化但可绕过；P2 = 文案/入口/信息级差异。
> 每条只写建议，**本报告不修复**。

### P0（0 条）

未发现 P0。最严重的问题为下列 2 条 P1：一处统计/历史数据来源退化，一处原生小部件数据可能过期。

### P1（2 条）

| 编号 | 影响 | 原代码位置 | 新代码位置 | 建议 |
|---|---|---|---|---|
| P1-1 | 首页「今日/本月/本年」统计失去「近期账单回填」数据源：原工程每次回前台、切换账号、首页刷新都会拉最近 20 笔账单并逐笔取详情写入本地账本（含积分抵扣），使统计在服务端流水窗口收缩后仍保留历史；新工程完全不调用该通道，统计只依赖积分流水合并，历史窗口过期后可能变少，且「同步状态」恒显示「仅统计已获取的记录」 | `L/ConfigActivity.kt:145`（onResume）、`:231`（切账号）、`:244`（refreshHome）、`:319-375`（`refreshRecentWaterBills` 实现）、`:326,331,336,358`（同步说明） | 无页面调用：`F/data/repositories/stats_repository.dart:22` 仅定义；`F/features/**` 无任何引用；统计来源 `FA/bridge/AccountApiImpl.kt:69-70`；回填实现闲置在 `FA/bridge/StatsApiImpl.kt:19-43` | 在首页 `HomeController.refresh()/load()` 中调用 `StatsApi.refreshRecentWaterBills`（与 `dashboardSummary` 并行），把返回的同步说明透出到「统计说明」；首启与切换账号后强制调用一次 |
| P1-2 | 桌面小部件不再随回前台、切换账号、设备同步刷新：切换账号后小部件可能仍显示上一个账号的设备，改名后也可能显示旧名称，直到下次增删设备/设为默认或在小部件内操作 | `L/ConfigActivity.kt:147,233,507`（`updateWidgets()`） | 仅 `FA/bridge/DeviceApiImpl.kt:87,107,120`；`widget_info.xml:7` `updatePeriodMillis="0"` | 在 `AccountApiImpl.setCurrentAccount`、`DeviceApiImpl.syncFavoriteDevices`、`editDeviceAlias` 成功后也调用 `WidgetRefresh.request`；Flutter 回前台时补一次广播（可用现有 `WidgetRefresh`） |

### P2（28 条）

| 编号 | 影响 | 原代码位置 | 新代码位置 | 建议 |
|---|---|---|---|---|
| P2-1 | 首页「刷新」按钮消失，只剩下拉刷新（可发现性下降） | `L/ui/DashboardScreen.kt:414-418`、`L/ConfigActivity.kt:236-247` | 无（`F/features/home/home_page.dart:72-73`） | 若后续用户反馈找不到刷新，可在顶栏恢复一个刷新图标（复用 `controller.refresh`） |
| P2-2 | 「同步设备」按钮与其 4 类同步反馈（正在同步/已同步 N 台/暂无收藏/失败）消失，同步只在刷新内静默发生 | `L/ui/DashboardScreen.kt:580-582`、`L/ConfigActivity.kt:444,489,505,473` | `F/features/home/home_controller.dart:113-137`（失败只有行内提示） | 至少在设备同步成功后给一次 SnackBar 或保留「同步设备」菜单项 |
| P2-3 | 设备分区不再显示台数与「点击卡片选择控制中心设备」提示，用户不知道点卡片=设为默认 | `L/ui/DashboardScreen.kt:568-579` | `F/features/home/widgets/home_device_section.dart:44-81` | 在分区标题右侧或首个设备卡上加一次性说明；或恢复台数副标题 |
| P2-4 | 默认设备标记由文字徽标「控制中心默认」改为图钉图标（视觉信息减弱，语义标签仍在） | `L/ui/DashboardScreen.kt:738-757` | `F/features/home/widgets/home_device_tile.dart:78-88`、`F/l10n/strings.dart:51` | 如需对视觉用户保持可读，可在设备名后加短文字标签 |
| P2-5 | 设备管理对话框被拆成「改别名」+「删除确认」，新对话框不再显示设备号 | `L/ui/DashboardScreen.kt:639-674` | `F/features/home/home_page.dart:231-280` | 在改名对话框副标题显示设备号，便于确认改的是哪台 |
| P2-6 | 未登录首页由「额度卡 + 设备卡 + 配置提示」变为整页空态（刻意） | `L/ui/DashboardScreen.kt:166-297` | `F/features/home/home_page.dart:91-101` | 无需处理（刻意简化）；如要恢复可复用现有 `HomeWaterLoginNotice` |
| P2-7 | 未登录/未完成用水登录/无设备三种提示的标题与说明全部重写，入口由行内按钮变为整页/分区 | `L/ui/DashboardScreen.kt:774-792` | `F/features/home/widgets/home_notice.dart`、`home_device_section.dart:72-81`、`F/l10n/strings.dart:76-79` | 保留亦可；如需与旧版一致，可复用原文案 |
| P2-8 | 「水量按统一比例估算，不区分设备」从常驻文字移到「统计说明」弹窗；「同步状态」行随 P1-1 恒为默认文案 | `L/ui/DashboardScreen.kt:952,958-961`、`L/ConfigActivity.kt:358` | `F/features/home/widgets/home_metrics_section.dart:91-106` | 与 P1-1 一并修复后，弹窗内的同步状态即有信息量 |
| P2-9 | 我的页「外观」行副标题固定为功能枚举，不再显示当前模式 | `L/ui/DashboardScreen.kt:832` | `F/features/me/widgets/me_settings_section.dart:51-57`、`F/l10n/strings_me.dart:46` | 副标题改为当前模式文案（`themeSettings.mode` 的 label） |
| P2-10 | 支持开发者只剩爱发电主页链接：二维码海报与「前往赞助」下单入口未迁移（刻意 D61） | `L/ui/DashboardScreen.kt:1101-1137` | `F/features/me/about_page.dart:108-114`、`F/l10n/strings_me.dart:168-170` | 若运营需要，可补回海报资源与赞助按钮（需新增资源文件，按现行规则登记） |
| P2-11 | 登录页新增 60 秒重发倒计时，原实现可立即重发 | `L/LoginActivity.kt:105-134` | `F/features/login/login_controller.dart:200-217`、`F/l10n/strings_login.dart:47-49` | 若官方短信有频控，保留；否则可把倒计时降为提示而非禁用 |
| P2-12 | 登录失败提示由 Toast 改为表单内联错误，只有成功才弹 SnackBar | `L/LoginActivity.kt:80,89,111,120,126,129,138,150,160,166` | `F/features/login/widgets/login_form.dart:128-137`、`F/features/login/login_page.dart:138-144` | 可接受；建议保留错误可聚焦/可朗读（现已有 `liveRegion`） |
| P2-13 | 重新登录不预填完整手机号，只显示脱敏号并提示重新输入（刻意 D28） | `L/LoginActivity.kt:36,45-48` | `F/features/login/widgets/login_header.dart:44-52`、`F/features/me/me_page.dart:227-232` | 无需处理（隐私约束）；如体验受损可在输入框加「粘贴」辅助 |
| P2-14 | 复制登录信息不再展示明文，改为二次确认后直接写剪贴板（隐私改进） | `L/AccountsActivity.kt:64-79` | `F/features/me/me_page.dart:242-256`、`FA/bridge/AccountApiImpl.kt:114-123` | 建议保留；如排障需要，可加「仅在 debug 显示前 4 位」的替代方案 |
| P2-15 | 从登录页返回不再提示「登录已保存；同一手机号的两项状态会显示在同一账户中」，且回到前台不再全量检测各账号登录状态 | `L/AccountsActivity.kt:38-41,58-62,112-133` | `F/features/me/me_page.dart:186-200`、`F/features/me/me_controller.dart:244-252` | 在「我的」页加生命周期监听，回前台时静默 `checkLoginStatus`（与首页刷新一致） |
| P2-16 | 账号空态不再提「手动填写登录信息」（该能力在原工程也未接线，见 D 部分） | `L/ui/AccountsScreen.kt:181-188` | `F/l10n/strings_me.dart:16-17` | 文案已与真实能力一致，无需改；若要恢复导入能力需单独立项 |
| P2-17 | 相机权限被拒由 Toast 改为底部弹窗三选项（去设置/重试/手动输入） | `L/DeviceAddActivity.kt:137-151` | `F/features/device_add/add_device_page.dart:235-276` | 属增强，建议保留 |
| P2-18 | 添加设备新增「重复设备」预览与保存提示；原文同类编号保存后无提示 | `L/DeviceAddActivity.kt:72-88` | `F/features/device_add/add_device_controller.dart:170-178`、`F/features/device_add/add_device_page.dart:182-204` | 属增强，建议保留 |
| P2-19 | 任务记录图标分级由 5 档（失败/等待确认/已确认/成功/信息）简化为 3 档，等待与成功类日志归入「信息」，原「等待确认」语义丢失 | `L/ui/TaskScreen.kt:242-295` | `F/features/tasks/widgets/task_record_card.dart:112-188` | 若桥接层能提供 lane/phase（`TaskLaneSnapshot.phase`），可恢复「等待确认」一档 |
| P2-20 | 运行记录不再限制最多 80 条，长时间运行后列表可能很长 | `L/ui/TaskScreen.kt:46-47,61,229` | `F/features/tasks/tasks_page.dart:134-139` | 在 Dart 侧 `.take(80)` 或分页；**需人工复核**真实日志规模 |
| P2-21 | 「积分与消费记录」单页拆成「额度详情·积分段」+「消费记录」页，标题与说明句变化（刻意 D39） | `L/ui/ScoreDashboardScreen.kt:93-112`、`L/ScoreActivity.kt` | `F/features/quota/quota_page.dart:61,80-98`、`F/features/consumption/consumption_page.dart:39` | 无需处理；如需保留可发现性，可在额度详情加「查看消费记录」文字入口 |
| P2-22 | 消费记录新增账号筛选（原文只能看全部账号） | 无（原 `L/ScoreActivity.kt` 无筛选） | `F/features/consumption/consumption_page.dart:100-136,201-231` | 属增强，建议保留 |
| P2-23 | 水量设置由逐字段即时校验 + 保存禁用，改为保存后展示原生错误；错误更晚出现 | `L/ui/WaterUsageSettings.kt:95-107,121-123` | `F/features/me/water_usage_controller.dart:135-155`、`F/features/me/water_usage_page.dart:156-165` | 可在输入时做与 Kotlin 同源的轻量提示（只提示不拦截），或把保存按钮在空输入时禁用 |
| P2-24 | 无应用内 APK 下载/安装（刻意；原文也只有跳浏览器） | `L/ConfigActivity.kt:151-157`、`L/ui/AppUpdateDialogs.kt:49` | `F/features/me/update_page.dart:209-215` | 无需处理；更新页已明示「下载与安装由系统浏览器完成」 |
| P2-25 | 额度详情页不再显示当前账号名，标题由「钱包充值/积分兑换」变为「额度详情」 | `L/WalletActivity.kt:591-607` | `F/features/quota/quota_page.dart:60-61` | 可在额度详情顶栏显示脱敏账号（`maskedPhone` 已有） |
| P2-26 | 风险提示弹出时机由「任务页签 settled」改为「数据加载完成」，加载失败/加载中不弹 | `L/ui/DashboardScreen.kt:324-330` | `F/features/tasks/tasks_page.dart:257-280` | 可接受（此时无法运行任务）；若要更严格，在任务页一进入就弹 |
| P2-27 | 任务页空态与记录条数文案重写（「还没有运行记录」「最近 N 条 · 按账号分组」等） | `L/ui/TaskScreen.kt:166-178,189-195` | `F/l10n/strings_tasks.dart:40-49`、`F/features/tasks/tasks_page.dart:207-216` | 无需处理；如需一致可改回原文案 |
| P2-28 | 切换账号入口从「顶栏/我的账号卡/切换对话框」三处收敛为「我的页账号列表」一处，操作路径变长 | `L/ui/DashboardScreen.kt:419-426,894-903,1011-1050` | `F/features/me/me_page.dart:145-163` | 已按 D27 收敛；若反馈切换不便，可在首页额度卡的账号 Chip 上恢复「切换」入口 |

---

## D. 无 UI 入口的通道能力

| 通道能力 | 原工程是否有 UI 入口 | 新工程是否有 UI 入口 | 结论 / 证据 |
|---|---|---|---|
| `LoginApi.inspectToken`（旧编号 **B-004**，Token 导入的只读探测） | **无**。`AccountsActivity` 只有「复制登录信息」（`L/AccountsActivity.kt:64-79`）；`AccountsScreen.TextEntryDialog`（`L/ui/AccountsScreen.kt:335-385`）只被 `legacy/app/src/androidTest/.../LoginAndAccountsUiTest.kt:107` 使用，生产代码从未调用；`TokenImportResolver.resolve` 只被单测调用 | **无**。仅 repository 定义与契约测试引用（`F/data/repositories/login_repository.dart:19,49,109`、`flutter_app/test/data/repositories_contract_test.dart:85-96`） | 原/新皆无入口 → **不构成缺失**。保留契约（D29）；`TokenImportResolver.resolve` 写回 `AccountStore` 的入口仍未暴露 |
| `SettingsApi.readAppearanceSettings` / `setThemeMode` / `setDynamicColor`（旧编号 **B-029**） | **有**。外观设置对话框直接写 `ThemeSettings`（`L/ui/DashboardScreen.kt:94-104,1052-1099`），键为 `appearance_settings` | **无页面调用**。外观页改用 Flutter 自有键 `flutter.theme.*`（`F/features/me/appearance_page.dart:3,133-162`、`F/theme/theme_controller.dart`）；桥接方法仅 repository/测试引用（`F/data/repositories/settings_repository.dart:16-20`） | 属**刻意差异 D14**（旧主题键不迁移）：新 UI 不读旧值，通道保留用于读取旧值/未来迁移，不是死代码清理对象 |
| `WalletApi.loadAvailableScore` | 有（`L/WalletActivity.kt:233-252` 刷新可用积分） | 无页面直接调用 | **能力未丢失**：同一数值经 `WalletApi.loadExchangeOptions.availableScore` 提供给兑换卡（`FA/bridge/WalletApiImpl.kt:85-87`、`F/features/quota/wallet_controller.dart:105`），`loadAvailableScore` 属重复通道；建议后续清理或注明保留原因 |
| `StatsApi.refreshRecentWaterBills` | **有**（自动调用：`L/ConfigActivity.kt:145,231,244`） | **无页面调用**（`F/data/repositories/stats_repository.dart:22` 仅定义） | **与上两类不同**：原文有 UI 触发，新工程接线缺失 → 已计入 C 的 **P1-1**，不是「原本也无入口」的保留契约 |
| `SettingsApi` 旧外观键之外，`WaterUsageSettings`/`AutoTaskSettings` 读写 | 有 | 有（`F/features/me/water_usage_page.dart`、`auto_task_page.dart`） | 正常接线，无缺口 |

---

## E. 结论

### E.1 统计

| 部分 | 完整 | 缺失 | 行为不同 | 合计 |
|---|---|---|---|---|
| A. README 功能清单（含风险段落） | 10 | 0 | 2 | 12 |
| B. 逐 Activity / Composable 用户可见功能（含 B.16 补充 1 行） | 125 | 1 | 34 | 160 |
| **合计** | **135** | **1** | **36** | **172** |

严重程度分布（C 部分）：**P0 = 0 / P1 = 2 / P2 = 28**。

说明：
- A、B 两部分的 36 条 `行为不同` 中，标「刻意」的有 6 行（D28 1 行、D39 2 行、D61 1 行、「未登录整页空态」与「无应用内 APK 安装」2 行）；D14 见 D 部分，D22 标为「完整（刻意 D22）」。这些均已逐条注明，**不计为缺陷**，但也未隐藏。
- 唯一的 `缺失`（B.1「补齐近期消费记录」回填与同步说明）与 2 条 P1 中的小部件刷新问题，是本次审计新发现、会话 9 核对表未覆盖的两点；其余均为已知的决定或信息级差异。
- 「需人工复核」条目（状态取保守值并已在 B 部分标注）：① 运行记录 80 条上限失效后的实际日志规模；② 小部件刷新缺失在真机上的实际表现（是否被系统重发 `APPWIDGET_UPDATE` 掩盖）；③ 原工程账号页「手动填写登录信息」是否在更早版本曾可点（当前代码不可点）；④ 60 秒重发倒计时与官方短信频控的关系；⑤ 「前往赞助」下单入口是否仍需保留（D61 只保留主页链接）。

### E.2 结论声明

- 迁移整体达到「原功能均有唯一入口」：README 11 条功能中 9 条判为 `完整`，2 条 `行为不同`（A8 消费统计的数据来源缺近期账单回填、A10 小部件刷新时机），「积分任务风险」段落判为 `完整`。
- 两处 P1 都属「接线遗漏」而非设计缺失：`StatsApi.refreshRecentWaterBills` 与 `WidgetRefresh` 的调用时机；两处均可通过少量 Dart 侧调用修复，不涉及 CORE 逻辑修改。
- 其余 28 条 P2 为文案、入口层级、校验时机与已决定的刻意差异，不阻断使用。
- **本报告不修复任何缺口**：未修改任何源码、未修改 `docs/` 下其它文件、未 commit。所有「建议」仅为后续会话的输入。
