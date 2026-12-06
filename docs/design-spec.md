# 设计系统规格（会话 3）

> 参考基准：FlClash `v0.9.5`（`lib/`）+ 其设计系统子模块 `prism_ui`（`plugins/prism_ui/lib/`），以及 `v0.8.19` 的 `CommonCard`/`InfoHeader` 命名。
> 本项目实现：`flutter_app/lib/theme/app_tokens.dart`、`app_theme.dart`、`app_typography.dart`、`app_color_scheme.dart`；组件在 `flutter_app/lib/widgets/`。
> 许可证：[A] 复用/改写 FlClash 组件代码，项目整体 GPL-3.0；每个来源文件在代码头注释中保留出处。

## 1. 形状、间距与卡片

| 项目 | 取值 | FlClash 来源 | 本项目落点 |
|---|---|---|---|
| 连续圆角实现 | 所有圆角用 `RoundedSuperellipseBorder`（超椭圆），不用 `RRect`；圆形/胶囊用 1000dp 半径 | `prism_ui/lib/shape.dart:6-97` | `AppShape` / `AppRadius` |
| 圆角刻度 | 4 / 8 / 16 / 20 / 24 / 28 / 1000（xs…xxl, full）；列表分组 26；Alert 34；弹窗顶部 28（无屏幕圆角时） | `prism_ui/lib/shape.dart:6-33`；`sheet.dart:46`；`dialog.dart:20` | `AppRadius.xs…dialog` |
| 卡片圆角 | 默认 16（`AppCorner.md`） | `prism_ui/lib/card.dart:217`（`radius ?? AppCorner.md`） | `AppRadius.md = 16` |
| 指标/主卡圆角 | 移动端 34、桌面 32；内部块 20/22 | `lib/views/dashboard/style.dart:107-114` | `AppRadius.dialog` 用于主卡 |
| 页面水平边距 | 宽 <400：16；400–402：20（leading 16）；>402：20（leading 20） | `prism_ui/lib/metrics.dart:40-61` | `AppSpacing.pageOf(width)` |
| 卡片内边距 | 16（InfoHeader / 基础卡）；dashboard 移动端 20×18 | `metrics.dart:15-16`；`dashboard/widgets/card.dart:13-24` | `AppSpacing.cardPadding` |
| 卡片间距 | 页面分区 16；自绘 section 35；标题下 6；分区内容下 8 | `metrics.dart:20-30,74-78` | `AppSpacing.sectionGap` 等 |
| 卡片填充 | 页面=`surface`；底栏=`surfaceContainer`；卡片=`surfaceContainerHigh`（原 low，高一档；MD3 filled card 官方 Highest，取 High 控制大面积对比）；选中=`secondaryContainer` | MD3 color roles；`prism_ui/lib/surface.dart:25-33`（历史参考） | `AppTheme` scaffold + `CommonCard` |
| 卡片描边 | 无描边（仅键盘/遥控焦点 2dp primary；输入框聚焦描边） | `.agents/surfaces.md` “Nothing else draws an outline” | 卡片 `BorderSide.none` |
| 卡片阴影 | 列表卡无阴影；仅 dashboard 卡有 e1 阴影 | `.agents/surfaces.md`；`dashboard/style.dart:57-101`；`docs/UI_SPEC.md:50` | 全局 elevation 0 |
| 选中态 | 选中项保留自身填充 + primary 勾选标记/徽标；整组选择时实心 `primary`+`onPrimary` | `.agents/surfaces.md` State；`prism_ui/lib/selection_mark.dart` | `CommonCard.selected`：`secondaryContainer` + 勾选小图标 |
| 分区标题 | `InfoHeader`：内边距 16，图标 20 + 12 间距，标题 headline 17 w600、`onSurfaceVariant` 80% | `prism_ui/lib/card.dart:28-105`；`context.dart:75-78` | `InfoHeader` / `SectionTitle` |
| 列表项 | 行高 ≥44（FlClash）；单行上下 15.5、双行 10；leading 槽 24、标题间距 16；尾部次要色 | `metrics.dart:83-104`；`list_row.dart:16-100` | `ListItem`（56/64，满足 48dp） |
| 列表分组 | 首尾圆角 26；行间分隔线 `onSurface` 14%、1dp、缩进 16 | `prism_ui/lib/list_selected.dart:7-16`；`.agents/surfaces.md` Divider | `ListItemGroup` |
| Chip | 高 36 / 图标 20；胶囊；左 16 右 12（有尾部图标）；文字与图标间距 6 | `prism_ui/lib/button.dart`（section 36/20）；`chip.dart:13-69` | `StatusChip`（高 28 的非交互状态 chip） |
| Switch | 轨道 52×32、thumb 24；切换 300ms `easeOutBack`；按压 150ms | `prism_ui/lib/switch.dart:27-43` | `SwitchListItem` |
| 触控目标 | 最小 48dp | `prism_ui/lib/theme_data.dart:11`；`AGENTS.md` §8 | 全部可交互组件 |
| 宽屏内容 | 列表左右边距随宽度 16→20；内容 maxWidth 600–840 | `metrics.dart:40-61`；`docs/UI_SPEC.md:56` | 后续页面使用 `AppSpacing.contentMaxWidth` |

## 2. 弹层、状态与动效

| 项目 | 取值 | FlClash 来源 | 本项目落点 |
|---|---|---|---|
| BottomSheet 档位 | `[9/16, 0.9]`（0.5625 / 0.9），可配置；拖拽吸附 | `prism_ui/lib/snap_sheet.dart:26` | `CommonBottomSheet` 默认 `[0.56, 0.9]` |
| Sheet 手势/圆角 | 顶部圆角 28（有屏幕圆角时取 min(屏幕圆角, 38)）；抓手 28×4、顶部 6；模态遮罩 `scrim` | `sheet.dart:50-64`；`sheet_header.dart:13-33`；`color.dart:328` | `CommonBottomSheet` |
| Dialog | 宽 348、圆角 34、内容区 300；遮罩深色 48% / 浅色 20%；进场 404ms 弹簧、1.2→1.0 | `prism_ui/lib/dialog.dart:20-35`；`color.dart:328-330` | `CommonDialog`（宽 348 / 圆角 34） |
| 空状态 | 内容 maxWidth 320；水平 32 垂直 24；插画 160（矮屏 120）；标题间距 16、描述 8、操作 24；错峰 60ms、上移 12 | `prism_ui/lib/null_status.dart:275-334` | `EmptyState` |
| 骨架屏 | 周期 1600ms，透明度 0.75±0.25；`surfaceContainerHighest` 胶囊；减少动画时静止 | `prism_ui/lib/skeleton.dart:30-100` | `LoadingSkeleton` |
| 动效时长 | 200ms（mid/主题切换）、300ms（common）、220ms（tab 淡入）、150ms（退出/按压）、404ms（alert）、1600ms（骨架） | `metrics.dart:116-117`；`motion.dart:6-7`；`theme_data.dart:13` | `AppDurations` |
| 曲线 | `emphasizedDecelerate` `Cubic(0.05,0.7,0.1,1)`；`standard` `Cubic(0.2,0,0,1)`；`easeOutBack`；`easeInOut` | `theme_data.dart:22-28`；`switch.dart:47-54`；`motion.dart:7` | `AppCurves` |
| 减少动画 | 所有动效读取 `MediaQuery.disableAnimationsOf`，为真时 0ms | `prism_ui/lib/context.dart:62-64` | 各组件统一处理 |

## 3. 主题、状态与字体

| 项目 | 取值/方案 | FlClash 来源 | 本项目落点 |
|---|---|---|---|
| 状态管理 | Riverpod（`flutter_riverpod` 3.x，`ConsumerWidget`/`Notifier`） | `pubspec.yaml:57-60`；`lib/manager/theme_manager.dart` | `ThemeController extends Notifier` |
| 动态取色 | Android 12+ 系统壁纸色；`dynamic_color` 插件；主题色由种子色 + ColorStyle 生成 | `theme_manager.dart`；`prism_ui/lib/color.dart:24-190` | `DynamicColorBuilder` + 开关 |
| 纯黑深色 | `surface*` 系列整体下移 `surface.tone` 个 tone，`surface`/`surfaceDim`/`surfaceContainerLowest` 置纯黑 | `prism_ui/lib/color.dart:305-326` | `buildColorScheme(pureBlack: true)` |
| 深色层级 | dark tones 6/15/21/27（page/card/block/inset），`onSurface` tone 97 | `.agents/surfaces.md` Levels；`color.dart:205-227` | `AppTheme.dark` |
| 字体层级 | MD3 2021 type scale（display→label 15 级）；不打包中文字体 | Flutter M3；`prism_ui/lib/typography.dart`（FlClash 用 iOS scale） | `AppTypography.textTheme` |
| 字体回退 | 系统字体（Android Roboto）+ 中文回退（Noto Sans CJK SC / Noto Sans SC / sans-serif） | `prism_ui/lib/theme_data.dart:94-105` | `AppTypography.fontFallback` |
| 等宽数字 | `FontFeature.tabularFigures()` 用于金额、指标、统计 | `prism_ui/lib/text_style.dart:10-12`；`dashboard/style.dart:120-143` | `AmountText` / `MetricCard` |
| 主题持久化 | 旧版 Kotlin `ThemeSettings`（`appearance_settings`: theme_mode/dynamic_color）仅被旧的 Compose Activity 读取，CORE/Service/Tile/Widget 均不读取 | `docs/core-vs-ui.md:63`；legacy 的 `ThemeSettings.kt`；`SettingsApiImpl.kt:46-59` | Flutter 侧 `shared_preferences`（`theme.mode/dynamic/seed`），不改旧键 |
| 主题设置同步 | 无原生运行时消费者 → 只在 Flutter 保存；旧 `appearance_settings` 键保持不动，覆盖安装不丢数据 | `docs/bridge-inventory.md:137`；本会话确认 | `ThemeStore`（shared_preferences） |

## 4. 原生周边（会话 8）：小部件 / 磁贴 / 通知 / 图标 / 启动页

> 原则：只改样式与点击目标，不改触发条件、文案与数据来源（`docs/PROGRESS.md` D45–D49）。

| 项目 | 取值 | 落点 |
|---|---|---|
| 小部件卡片 | 填充 surface，圆角 24dp（`AppCorner.xl`），无描边/阴影，内边距 16dp，内容在可用高度内垂直居中 | `res/drawable/widget_card_bg.xml`、`res/layout/widget_water.xml` |
| 小部件按钮 | 胶囊（26dp，对齐 `AppShape.full`），填充 primary、文字 onPrimary，高 52dp（≥48dp 触控），15sp `sans-serif-medium` | `res/drawable/widget_button_bg.xml` |
| 小部件文字 | 标题 15sp medium / onSurface；状态 12sp / onSurfaceVariant，居中；**文案与数据来源不变**（仍由 `WaterWidgetProvider.buildViews` 设置） | `res/layout/widget_water.xml` |
| 静态配色（<12 兜底） | 浅色：surface `#F5FAFC`、onSurface `#171C1E`、onSurfaceVariant `#3F484B`、primary `#00677D`、onPrimary `#FFFFFF`；深色：`#171C1E` / `#DDE3E5` / `#BFC8CB` / `#4FD8F0` / `#00363F` | `res/values/colors.xml`、`res/values-night/colors.xml` |
| 动态取色（12+） | 浅色：`system_neutral1_50/900/700` + `system_accent1_600/10`；深色：`system_neutral1_900/50/200` + `system_accent1_500/10` | `res/values-v31/colors.xml`、`res/values-night-v31/colors.xml` |
| 通知 | smallIcon `ic_water_drop`（纯白 alpha 剪影）+ `setColor(@color/notification_accent)`；渠道 ID/名称/重要性/文案保持不变（改渠道名会影响用户已有设置，且属文案逻辑） | `AppNotifications.java`、`TaskForegroundService.kt` |
| 磁贴 | 图标沿用 `ic_water_drop`（系统按主题着色）；`STATE_INACTIVE/ACTIVE` 与标签「启动设备」不变 | `WaterTileService.java`、manifest 的 tile `icon` |
| 启动页 | Android 12+ SplashScreen API：`windowSplashScreenBackground=splash_background`、`windowSplashScreenAnimatedIcon=ic_launcher_foreground`、`windowSplashScreenIconBackgroundColor=splash_icon_background`；Flutter 首帧后切换 `NormalTheme` 仍由 embedding 负责（framework 无 `postSplashScreenTheme`） | `res/values-v31/styles.xml`、`values-night-v31/styles.xml`、`res/drawable/launch_background.xml` |
| 应用图标 | Adaptive Icon（`mipmap-anydpi-v33`：背景色 + 白水滴前景 + `monochrome` themed 层），manifest `icon/roundIcon` 指向 `@mipmap/ic_launcher` | `res/mipmap-anydpi-v33/ic_launcher.xml`、`drawable/ic_launcher_foreground.xml`、`ic_launcher_monochrome.xml` |
| 对比度核对 | 静态浅色文字/卡片 ≥7:1、深色 ≥11:1；动态 accent1_600 按钮 + accent1_10 文字 ≈6.5:1；状态文字 ≥4.5:1 | 本会话按 SDK 内置色值计算并在模拟器核对 |

## 5. 导航（F3）：悬浮底栏与页签转场

> 视觉与交互参考 PiliPlus `lib/common/widgets/floating_navigation_bar.dart`（GPL-3.0，
> commit `217fb54f51f6764176319bbdedab2a7522d75401`），**未复制其代码**；理由与只读文件清单见
> `docs/THIRD_PARTY_REUSE.md`。落点：`flutter_app/lib/widgets/floating_nav_bar.dart`、
> `lib/app/nav_bar_scope.dart`、`lib/app/tab_fade_through.dart`。

| 项目 | 取值 | PiliPlus 对应 | 本项目落点 |
|---|---|---|---|
| 栏体圆角 | **28dp 连续圆角**（`RoundedSuperellipseBorder`） | 栏高一半 = 32dp 全圆角 | `AppCorner.floatingNav` / `AppShape.floatingNav` |
| 栏高 | 64dp | 64dp | `AppSpacing.floatingNavHeight` |
| 栏体外边距 | 左右/底部各 16dp（底部额外叠加系统手势区） | 左右 0 + 底部 8dp + 安全区 | `AppSpacing.floatingNavMargin` |
| 悬浮实现 | `Scaffold.extendBody` + `SafeArea` + `Padding` + `ClipPath(ShapeBorderClipper)` | 自写 `MainLayout` 把底栏画在 body 之上 | `FloatingNavBar` + `AppShell._buildCompact` |
| 底色 | `surfaceContainer`，**零阴影**、无 surfaceTint；外圈 `outlineVariant` 1dp 描边（与页面 surface、卡片 surfaceContainerHigh 各分一档） | `surfaceContainer` + elevation 3 | `AppShell._floatingBar` |
| 选中指示器 | `secondaryContainer` 胶囊（`StadiumBorder`），200ms 滑移 | 半透明黑白 `0x15FFFFFF/0x10000000` + 86×56 自绘 | `AppTheme.navigationBarTheme` |
| 图标 | 24dp，选中 filled `onSecondaryContainer` / 未选中 outlined `onSurfaceVariant` | 24dp 同款切换 | `FloatingNavBar` |
| 标签 | 始终显示，`labelMedium`；选中 `onSurface` + w600 | `alwaysShow`，>1.3× 字体时截断 | `FloatingNavBar` |
| 内容让位 | 页面底部内边距 = 64 + 16 + 安全区 + 8dp | 无统一实现（页面各自处理） | `AppSpacing.floatingNavPageBottom` + `NavBarScope` |
| 页签转场 | M3 **FadeThrough** 300ms（各半 150ms），`MediaQuery.disableAnimations` → 0ms | 无（其页面用 `PageView` + 自定义 TabBarView） | `TabFadeThrough`（`lib/app/tab_fade_through.dart`） |
| 页签存活 | `IndexedStack` + `TickerMode`（隐藏页 Ticker 关闭） | `PageView`/`TabBarView`（页面重排） | `AppShell._pages` |
| 滚动隐藏 | **不实现**（默认关闭） | 可选：`barOffset` 逐像素跟手 / `AnimatedSlide` | — |
| 宽屏 | `NavigationRail`（≥600dp），不显示悬浮底栏 | `NavigationRail` / `NavigationDrawer` 可选 | `AppShell._buildWide` |
| 触觉 | `HapticFeedback.selectionClick` | 无 | `AppShell._select` |
| 模糊 | **禁止**（`BackdropFilter` 会持续合成耗电） | 无 | 测试断言 `find.byType(BackdropFilter)` 为 0 |

## 6. 动效（F4）：按钮形变、波浪进度、刷新与状态过渡

> 查证与取舍见 `docs/PROGRESS.md` D89–D99；规则见 AGENTS §F/G。
> token 全部在 `flutter_app/lib/theme/motion.dart`（`AppMotion`），页面不得写死时长/曲线。
> 本节的形状/曲线来自 Flutter SDK `material_ui` 1.12.0 的 M3 Expressive 默认值（BSD-3-Clause）；
> **未复制任何第三方动效代码**，波浪为按 M3 规格自写。

| 项目 | 取值 / 实现 | 落点 |
|---|---|---|
| 时长 token | `fast` 150、`mid` 200、`number` 250、`common` 300、`page` 300、`dialog` 404、`skeleton` 1600、`morph` 300、`wave` 1500、`list` 250（ms） | `motion.dart` |
| 曲线 | `standard` = `Cubic(0.2,0,0,1)`；`emphasized` = `Cubic(0.05,0.7,0.1,1)`（M3 emphasized decelerate）；`emphasizedAccelerate` = `Cubic(0.3,0,0.8,0.15)` | 同上 |
| 减少动画 | `AppMotion.resolve(context, d)` → `disableAnimations` 时 0；`AppMotion.enabled` 另要求 TickerMode 开启；所有新组件都走这两个入口 | 同上 |
| 启动/停止按钮形变 | 胶囊 **1000dp** ↔ 运行中 **16dp** 连续圆角（M3E 中等按钮选中态值），**300ms emphasized**；图标/文案 AnimatedSwitcher 150–200ms；可见文案固定两字、`minimumSize 104×48`，宽度不变 | `lib/widgets/morph_action_button.dart` |
| 按钮进行中 | 图标位换 18dp 加载圈（文案不变），语义标签「启动中/停止中」；`onPressed` 只在 pending 时为 null（防重复点击不变） | 同上 + `home_device_tile.dart` |
| 波浪进度 | 自写 CustomPainter：线宽 2.5dp、高 8dp、波长 40dp、末端停止点；确定模式静态，不确定模式 32% 波形以 1500ms 周期平移；两端振幅收 0 | `lib/widgets/wavy_progress_indicator.dart` |
| 波浪省电 | 仅在「不确定 + 无减少动画 + TickerMode 开启 + 所在路由 current + 前台」时 repeat；否则停 Ticker、画 35% 处静帧；`RepaintBoundary` 包裹 | 同上 |
| 波浪语义 | `Semantics(label:, value:)`：确定模式 `n%`，不确定模式由调用方给「进行中」；视觉子节点 ExcludeSemantics | 同上 |
| 任务页进度 | 不确定波浪（label「任务执行进度」/value「进行中」），替换原 LinearProgressIndicator | `task_status_card.dart` |
| 设备运行进度 | 设备号下方 8dp 不确定波浪；行高由 48dp 按钮决定，不挤动按钮；不加计时器 | `home_device_tile.dart` |
| 下拉刷新 | M3 当前形态 `RefreshIndicator`：primary / surfaceContainerHigh、stroke 2.5、elevation 0；首页唯一刷新入口 | `home_page.dart` |
| 二级页转场 | 官方 `SharedAxisTransition`（horizontal）300ms；`AppSharedAxisPageTransitionsBuilder` + 公开 API back-gesture 转发器保留预测性返回跟手 | `lib/app/shared_axis_page_transitions.dart`、`app_theme.dart` |
| 设备增删 | `AnimatedList` 按 id 差分：插入 SizeTransition+Fade 250ms、移除收起；内容变化就地更新 | `lib/widgets/animated_item_list.dart` |
| 默认设备切换 | `CommonCard` 的 AnimatedContainer：底色 + 连续圆角 200ms emphasized；勾选/图钉保留 | `common_card.dart` |
| 数字过渡 | 只在数值变化且可解析时播放一次 250ms；首次/相同/非纯数字不播；tabular figures 不变 | `amount_text.dart` |
| 状态图标 | AnimatedSwitcher 缩放 0.85→1 + 淡入 + 底色 AnimatedContainer，200ms；尺寸固定 | `animated_status_icon.dart` |
| 触觉 | success/failure = `lightImpact`；选择 = `selectionClick`；系统关闭时由平台忽略 | `lib/theme/app_haptics.dart` |
| 性能预算 | UI p90 ≤ 7.4ms（模拟器实测）；静止首页 0 帧/0 重建；运行中只有波浪每帧重绘；raster 真机待测 | `docs/PROGRESS.md` F4 §4 |

## 7. 品牌标识（F6）

> 选定方案：空碗 + 悬停水珠。纸色 `#F4EFE3`、深青 `#00677D`、碗内 `#00363F`、
> 水珠种子色 `#0097A7`、柔光 `#7FE0EC`。全部图形手写 SVG，无文字，不引用第三方标识。

| 项目 | 取值 / 实现 | 落点 |
|---|---|---|
| 展示版 SVG | 1024 画布，纸底 + 细环 + 碗/水珠；碗体水平居中、略低于画面中心；碗托上压 30px 与碗身无接缝 | `docs/logo/explorations/bowl-drop.svg` |
| 512 展示图 | 由同一 SVG 按 512/1200 比例重排；README 使用 | `docs/logo/logo-512.svg`、`logo-512.png` |
| 应用内标识 | 512 纸底方形，碗/水珠放大到 90%；关于页徽章使用 | `docs/logo/logo-mark.svg`、`logo-mark.png`、`flutter_app/assets/logo/logo-mark.png` |
| 自适应图标背景 | 固定 `#00677D`，不跟随动态取色；保证纸色前景始终可辨 | `res/values*` 的 `ic_launcher_background` |
| 自适应图标前景 | 108dp，图形外接矩形 50×48.8dp（≤52×52dp，居中），落在 66dp 安全区；纸色碗 + 深色碗内 + 浅青水珠 | `res/drawable/ic_launcher_foreground.xml` |
| 单色层 | 108dp 实心碗 + 水珠，系统按壁纸着色 | `res/drawable/ic_launcher_monochrome.xml` |
| Android 12+ 启动页 | 复用前景层；图标底固定 `#00677D`；启动页底色仍随浅/深色资源 | `res/values-v31/styles.xml`、`values*` |
| 通知小图标 | 只保留 Logo 的水滴，24dp 下比整只碗清楚；纯白 alpha | `res/drawable/ic_water_drop.xml` |
| 磁贴 / 小部件标题图标 | 24dp 视口内 20dp 的碗+水珠，纯白由系统着色 | `res/drawable/ic_logo_mark.xml`、`AndroidManifest.xml`、`widget_water.xml` |
| 小部件预览 | `android:previewImage="@drawable/widget_preview"`（4×2 PNG，选择器直接显示标题/按钮/状态；`previewLayout` 在 Pixel Launcher 上显示空白，已移除） | `res/xml/widget_info.xml`、`res/drawable-nodpi/widget_preview.png` |
| 关于页徽章 | 56dp 纸色圆框；形状用与底部悬浮栏相同的 `StadiumBorder`，1dp 种子色 35% 边框；内嵌 40dp 标识 | `lib/features/me/about_page.dart`、`AppColors.logoPaper`、`AppSizes.logoBadge` |
| 导出脚本 | 从 `bowl-drop.svg` 生成 SVG/PNG/Android 矢量，颜色按角色映射 | `docs/logo/tools/export_logo.py` |

## 8. 实时更新 / 动态岛（P12）

> 依据：Android 16 Live Updates（Promoted ongoing notifications）官方要求与 Apple Live Activities / Dynamic Island HIG。
> 本项目是 Android 应用，不在 iOS 上运行；Apple HIG 只用于“动态岛/实时活动”的通用呈现原则（紧凑、一眼可读、只放必要信息、结束态短暂保留），不复制其代码或平台 API。

| 原则 | 官方要点 | 本项目落点 |
|---|---|---|
| 资格（Android） | 通知必须是 Standard / BigText / Call / Progress / Metric 样式之一；必须 `setRequestPromotedOngoing(true)`；必须 ongoing；Manifest 声明 `POST_PROMOTED_NOTIFICATIONS`；渠道重要性不得为 `IMPORTANCE_MIN` | `AppNotifications.waterProgress` 用 BigTextStyle + ongoing + 置顶；`TaskNotifications` 用 ProgressStyle + ongoing + 置顶；渠道为 `IMPORTANCE_LOW` |
| 状态芯片 | `setShortCriticalText` 只在能完整容纳时显示，官方建议 ≤7 字符 | 统一上限 6 字符：`接水中`、`结算中`、`¥0.16`、`12/30`、`已完成` |
| 进度条 | 有明确分母才画确定进度；不要用无意义的 indeterminate 线 | 任务优先“今日积分 X/Y”，无总分时退回“已完成项/总项数”；接水没有百分比目标，改用原生计时器，不画假进度条 |
| 信息密度（Apple HIG） | Compact 只放一眼能懂的关键信息；Expanded 才承载细节；避免把账号、说明、多个指标堆进紧凑视图 | 标题一行、正文一行、芯片一个；去掉 `1/1` 账号序号、设备名堆叠和“预估水量结算后显示”等解释 |
| 结束态 | 实时活动结束后应尽快进入完成态并移除；不要长期保留“进行中”外观 | 任务完成岛保持 8 秒后移除；接水结算态保持 20 秒后移除；失败/需处理的结果才发普通结果通知 |
| 时间/一致性 | 同一活动在各呈现面使用同一时间口径；计时器由系统原生渲染 | 接水使用 `setUsesChronometer(true)` + 服务端会话起点；任务用递增的任务/积分计数，不自造时间戳 |
| 用户控制 | 用户可在系统设置关闭实时更新；关闭后必须降级为普通通知 | `canPostPromotedNotifications()` 为 false 时不请求置顶，只发普通通知；通知权限关闭时回退 Toast/结果通知 |

参考：
- [Create live update notifications（Android Developers）](https://developer.android.com/develop/ui/views/notifications/live-update)
- [Progress-centric notifications / ProgressStyle（Android Developers）](https://developer.android.com/about/versions/16/features/progress-centric-notifications)
- [Live Activities（Apple Human Interface Guidelines）](https://developer.apple.com/design/human-interface-guidelines/live-activities)

实现与参数见 `docs/PROGRESS.md` 的 P12 记录；通知文案在 `WaterNotificationTextFormatter.kt` / `TaskNotificationTextFormatter.kt`，构建在 `AppNotifications.java` / `TaskNotifications.kt`。

## 9. 登录三级步骤（P14）

> 目标：与首页同一套 MD3 视觉层级，而不是把三个输入框堆在一张长表单里。
> 详细方案、交互与截图见 `docs/login-redesign.md`。

| 项目 | 取值 / 实现 | 落点 |
|---|---|---|
| 步骤 | 手机号 → 图形验证码 → 短信验证码；每步一个输入框 | `LoginStep` / `LoginController` |
| 步骤操作 | 每步「确定」+「返回上一级」；第 1 步返回即退出 | `LoginStepActions` |
| 顶部进度 | 三段 `LinearProgressIndicator`（方案 A）/ 三级摘要（B）/ 时间线（C）/ 大号编号（D） | `lib/features/login/schemes/` |
| 容器 | 官方 `CommonCard`（surfaceContainerHigh）+ 主操作 `FilledButton`，无阴影、无自绘形状 | `CommonCard` / `FilledButton` |
| 焦点 | 进入下一步自动聚焦；图形码刷新后回到图形码输入框 | `LoginPage` |
| 文案 | 步骤标题/说明/按钮/隐私说明全部在 `strings_login.dart` | `lib/l10n/strings_login.dart` |
| 方案开关 | 发布版默认 `flow`；`--dart-define=LOGIN_SCHEME=...` 预览；debug 顶栏切换 | `login_scheme.dart` |
| 动效 | 步骤切换 200ms（`Durations.short4`），系统移除动画时 0ms；无循环动画 | `LoginPage` |
| 无障碍 | 错误 liveRegion、按钮启用态语义、触控 ≥48dp、200% 字体不截断 | 组件测试 + 设计审查 |
| 与欢迎页 | 欢迎页不再内嵌旧表单，统一进入 `LoginPage` | `welcome_page.dart` |
