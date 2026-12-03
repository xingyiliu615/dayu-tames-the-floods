# F4.5 M3E 能力裁决（2026-12-03）

## 1a 环境
- Flutter 3.50.1 stable / Dart 3.14.0；pubspec 已用官方 `material_ui: ^1.1.0`（解析 1.12.0），lib 31 个文件全部 import `package:material_ui`，`package:flutter/material.dart` 0 处 → 换包无需批量替换。

## 1b 官方有无（grep -rli：material_ui-1.12.0/lib + SDK packages/flutter/lib/src/material）
| 关键字 | 官方 | 位置 |
|---|---|---|
| FabMenu / FloatingActionButtonMenu | 无 | — |
| ButtonGroup | 无 | — |
| SplitButton | 无 | — |
| LoadingIndicator | 无 | — |
| wavy | 无 | 仅 text_field.dart 的无关字段 |
| FloatingToolbar | 无 | — |
| MaterialShapes / RoundedPolygon | 有 | lib/src/material_shapes.dart、material_shape_border.dart |
| DynamicSchemeVariant | 有 | color_scheme.dart |
| Durations | 有 | lib/src/generated/motion_defaults_m3.g.dart、m3e.g.dart |
| Easing | 有 | curves.dart、motion_defaults_m3.g.dart |
| PredictiveBack | 有 | predictive_back_page_transitions_builder.dart |

## 1c/1d 选定包
- 选定：material_3_expressive 1.2.3（MIT，2026-11-18 发布，pub 评分 160/160，30 天下载 9719）。
- 约束：sdk ^3.13.0 / flutter >=3.47.0；依赖 motor 1.1.0、collection、material_ui ^1.11.1、cupertino_ui ^1.1.7、dynamic_color ^2.1.0、material_new_shapes 1.0.0；临时工程 `flutter pub add` 解析成功。
- 覆盖：M3EFabMenu、M3EButtonGroup/M3ESegmentedButton、M3ESplitButton、M3EProgressIndicator.linearWavy/circularWavy、M3ELoadingIndicator/M3EExpressiveLoadingIndicator、M3ENavigationBar、M3EToolbar.floating、M3ERefreshIndicator、M3ETheme。
- 理由：唯一同时满足「当前 Flutter 可解析 + MIT/BSD/Apache + 12 个月内发布 + 五项组件全覆盖」，按顺序第一个即通过，后续候选不再评估。
- 风险：社区包（非 Google/Flutter 团队），44 个 M3E* 组件均为作者实现；未来版本可能与 material_ui 冲突，故固定 1.2.3 并落地 third_party；M3ETheme 能否接管全应用主题留步骤 4 实测。

- �˵���material_3_expressive �ṩ M3EMenu/M3EMenuEntry/M3EMenuPopup�����滻ȫվ PopupMenuButton���豸����˵����˺Ų˵�����δ�����ٷ� PopupMenuButton��
