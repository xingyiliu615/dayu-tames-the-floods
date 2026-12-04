# M3 / M3 Expressive 组件索引（F4.5 步骤 2c）

> 生成方式：对 `flutter_app/third_party/material_3_expressive/lib/components`、`material_ui-1.12.0/lib`
> 与 SDK `packages/flutter/lib/src/material` 做 grep（类名/文件名），未通读源码；URL 为
> m3.material.io 实测可访问的 slug（`top-app-bar` 已 301 到 `app-bars`）。
> 来源：`包` = material_3_expressive **1.2.3**（`third_party/`，path 依赖）；`SDK` = material_ui 1.12.0；
> `animations` = flutter/packages 官方包 3.0.0。

| 官方组件 | m3.material.io | Flutter 类名（来源） | 文件 | 本应用拟用位置 |
|---|---|---|---|---|
| FAB menu | [components/fab-menu/overview](https://m3.material.io/components/fab-menu/overview) | `M3EFabMenu`、`M3EFabMenuController`（包） | `third_party/material_3_expressive/lib/components/fab_menu/m3e_fab_menu.dart` | 首页「添加设备」唯一入口（扫码/手动） |
| 连接式按钮组（单选） | [components/button-groups/overview](https://m3.material.io/components/button-groups/overview) | `M3EButtonGroup`、`M3EButtonGroupItem`（包；默认单选） | `.../button_group/m3e_button_group.dart` | 钱包/积分分段、深色三档、更新源 |
| 切换按钮（选中形状形变） | [components/button-groups/overview](https://m3.material.io/components/button-groups/overview) | `M3EButton`（`isSelected` + `shape`，选中 round↔square 形变）（包） | `.../buttons/m3e_buttons.dart`、`.../buttons/components/m3e_button_selection_shape.dart` | 设备「启动/停止」（选中＝运行中） |
| 分体按钮 | [components/split-button/overview](https://m3.material.io/components/split-button/overview) | `M3ESplitButton`（包） | `.../split_buttons/m3e_split_buttons.dart` | 设备溢出操作（可选） |
| 浮动工具栏 | [components/toolbars/overview](https://m3.material.io/components/toolbars/overview) | `M3EToolbar.floating`（包） | `.../toolbars/m3e_toolbars.dart` | `NAV_STYLE=floating_toolbar` 时的底栏 |
| Loading indicator | [components/loading-indicator/overview](https://m3.material.io/components/loading-indicator/overview) | `M3ELoadingIndicator`、`M3EExpressiveLoadingIndicator`（包） | `.../loading_indicator/m3e_loading_indicator.dart` | 骨架屏替换、按钮内嵌加载 |
| 波浪线性进度（确定） | [components/progress-indicators/overview](https://m3.material.io/components/progress-indicators/overview) | `M3EProgressIndicator.linearWavy(value:)`（包） | `.../progress_indicators/m3e_progress_indicators.dart` | 设备运行/可量化进度 |
| 波浪线性进度（不确定） | [components/progress-indicators/overview](https://m3.material.io/components/progress-indicators/overview) | `M3EProgressIndicator.linearWavy()`（value 为空）（包） | 同上 | 任务运行中 |
| 波浪圆形进度 | [components/progress-indicators/overview](https://m3.material.io/components/progress-indicators/overview) | `M3EProgressIndicator.circularWavy`（包） | 同上 | 按钮内嵌圆形进度（备选） |
| 导航栏 | [components/navigation-bar/overview](https://m3.material.io/components/navigation-bar/overview) | `M3ENavigationBar`（包） | `.../navigation_bar/m3e_navigation_bar.dart` | 底部三页签（NAV_STYLE=navigation_bar） |
| 导航轨 | [components/navigation-rail/overview](https://m3.material.io/components/navigation-rail/overview) | `M3ENavigationRail`（包） | `.../navigation_rail/m3e_navigation_rail.dart` | 宽屏 ≥600dp |
| 顶栏（small / medium·large flexible） | [components/app-bars/overview](https://m3.material.io/components/app-bars/overview) | `M3EAppBar.top(variant: M3EAppBarVariant.small/mediumFlexible/largeFlexible/medium/large)`（包） | `.../app_bars/m3e_app_bars.dart` | 各页顶栏（随滚动收起） |
| 卡片 | [components/cards/overview](https://m3.material.io/components/cards/overview) | `M3ECard`（`M3ECardVariant.elevated/filled/outlined`）、`M3ECardGroup`（包） | `.../cards/m3e_cards.dart` | 首页额度/统计/设备卡 |
| 列表（分段列表） | [components/lists/overview](https://m3.material.io/components/lists/overview) | `M3EList`（`M3EListStyle.segmented`）、`M3EListItem`、`M3EExpandableItem`（包） | `.../lists/m3e_lists.dart`、`.../lists/components/m3e_list.dart` | 「我的」设置分组、任务记录分组 |
| 对话框 | [components/dialogs/overview](https://m3.material.io/components/dialogs/overview) | `M3EDialog`、`M3EDialogActions`、`M3EFullScreenDialog`（包） | `.../dialogs/m3e_dialogs.dart` | 风险提示、二次确认、兑换 |
| 底部弹窗 | [components/bottom-sheets/overview](https://m3.material.io/components/bottom-sheets/overview) | `M3EBottomSheet`、`M3EBottomSheetModalHost`（包） | `.../bottom_sheets/m3e_bottom_sheets.dart` | 色板、设备操作、多档位弹层 |
| Snackbar | [components/snackbar/overview](https://m3.material.io/components/snackbar/overview) | `M3ESnackbar`、`M3ESnackbarHost`（包） | `.../snackbar/m3e_snackbar.dart` | 操作结果/撤销 |
| 菜单 | [components/menus/overview](https://m3.material.io/components/menus/overview) | `M3EMenu`、`M3EMenuItem`、`M3EMenuPopup`（包） | `.../menus/m3e_menus.dart` | 设备溢出菜单、账号菜单 |
| Chip | [components/chips/overview](https://m3.material.io/components/chips/overview) | `M3EChip`、`M3EChipGroup`（包） | `.../chips/m3e_chips.dart` | 状态标签、仅看失败筛选 |
| Switch | [components/switch/overview](https://m3.material.io/components/switch/overview) | `M3ESwitch`（包） | `.../switch_control/m3e_switch_control.dart` | 设置开关 |
| 文本框 | [components/text-fields/overview](https://m3.material.io/components/text-fields/overview) | `M3ETextField`（filled/outlined）（包） | `.../text_fields/m3e_text_fields.dart` | 登录、设备别名、金额 |
| 刷新指示器 | m3.material.io 无独立页（`pull-to-refresh`/`swipe-refresh` 实测 404） | `M3ERefreshIndicator`（包） | `.../refresh_indicator/m3e_refresh_indicator.dart` | 首页/额度/消费记录下拉刷新 |
| 分段按钮（备用） | [components/segmented-buttons/overview](https://m3.material.io/components/segmented-buttons/overview) | `M3ESegmentedButton`（包） | `.../segmented_buttons/m3e_segmented_buttons.dart` | 连接式按钮组不可用时的备选 |
| 页签转场 | —（motion 规范） | `FadeThroughTransition`/`SharedAxisTransition`（animations 3.0.0） | pub cache `animations-3.0.0/lib/src/transitions/` | 同级切换/二级页 |
| 预测性返回 | — | `PredictiveBackPageTransitionsBuilder`（SDK） | `material_ui-1.12.0/lib/src/predictive_back_page_transitions_builder.dart` | 系统返回手势 |

## 缺失检查（你点名的 10 项）

| 项 | 结论 |
|---|---|
| 带形状形变的切换按钮 | 有：`M3EButton.isSelected`，选中时 round↔square 半径互换（`m3e_button_selection_shape.dart`） |
| FAB menu | 有：`M3EFabMenu` |
| 连接式按钮组（单选） | 有：`M3EButtonGroup`（默认单选，`selectedIndex`/`onSelectedIndexChanged`） |
| 波浪线性进度（确定/不确定） | 有：`M3EProgressIndicator.linearWavy`，`value` 可空 |
| Loading indicator | 有：`M3ELoadingIndicator`、`M3EExpressiveLoadingIndicator` |
| 刷新指示器 | 有：`M3ERefreshIndicator`（官方 M3 站点无独立文档页） |
| 导航栏 | 有：`M3ENavigationBar` |
| 大/中号 flexible 顶栏 | 有：`M3EAppBarVariant.mediumFlexible/largeFlexible` |
| 卡片 | 有：`M3ECard`（elevated/filled/outlined）、`M3ECardGroup` |
| 分段列表 | 有：`M3EList` + `M3EListStyle.segmented` + `M3EListItem` |

**结论：无缺失，不触发「停下报告」。**
