# CORE / UI 划分与迁移对等审计（F0 重建）

> 本文件是「原工程每个源文件现在去哪了」的**逐字节证据表**，取代会话 0 的旧版分类（旧版按 CORE/UI/ANDROID-COMPONENT/BOUNDARY 的「代码纯度」分类、无字节比对，已不能回答「迁移是否对等」）。
> 分类口径是**迁移结果**，不是代码纯度：CORE / ANDROID-COMPONENT / MOVED / UI-REPLACED / UNACCOUNTED。
> 本文只做审计，不修改任何源码；结论用于后续会话（F1+）与 `check_core_unchanged.sh` 的基线解释。

## 1. 事实来源与基线选择

| 项 | 取值 | 说明 |
|---|---|---|
| 原工程（字节比对基线） | `legacy/src/main` | 会话 9 按 D56 把原 Compose 工程整体 `git mv` 到此，**保留了原工作树内容**；`check_core_unchanged.sh` 的 `SRC` 也指向这里。 |
| 分叉点 tag | `pre-flutter` = `86566185aac1138e80c49ff0267d42a18f3452ec`（2026-10-22） | tag **存在**，因此不需要用 `git merge-base` 找分叉点。 |
| 现工程 | `flutter_app/android/app/src/main` | CORE 副本 + `com.dayu.zhishui.bridge` 适配包 + 新增 `MainActivity`/`NativeRoutes`。 |
| 迁移证据 | `check_core_unchanged.sh` 的 34 文件清单；bridge 包的 `// moved from ...` 注释；`git diff --no-index` / `git show pre-flutter:...`；PROGRESS 交接记录 | 见 §5 附录 B。 |

### 1.1 为什么基线用 `legacy/src/main` 而不是 tag 本身

tag `pre-flutter` 是**提交态**，而原工程在会话 0 之前就有未提交改动（PROGRESS「已知问题」）。实测差异（附录 A）：

- tag 中 `src/main` 下 java/kotlin 共 **58** 个文件；`legacy/src/main` 有 **59** 个 —— `kotlin/.../ui/WaterAdaptive.kt` 只存在于工作树，不在 tag 里。
- 59 个文件中有 **17** 个与 tag 不同。其中只有 3 个落在 34 个 CORE 文件内（`Account.java`、`ThemeSettings.kt`、`ui/DashboardUiState.kt`，即 `check_core_vs_tag.sh` 的 `BASELINE`），其余 14 个是 UI/BOUNDARY 文件 + `WaterAdaptive.kt`。

因此：**字节比对基线 = `legacy/src/main`（59 个文件，即改造时实际复制的那份代码）**；与 `pre-flutter` tag 的关系在附录 A 单独交代，避免把「会话 0 前既有改动」误记为「迁移引入」。

## 2. 分类口径

| 类别 | 判定条件（全部满足才算） | 证据要求 |
|---|---|---|
| **CORE** | 现工程存在同路径同名文件，且 `sha256` 与 legacy 完全相同 | 两侧 sha256 前 12 位相同 |
| **ANDROID-COMPONENT** | Service / TileService / AppWidgetProvider / Receiver 所在文件，且现工程存在。允许会话 8 已确认的「Intent 目标 / 通知颜色」差异（D45/D48），但必须能被 `check_core_unchanged.sh` 的归一化比对覆盖 | 两侧 sha256；DIFF 的另附归一化结论 |
| **MOVED** | 文件已不在现工程，但其业务逻辑在 `com.dayu.zhishui.bridge` 中有对应实现，带 `// moved from <原文件>:<行号>` 注释 | bridge 文件:行号（必要时附「逐字一致」核验） |
| **UI-REPLACED** | 文件已不在现工程，且它是 Compose/界面/主题层，功能由一个或多个 Dart 页面承担 | Dart 页面路径 |
| **UNACCOUNTED** | 以上都不是 | 必须单独列出并写风险 |

**并列时的取舍规则**（避免同一文件既算 MOVED 又算 UI-REPLACED）：

1. 逻辑/ViewModel/UiState/设置行为文件 → 记 **MOVED**（bridge 是行为的落点），UI 承载页写在备注。
2. 纯展示的 `@Composable` 屏/对话框/组件、主题、系统栏适配 → 记 **UI-REPLACED**；即使 bridge 顺带搬走几行映射，也只写在备注（例：`ui/AccountsScreen.kt`）。
3. 依据是「文件主要性质 + bridge 搬运量」，不是文件所在包名。

## 3. 统计

| 类别 | 数量 |
|---|---|
| CORE | 28 |
| ANDROID-COMPONENT | 6（其中 4 个为会话 8 允许的 DIFF） |
| MOVED | 14 |
| UI-REPLACED | 11 |
| **UNACCOUNTED** | **0** |
| 合计 | **59** ✓（与 `legacy/src/main` 的 java/kotlin 文件数一致） |

## 4. 逐文件清单

> `sha256` 列格式：`legacy 前12位 → flutter 前12位`。`相同` 表示两文件字节完全一致（`cmp -s` 亦通过）。
> 路径省略公共前缀 `src/main/`。

### 4.1 Java（10 个）

| 文件（src/main/…） | 类别 | sha256 前 12 位 | 证据 / 备注 |
|---|---|---|---|
| java/com/water/widget/Account.java | CORE | `cf27056ced5a → cf27056ced5a` 相同 | 账户模型（JSON 序列化）。 |
| java/com/water/widget/AccountStore.java | CORE | `2ba6f76f9745 → 2ba6f76f9745` 相同 | 多账户存储（`accounts_cfg`）+ 旧版迁移。 |
| java/com/water/widget/AppNotifications.java | ANDROID-COMPONENT | `0048095d39bf → b2465301d809` 不同（允许） | 通知渠道/构建。差异仅 `ConfigActivity→MainActivity` + 路由 extra + `setColor(notification_accent)`（D45/D48）；`check_core_unchanged.sh` 归一化后一致。 |
| java/com/water/widget/IlifeApi.java | CORE | `c7b85a90c109 → c7b85a90c109` 相同 | 服务端 API（34 KB，含签名与重试）。 |
| java/com/water/widget/Signer.java | CORE | `46196dde39f5 → 46196dde39f5` 相同 | 签名算法（盐值经 BuildConfig 注入，仓库内无明文）。 |
| java/com/water/widget/UI.java | UI-REPLACED | `7de98500d892 → —` | 系统栏/状态栏配色工具；现由 `flutter_app/lib/app/app.dart:51-60`（`AnnotatedRegion<SystemUiOverlayStyle>`）承担。 |
| java/com/water/widget/WaterApi.java | CORE | `09e4d507e507 → 09e4d507e507` 相同 | 出水逻辑门面。 |
| java/com/water/widget/WaterService.java | ANDROID-COMPONENT | `0cce4572ee29 → 0cce4572ee29` 相同 | 接水前台 Service（22 KB，含轮询）；字节未变。 |
| java/com/water/widget/WaterTileService.java | ANDROID-COMPONENT | `66d72ffe7441 → a64a1536ef63` 不同（允许） | 快捷设置磁贴。差异仅 Intent 目标与恢复常量归属（D45）。 |
| java/com/water/widget/WaterWidgetProvider.java | ANDROID-COMPONENT | `b7cfaf965a59 → 47fc34140f68` 不同（允许） | 桌面小部件。差异仅 Intent 目标 + 路由 extra（D45/D49）；文案与数据来源未改。 |

### 4.2 根包 Kotlin（29 个）

| 文件（src/main/…） | 类别 | sha256 前 12 位 | 证据 / 备注 |
|---|---|---|---|
| kotlin/com/water/widget/AccountExecutionPlanner.kt | CORE | `2fbd169db374 → 2fbd169db374` 相同 | 任务并发规划。 |
| kotlin/com/water/widget/AccountsActivity.kt | MOVED | `ed64afb19d0c → —` | bridge：`AccountApiImpl.kt:30`（刷新/登录状态/设备摘要映射）、`:92`（`checkLogins` 网络探测 + `LoginStatusStore.record`）、`:110`（删除账号）、`:115`（敏感凭据复制，token 不进 DTO）。UI：`lib/features/me/me_page.dart`、`widgets/account_tile.dart`。 |
| kotlin/com/water/widget/AppUpdates.kt | CORE | `946a2202a980 → 946a2202a980` 相同 | 更新检查（HttpURLConnection + JSON）。 |
| kotlin/com/water/widget/AppUpdateViewModel.kt | MOVED | `2a2af8d42e1a → —` | bridge：`UpdateApiImpl.kt:26`（`check` + `showFailure`）、`:30`（`checkAutomatically` 到期判断）、`:47`（`setPolicy` 写 `app_updates.policy`）、`:68`（policy 读取）。UI：`lib/features/me/update_page.dart`。 |
| kotlin/com/water/widget/AutoTasks.kt | ANDROID-COMPONENT | `c46f6a507a6c → c46f6a507a6c` 相同 | 含 `AutoTaskReceiver`（BOOT_COMPLETED 等）+ 调度；字节未变。 |
| kotlin/com/water/widget/AutoTaskSchedule.kt | CORE | `dae6ba006077 → dae6ba006077` 相同 | 下次执行时间计算。 |
| kotlin/com/water/widget/ConfigActivity.kt | MOVED | `55855db6e823 → —` | 原主页（23 KB，业务最密）。bridge 落点：`AccountApiImpl.kt:44`（积分/钱包刷新 L249-263/L265-305）、`:87`（切账号 `DashboardViewModel.selectAccount`）；`DeviceApiImpl.kt:26`（设备同步 L431-459/L461-508）、`:87`（改别名）、`:94`（删设备）、`:108`（设默认）、`:117`（启动 L510-543）、`:126`（通知权限包装 L116）；`StatsApiImpl.kt:20`（近期账单 L319-375）；`TaskApiImpl.kt:34`（运行任务 L169-188）、`:35`（通知权限 L105/L193-204）；`UpdateApiImpl.kt:53`（打开网页 L151-157）；`BridgePermissions.kt:21`（拒绝通知权限提示 L57-61）；恢复提示文案见 `lib/app/app_shell.dart`（逐字沿用 `ConfigActivity.kt:136`）。UI 拆到 `home_page.dart`、`tasks_page.dart`、`me_page.dart`、`quota_page.dart`、`consumption_page.dart`。 |
| kotlin/com/water/widget/DailySignInPlanner.kt | CORE | `bb1c35be02f0 → bb1c35be02f0` 相同 | 签到规划。 |
| kotlin/com/water/widget/DeviceAddActivity.kt | MOVED | `f00c37fc6269 → —` | bridge：`DeviceApiImpl.kt:77`（`saveDevice` 校验/写入 L72-88）、`ScanApiImpl.kt:31`（扫码结果 + `DeviceIdParser` 映射 L119-145）、`:70`（相机权限 L146-152）、`:111`（ScannerConfig L93-110）。UI：`lib/features/device_add/add_device_page.dart`。 |
| kotlin/com/water/widget/DeviceIdParser.kt | CORE | `a1f92f82b7ae → a1f92f82b7ae` 相同 | 设备号解析/归一化。 |
| kotlin/com/water/widget/LoginActivity.kt | MOVED | `fcc8bc0c2725 → —` | bridge：`LoginApiImpl.kt:22`（`loadCaptcha` L78-103）、`:30`（`sendSms` L105-134）、`:40`（`doLogin` L136-155）、`:46`（`handleLoginResult` L157-192）、`:73`（`fetchUidAsync` L194-204）、`:98`（手机号校验 L211）。UI：`lib/features/login/login_page.dart`。 |
| kotlin/com/water/widget/LoginStatusStore.kt | CORE | `f2280f410b4e → f2280f410b4e` 相同 | 登录状态内存流。 |
| kotlin/com/water/widget/ScoreActivity.kt | MOVED | `b19c1a7750c0 → —` | bridge：`StatsApiImpl.kt:45`（`loadBillPage` L74-100）、`:84`（`loadBill` L102-124）、`ScoreApiImpl.kt:20`（`refreshScores` L39-64）、`:27`（登录失效优先级 L52-56）。UI：`lib/features/quota/widgets/score_section.dart` + `lib/features/consumption/consumption_page.dart`（D39 拆分）。 |
| kotlin/com/water/widget/TaskExecutionCoordinator.kt | CORE | `ff6a582e2629 → ff6a582e2629` 相同 | 任务租约协调。 |
| kotlin/com/water/widget/TaskForegroundService.kt | ANDROID-COMPONENT | `add7cc0decf0 → c62c888cfc69` 不同（允许） | 任务前台 Service（30 KB）。唯一差异是通知配色一行（D48）；归一化后一致。 |
| kotlin/com/water/widget/TaskMissionPlanner.kt | CORE | `46fe164b9b72 → 46fe164b9b72` 相同 | 任务清单规划。 |
| kotlin/com/water/widget/TaskNotificationTextFormatter.kt | CORE | `a5abcf01e7ff → a5abcf01e7ff` 相同 | 通知文本（依赖 `ui.TaskLogFormatter`）。 |
| kotlin/com/water/widget/TaskRiskConsent.kt | CORE | `7a0c13555b52 → 7a0c13555b52` 相同 | 风险同意（`task_risk_consent`）。 |
| kotlin/com/water/widget/TaskRunRepository.kt | CORE | `7ef71c337d09 → 7ef71c337d09` 相同 | 任务运行状态/归约器。 |
| kotlin/com/water/widget/ThemeSettings.kt | CORE | `6a8cf2ed785a → 6a8cf2ed785a` 相同 | 旧主题偏好（`appearance_settings`）；Flutter 不读旧键（D14）但文件保留。 |
| kotlin/com/water/widget/TokenImportResolver.kt | CORE | `c3abc4e5385e → c3abc4e5385e` 相同 | Token 导入解析；bridge 只读探测（`LoginApiImpl.kt:87`，B-004 无 UI 入口）。 |
| kotlin/com/water/widget/TokenTaskRateLimiter.kt | CORE | `b80bdb488d47 → b80bdb488d47` 相同 | 限流。 |
| kotlin/com/water/widget/TokenValidity.kt | CORE | `d17e835b74fa → d17e835b74fa` 相同 | 有效性枚举/文案。 |
| kotlin/com/water/widget/WalletActivity.kt | MOVED | `1fa998457f79 → —` | 原钱包页（46 KB）。bridge：`WalletApiImpl.kt:33`（钱包 L112-188）、`:46`（充值产品）、`:67`（可用积分）、`:110`（积分兑换 L254-307）、`:146`（下单/支付宝 L338-465）、`:213`/`:226`（订单核对 L426-465）。UI：`lib/features/quota/widgets/wallet_section.dart` + `exchange_dialog.dart`（D39 合并进额度详情）。 |
| kotlin/com/water/widget/WalletModels.kt | CORE | `970341d982fb → 970341d982fb` 相同 | 钱包模型 + `ScoreExchangeParser`/`WalletResponseParser`。 |
| kotlin/com/water/widget/WaterConsumptionParser.kt | CORE | `5fc4b9caf95c → 5fc4b9caf95c` 相同 | 消费流水解析。 |
| kotlin/com/water/widget/WaterControlState.kt | CORE | `dc9e856075be → dc9e856075be` 相同 | 接水进程内状态流。 |
| kotlin/com/water/widget/WaterEstimate.kt | CORE | `c2b34b363b28 → c2b34b363b28` 相同 | 水量估算。 |
| kotlin/com/water/widget/WaterUsageSettings.kt | CORE | `e125a7300ace → e125a7300ace` 相同 | 水量设置存储（`water_usage_settings`）。 |

### 4.3 `ui/` 包 Kotlin（20 个）

| 文件（src/main/…） | 类别 | sha256 前 12 位 | 证据 / 备注 |
|---|---|---|---|
| kotlin/com/water/widget/ui/AccountsScreen.kt | UI-REPLACED | `0997017fc3d7 → —` | 原账户管理屏；现 `lib/features/me/me_page.dart` + `widgets/account_tile.dart` + `widgets/current_account_card.dart`。备注：`pointsLoginLabel`/登录状态标签（L67-71）搬入 `AccountApiImpl.kt:131`。 |
| kotlin/com/water/widget/ui/AppUpdateDialogs.kt | UI-REPLACED | `77f9c92c7982 → —` | 更新对话框；现 `lib/features/me/update_page.dart`（+ `CommonDialog`）。 |
| kotlin/com/water/widget/ui/AutoTaskSettings.kt | MOVED | `ddf186972dd5 → —` | 行为搬入 `SettingsApiImpl.kt:68`（读状态 L31-53）、`:81`（`setEnabled` + 调度 + 通知权限 L68-72）、`:88`（`setTime` + 调度 L55-59）、`:92`（精确闹钟页 L79-82）、`:100`（电池优化页 L84-89）。UI：`lib/features/me/auto_task_page.dart`（D51 补回）。 |
| kotlin/com/water/widget/ui/DashboardScreen.kt | UI-REPLACED | `7bbc153d3503 → —` | 原主页三页签（54 KB）；现 `lib/features/home/home_page.dart`（CONTROL）、`lib/features/me/me_page.dart`（MINE）、`lib/features/tasks/tasks_page.dart`（TASK）+ 外壳 `lib/app/app_shell.dart`。 |
| kotlin/com/water/widget/ui/DashboardUiState.kt | CORE | `f839420a31d4 → f839420a31d4` 相同 | 虽在 ui 包，零 Compose 依赖且被 CORE 引用（D1），按 CORE 处理。 |
| kotlin/com/water/widget/ui/DashboardViewModel.kt | MOVED | `da85a221229a → —` | bridge：`AccountApiImpl.kt:69`（`publish` 聚合 L145-189）、`:87`（`selectAccount` L137-143）、`DeviceApiImpl.kt:140`（`stopDevice` L107-135）。Dart 侧对应 `lib/features/home/home_controller.dart`。 |
| kotlin/com/water/widget/ui/LoginScreen.kt | UI-REPLACED | `1d0f5d0bab29 → —` | 现 `lib/features/login/login_page.dart` + `widgets/login_form.dart` + `widgets/login_header.dart`。 |
| kotlin/com/water/widget/ui/LoginUiState.kt | MOVED | `f5d49b7a6a6c → —` | 逐字复制到 `bridge/LoginUiState.kt:1`（仅改包名/import；正文 40 行与原文完全一致，已核验）。 |
| kotlin/com/water/widget/ui/ScoreDashboardScreen.kt | UI-REPLACED | `1a6d281e4012 → —` | 积分/消费列表屏；现 `lib/features/quota/widgets/score_section.dart` + `lib/features/consumption/consumption_page.dart` + `widgets/bill_card.dart`。 |
| kotlin/com/water/widget/ui/ScoreUiState.kt | MOVED | `937e0d5ebfd9 → —` | 逐字复制到 `bridge/ScoreUiState.kt:1`（正文 152 行完全一致）。 |
| kotlin/com/water/widget/ui/TaskLogFormatter.kt | CORE | `52c0ce73a86c → 52c0ce73a86c` 相同 | 纯格式化，被 CORE 引用（D1）。 |
| kotlin/com/water/widget/ui/TaskRiskDialog.kt | UI-REPLACED | `9264d742a9dd → —` | 现 `lib/features/tasks/widgets/task_risk_dialog.dart`（文案逐字沿用、不可关闭）。 |
| kotlin/com/water/widget/ui/TaskScreen.kt | UI-REPLACED | `d61157967722 → —` | 现 `lib/features/tasks/tasks_page.dart` + `widgets/task_status_card.dart` + `widgets/task_record_card.dart`。 |
| kotlin/com/water/widget/ui/TaskUiState.kt | MOVED | `51f5c3b2b960 → —` | 逐字复制到 `bridge/TaskUiState.kt:1`（正文 45 行完全一致）。 |
| kotlin/com/water/widget/ui/UsageHistoryStore.kt | CORE | `1dfc3ec54354 → 1dfc3ec54354` 相同 | 用水历史存储，被 `WaterService` 引用（D1）。 |
| kotlin/com/water/widget/ui/WaterAdaptive.kt | UI-REPLACED | `c050d4c0919c → —` | 响应式布局工具；现由 `lib/app/app_shell.dart:127`（内容限宽）+ `:203`（≥600dp `NavigationRail`）承担，页面用 `LayoutBuilder`/`ConstrainedBox`。 **注意：此文件不在 `pre-flutter` tag 中**（见附录 A）。 |
| kotlin/com/water/widget/ui/WaterBillUiState.kt | MOVED | `d08e4f79b52a → —` | 逐字复制到 `bridge/WaterBillUiState.kt:1`（正文 54 行完全一致）。 |
| kotlin/com/water/widget/ui/WaterPullRefresh.kt | UI-REPLACED | `2c1fc39e2e8d → —` | miuix 下拉刷新包装；现统一用 `RefreshIndicator`（`home_page.dart:72`、`tasks_page.dart:100`、`me_page.dart:49`、`quota_page.dart:69`、`consumption_page.dart:47`）。miuix 依赖已移除。 |
| kotlin/com/water/widget/ui/WaterTheme.kt | UI-REPLACED | `ece60318de01 → —` | 主题 token；现 `lib/theme/`（`app_tokens.dart`、`app_color_scheme.dart`、`app_typography.dart`、`app_theme.dart`），数值来源 `docs/design-spec.md`（D16/D17）。 |
| kotlin/com/water/widget/ui/WaterUsageSettings.kt | MOVED | `b10440bca59b → —` | 校验与保存搬入 `SettingsApiImpl.kt:38`（金额/水量/比例校验 L70-74 + `WaterUsageSettings.save` L51-52，D31 校验只在 Kotlin）。UI：`lib/features/me/water_usage_page.dart`。 |

## 5. UNACCOUNTED 清单

**无。** 59 个文件全部落入 5 类之一：28 CORE + 6 ANDROID-COMPONENT + 14 MOVED + 11 UI-REPLACED = 59。

核验方式（不靠人工数数）：以 `legacy/src/main` 的 59 个 java/kotlin 文件为全集，逐文件分流后求和 = 59；任何未命中上述四类的文件会被 §4 的表格漏掉，因此表格行数本身即为证。若后续有人新增/删除原工程文件，本表需重跑 §6 的命令重建，而不是补行。

风险提示（不构成 UNACCOUNTED）：`UI.java` 与 `ui/WaterAdaptive.kt` 的「取代者」是**通用机制**（`SystemUiOverlayStyle`、`NavigationRail`/限宽）而不是一对一文件，F1+ 若要逐像素回归，需人工核对状态栏图标明暗与宽屏断点（600dp）。

## 6. 附录 A：与 `pre-flutter` tag 的关系（证明「差异不是迁移引入」）

命令：

```bash
git log -1 --format='%H %ci' pre-flutter        # 86566185aac1 2026-10-22
git ls-tree -r --name-only pre-flutter -- src/main | grep -E '\.(java|kt)$' | wc -l   # 58
# 逐文件：git rev-parse pre-flutter:src/main/<rel> 对比 git hash-object legacy/src/main/<rel>
```

结果：

- tag 58 个源文件；`legacy/src/main` 59 个。**仅 tag 缺少** `src/main/kotlin/com/water/widget/ui/WaterAdaptive.kt`（该文件在会话 0 前已存在但未提交，会话 9 随 `git mv` 一并提交）。
- 与 tag 内容不同的 17 个文件：`Account.java`、`UI.java`、`AccountsActivity.kt`、`ConfigActivity.kt`、`DeviceAddActivity.kt`、`LoginActivity.kt`、`ScoreActivity.kt`、`ThemeSettings.kt`、`ui/AccountsScreen.kt`、`ui/AutoTaskSettings.kt`、`ui/DashboardScreen.kt`、`ui/DashboardUiState.kt`、`ui/LoginScreen.kt`、`ui/LoginUiState.kt`、`ui/ScoreDashboardScreen.kt`、`ui/TaskRiskDialog.kt`、`ui/TaskScreen.kt`。
- 这 17 个里只有 3 个属于 34 个 CORE 文件：`Account.java`、`ThemeSettings.kt`、`ui/DashboardUiState.kt` —— 与 `check_core_vs_tag.sh` 的 `BASELINE` 完全一致（会话 0 前既有未提交改动，非迁移引入）。其余 14 个是 UI/BOUNDARY 文件，`legacy/` 与 Flutter 副本的关系由 §4 的 MOVED/UI-REPLACED 证据交代。
- 会话 8 的 4 个允许差异文件只在 Flutter 副本里改过，`legacy/` 仍与 tag 一致；`check_core_vs_tag.sh` 因此对它们要求「与 tag 完全相同」。

## 7. 附录 B：比对命令与结果摘要（可复现）

环境：Windows + pwsh，Git 2.x，bash 用 `C:\Program Files\Git\bin\bash.exe`。仓库根执行。

```powershell
# 1) 逐字节比对（sha256，两侧独立计算；前 12 位见 §4）
$src='legacy/src/main'; $dst='flutter_app/android/app/src/main'
Get-ChildItem $src -Recurse -File -Include *.java,*.kt | ForEach-Object {
  $rel = $_.FullName.Substring((Get-Location).Path.Length+1) -replace '\\','/'
  $rel = $rel.Substring('legacy/'.Length)
  $a=(Get-FileHash $_.FullName -Algorithm SHA256).Hash
  $bPath = Join-Path $dst ($rel -replace '/','\')
  $b = if (Test-Path $bPath) { (Get-FileHash $bPath -Algorithm SHA256).Hash } else { 'MISSING' }
  "{0}`t{1}`t{2}" -f $rel, $(if($a -eq $b){'SAME'}else{'DIFF'}), $a.Substring(0,12)
}
```

结果摘要：`59 个文件 → 30 SAME / 4 DIFF / 25 MISSING`。

```bash
# 2) 字节级比对（不依赖哈希，直接 cmp）+ 会话 8 归一化校验
bash flutter_app/tool/check_core_unchanged.sh
# => check_core_unchanged: OK（34 个 CORE 文件与原仓库一致；其中 4 个仅允许 Intent 目标/通知颜色差异）

# 3) 4 个允许差异的规模（git diff --no-index）
git diff --no-index --stat legacy/src/main/java/com/water/widget/AppNotifications.java \
  flutter_app/android/app/src/main/java/com/dayu/zhishui/AppNotifications.java
```

| 文件 | 变更规模 | 结论 |
|---|---|---|
| `AppNotifications.java` | 7 行新增 / 2 行删除 | Intent 目标 + 颜色行 + import |
| `WaterTileService.java` | 3 行新增 / 2 行删除 | Intent 目标 + 恢复常量归属 |
| `WaterWidgetProvider.java` | 2 行新增 / 1 行删除 | Intent 目标 + 路由 extra |
| `TaskForegroundService.kt` | 1 行新增 | `setColor(notification_accent)` |

```bash
# 4) bridge 搬运证据
grep -rn "moved from" flutter_app/android/app/src/main/kotlin/com/dayu/zhishui/
```

结果摘要：15 个 bridge 文件共 **56** 处 `// moved from` 注释，指向 17 个源文件 —— 其中 15 个是原 UI/BOUNDARY 文件（§4 的 14 个 MOVED + `ui/AccountsScreen.kt`），另 2 个是 CORE 文件（`AppUpdates.kt`、`TokenImportResolver.kt`，作为逻辑来源被引用，不是搬运对象）。按文件计：`ConfigActivity.kt` 13 处、`WalletActivity.kt` 7、`LoginActivity.kt` 6、`AutoTaskSettings.kt` 5、`AppUpdateViewModel.kt`/`ScoreActivity.kt`/`AccountsActivity.kt`/`DeviceAddActivity.kt` 各 4、`DashboardViewModel.kt` 3、其余 7 个文件各 1。

```bash
# 5) 4 个「逐字复制」的 UiState：去掉 package/import/搬运注释后正文比较
#    legacy: ui/{Login,Score,Task,WaterBill}UiState.kt  vs  bridge/ 同名文件
```

结果：4 个文件正文行数（40/152/45/54）与内容**完全一致**，仅包名/import 与首行 `// moved from` 注释不同 —— 支持「MOVED（逐字搬运）」而非「重写」。

## 8. 与其它文档的关系

- `docs/bridge-inventory.md`：本文 MOVED 的 14 个文件对应的**通道方法级**明细（Dart 调用方 → 通道方法 → Kotlin 适配 → 核心方法、线程、错误码）。
- `docs/parity-report.md`：本文 UI-REPLACED 的 11 个文件对应的**用户可见功能**对等表（README 功能清单 + 逐 Activity/Composable）。
- `docs/core-change-allowlist.md`：CORE 修改白名单（当前为空表）。`check_core_unchanged.sh` 目前**不读取**该清单，见 PROGRESS 的 F0 结论。
- 旧版本文（会话 0）已删除，其 CORE/UI/BOUNDARY「代码纯度」分类不再作为 AGENTS §3.1 的依据；CORE 清单以本文件 **§4 中类别为 CORE 的 28 个文件 + 类别为 ANDROID-COMPONENT 的 6 个文件** 为准（`check_core_unchanged.sh` 的 34 文件清单 = 28 + 6，完全对应）。
