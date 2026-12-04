# 第三方代码复用登记

> 规则见 `AGENTS.md` 阶段二 D：复制或改写外部项目代码前先读 LICENSE 原文；许可证不明确或
> 与本项目不兼容时**不复制**，只参考视觉与交互；复制/改写后在文件头注明来源文件、commit
> hash、许可证，并登记到本文件。

本项目整体采用 **GPL-3.0**（决定 D13，见 `docs/PROGRESS.md`），与 GPL-3.0 兼容。
完整版权、上游 MIT 与逐项许可类型见 `NOTICE.md`、`LICENSE-MIT` 与 `THIRD_PARTY_NOTICES.md`。

## 1. FlClash（含 `prism_ui` 设计系统子模块）

| 项目 | 内容 |
|---|---|
| 仓库 | https://github.com/concord-net/FlClash |
| 版本 | v0.9.5（另参考 v0.8.19 的 `CommonCard`/`InfoHeader` API 命名） |
| 许可证 | GPL-3.0 |
| 关系 | **复用/改写**（会话 0–3） |
| 派生文件 | `flutter_app/lib/theme/*`、`flutter_app/lib/widgets/*`（`CommonCard`、`InfoHeader`、`SectionTitle`、`ListItem`、`ListItemGroup`、`StatusChip`、`EmptyState`、`LoadingSkeleton`、`CommonBottomSheet`、`CommonDialog`、`SwitchListItem`、`MetricCard`、`AmountText`） |
| 文件头声明 | 每个派生文件首行注明「Portions derived from FlClash (GPL-3.0 …)」，见 `NOTICE.md` |

## 2. PiliPlus（F3：悬浮底栏视觉参考）

| 项目 | 内容 |
|---|---|
| 仓库 | https://github.com/bggRGjQaUbCoE/PiliPlus |
| commit | `217fb54f51f6764176319bbdedab2a7522d75401`（Release 2.2.1，2026-11-14） |
| 许可证 | **GPL-3.0**（`LICENSE` 为 GNU GPL v3 全文，`Version 3, 29 June 2007`） |
| 位置 | 本机临时目录浅克隆（`git clone --depth 1`），**未进入本仓库** |
| 关系 | **仅参考视觉与交互，未复制任何代码** |

只读了这几个文件，未通读仓库：

- `lib/common/widgets/floating_navigation_bar.dart`（底栏本体）
- `lib/pages/main/view.dart`（底栏挂载、宽屏 `NavigationRail`/`NavigationDrawer` 切换、滚动隐藏）
- `lib/common/widgets/main_layout.dart`（底栏与 body 的叠放关系）
- `lib/pages/common/common_page.dart`（滚动收起/出现的通知逻辑）

**为什么即便同为 GPL-3.0 也没有复制**：该文件头第一行是 Flutter 官方的 BSD-3-Clause 版权声明
（「Copyright 2014 The Flutter Authors… found in the LICENSE file」），说明它是 Flutter
`NavigationBar` 的派生文件；其尺寸（64dp 高、86×56 指示器）、私有 `_NavigationBarDefaultsM3`
复制件与默认色都是 PiliPlus 自有取舍。与其把一份 773 行、含私有 Flutter 实现副本的文件搬进来，
不如按其视觉思路用官方 `NavigationBar` 重写（本项目实现见
`flutter_app/lib/widgets/floating_nav_bar.dart`，文件头已写明来源与「未复制代码」）。
因此本项目**没有** PiliPlus 派生文件，`NOTICE.md` 无需追加。

## 3. InstallerX-Revived

| 项目 | 内容 |
|---|---|
| 仓库 | https://github.com/wxxsfxyzm/InstallerX-Revived |
| 许可证 | 未核查（F3 只作视觉参考，未读其源码） |
| 关系 | **仅视觉参考**（原生 Compose 实现，无法直接用于 Flutter） |

## 4. pub 包源码

| 包 | 版本 | 许可证 | 关系 |
|---|---|---|---|
| `animations` | 3.0.0 | BSD-3-Clause（`flutter/packages` 官方仓库） | 作为依赖引入，不复制源码（`FadeThroughTransition` 直接 import） |
| `material_ui` (`flutter_riverpod`/`shared_preferences`/`dynamic_color`/`pigeon`) | 见 `pubspec.lock` | 各自 BSD/MIT/Apache | 作为依赖引入 |

> 读第三方包源码用于「确认 API 行为」（AGENTS 阶段二 E）不算复用，但结论记入
> `docs/PROGRESS.md` 的决定记录。

## 5. material_3_expressive（F4.5：M3E 组件库，源码落地）

| 项目 | 内容 |
|---|---|
| 仓库 | https://github.com/paadevelopments/material_3_expressive |
| 版本 | **1.2.3**，固定版本（`pubspec.yaml` 的 path 依赖，不用 `^`） |
| 许可证 | **MIT**（`LICENSE`：MIT License, Copyright (c) 2026 Paa Developments）；与项目 GPL-3.0 兼容 |
| 发布 | 2026-11-18（pub.dev API） |
| 关系 | **原样复制**上游包源码到 `flutter_app/third_party/material_3_expressive/`，未改一行；只裁掉 `example/`、`test/`、`analysis_options.yaml` |
| 文件头声明 | 上游 MIT 头保留在 `LICENSE`/`NOTICE.md`；`third_party/README.md` 记录版本、复制范围与升级步骤 |
| 为什么复制而非只依赖 pub | F4.5 要求「官方或已下载到本地的组件库」，固定字节便于评审与复现；版本固定在 1.2.3 |

