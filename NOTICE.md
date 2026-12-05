# NOTICE

大禹治水（`com.dayu.zhishui`）
===============================

本项目是 [nocookies111/life-798](https://github.com/nocookies111/life-798) 的独立衍生版本。
上游以 **MIT License** 发布；本项目在复用 FlClash GPL-3.0 代码后，整体按 **GPL-3.0** 发布。
两套授权不冲突：上游代码继续适用 MIT，本项目新增/改写的部分适用 GPL-3.0。

## 1. 上游项目与保留的 MIT 授权

| 项目 | 内容 |
|---|---|
| 上游仓库 | https://github.com/nocookies111/life-798 |
| 上游名称 | WaterWidget / life-798 |
| 所基于 commit | `86566185aac1138e80c49ff0267d42a18f3452ec` |
| commit 日期 | 2026-10-22（v5.5.0 之后） |
| 上游许可证 | MIT License |
| 上游版权行 | `Copyright (c) 2026 nocookies111` |
| MIT 全文 | [`LICENSE-MIT`](LICENSE-MIT)（与 `pre-flutter` 的 `LICENSE` 逐字节一致，Git blob SHA-1 `aa96fbe9d93b9d22843e439449634f0e77041727`） |

上游 README 的致谢与免责声明摘要：

- 上游是非官方第三方客户端，与「慧生活798」服务提供方无隶属、合作或授权关系；使用者只能使用本人有权访问的账户与设备。
- 上游感谢 miuix（Apache-2.0，下拉刷新/模糊能力）与 QuickieExtended（MIT，二维码扫描）；两者继续适用各自许可证。
- 上游感谢 wasdwx（PR #5）、zhuying66（PR #22）、luckjokerwang（PR #24）等贡献者。
- 上游声明按现状提供，不对可用性、准确性或使用结果作保证；不免除或限制法律规定不得免除或限制的责任。

改造为 Flutter 后，当前构建已不再使用 miuix；`legacy/` 仍保留上游 Compose 基线供对照，不参与默认构建。

## 2. 本项目许可证

- 主许可证：**GNU General Public License v3.0**，全文见 [`LICENSE`](LICENSE)。
- 复用/改写 FlClash（GPL-3.0）代码后，本项目整体按 GPL-3.0 发布；此前以 MIT 发布的副本，其 MIT 授权继续有效。
- 按项目所有者 2026-12-04 的决定，本次**不新增个人版权行**；上游版权行与 MIT 全文继续保留，不作删改。
- 源代码获取：https://github.com/xingyiliu615/dayu-tames-the-floods；问题与权利方通知见 [Issues](https://github.com/xingyiliu615/dayu-tames-the-floods/issues)。

## 3. GPL-3.0 来源：FlClash / prism_ui

- 项目：FlClash，https://github.com/concord-net/FlClash，GPL-3.0。
- 参考版本：v0.9.5、v0.8.19 与 `prism_ui` 设计系统子模块。
- 关系：复用/改写主题 token、色彩、形状、卡片、列表、Chip、Switch、骨架屏、空态、底部弹层、对话框、指标卡、金额文本等。
- 每个派生文件头保留「Portions derived from FlClash (GPL-3.0) … See NOTICE」来源注释。
- 派生文件（以仓库当前文件为准）：

```
flutter_app/lib/theme/app_tokens.dart
flutter_app/lib/theme/app_color_scheme.dart
flutter_app/lib/theme/app_theme.dart
flutter_app/lib/theme/app_typography.dart
flutter_app/lib/widgets/common_card.dart
flutter_app/lib/widgets/info_header.dart
flutter_app/lib/widgets/list_item.dart
flutter_app/lib/widgets/list_item_group.dart
flutter_app/lib/widgets/status_chip.dart
flutter_app/lib/widgets/empty_state.dart
flutter_app/lib/widgets/loading_skeleton.dart
flutter_app/lib/widgets/common_bottom_sheet.dart
flutter_app/lib/widgets/common_dialog.dart
flutter_app/lib/widgets/switch_list_item.dart
flutter_app/lib/widgets/metric_card.dart
flutter_app/lib/widgets/amount_text.dart
```

FlClash 完整版权归其贡献者；本项目的 GPL-3.0 不替代 FlClash 的许可证。

## 4. 其他第三方组件

完整逐项清单（含原生依赖、pub 包、版本与许可证类型）见
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。要点：

- `material_3_expressive` 1.2.3：MIT，Copyright (c) 2026 Paa Developments，源码落地在 `flutter_app/third_party/material_3_expressive/`。
- QuickieExtended：MIT；CameraX / ML Kit 等随其引入的组件按各自许可证。
- 支付宝 SDK：闭源商业 SDK，按支付宝开放平台条款使用。
- Flutter/Dart、AndroidX、Kotlin、Riverpod、dynamic_color、shared_preferences、Pigeon 等按各自 BSD/Apache/MIT 许可证。
- PiliPlus、InstallerX-Revived 仅作视觉参考，未复制代码；详见 `docs/THIRD_PARTY_REUSE.md`。

## 5. 权利方联系

如你认为本仓库包含侵犯你方权利的 Logo、截图、字体或其他素材，请通过
[GitHub Issues](https://github.com/xingyiliu615/dayu-tames-the-floods/issues) 联系。我们收到通知后会及时核实并处理；
确认侵权的素材会先移除或替换，再继续分发。

当前 Flutter 应用没有打包服务方 Logo、服务方截图或第三方字体；应用内图标为 F6 手写原创
「碗 + 水滴」，见 `docs/logo/`。
