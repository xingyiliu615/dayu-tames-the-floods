# 开源许可

- 条款版本：2026-12-03-1
- 更新日期：2026-12-04

> 本页是项目级许可与来源说明。应用内「关于 → 开源许可」还会打开 Flutter 官方许可证页，
> 自动汇总所有 pub 包；本页补充上游项目、FlClash 派生代码与原生依赖。

## 本项目

- 许可证：**GNU General Public License v3.0（GPL-3.0）**，全文见仓库根目录 `LICENSE`。
- 本项目是 `life-798` 的独立衍生版本；上游以 MIT 发布，本项目在复用 FlClash（GPL-3.0）代码后整体采用 GPL-3.0。
- 此前以 MIT 发布的副本，其 MIT 授权继续有效；上游 MIT 全文保存在 `LICENSE-MIT`，与 `pre-flutter` 的 `LICENSE` 逐字节一致。
- 源代码获取：本仓库。发行方收到权利方通知后会及时核实并处理；确认侵权的素材会先移除或替换。
- 本项目按现状提供，不对可用性、准确性或使用结果作保证；法律规定不得免除或限制的责任不受本条款限制。

## 上游项目（MIT）

- 项目：WaterWidget / life-798，https://github.com/nocookies111/life-798
- 所基于 commit：`8656618`（2026-10-22，v5.5.0 之后）
- 版权行：`Copyright (c) 2026 nocookies111`
- 许可证：MIT License；完整文本见 `LICENSE-MIT`，并保留在仓库中，未删改。
- 上游 README 说明：这是非官方第三方客户端，与「慧生活798」服务提供方无隶属、合作或授权关系；只能使用本人有权访问的账户与设备。
- 上游 README 致谢 QuickieExtended（MIT）与 miuix（Apache-2.0，旧 Compose 工程使用；Flutter 改造后不再使用），并感谢 wasdwx、zhuying66、luckjokerwang 等贡献者。

## FlClash / prism_ui（GPL-3.0）

- 项目：FlClash，https://github.com/concord-net/FlClash，GPL-3.0。
- 参考版本：v0.9.5、v0.8.19 与 `prism_ui` 设计系统子模块。
- 本项目复用/改写了主题 token、色彩、形状、卡片、列表、Chip、Switch、骨架屏、空态、底部弹层、对话框、指标卡与金额文本等。
- 每个派生文件头保留来源注释；完整派生文件清单见仓库 `NOTICE.md`。
- FlClash 的版权归其贡献者；本项目的 GPL-3.0 不替代 FlClash 的许可证。

## material_3_expressive（MIT）

- 版本：1.2.3，原样复制到 `flutter_app/third_party/material_3_expressive/`，未修改上游代码。
- 版权行：`Copyright (c) 2026 Paa Developments <paa.code.me@gmail.com>`
- 许可证：MIT License；完整文本保存在该目录的 `LICENSE`。
- 关系：作为 M3E 组件库依赖使用；GPL-3.0 项目可以兼容 MIT。

## 原生依赖

- **QuickieExtended**：MIT，二维码扫描能力；其传递依赖 CameraX（Apache-2.0）与 ML Kit（Google ML Kit Terms）继续适用各自许可证。
- **Alipay SDK for Android**：闭源商业 SDK，按支付宝开放平台条款使用；本项目不重新许可该 SDK。
- **AndroidX、Kotlin、CameraX**：Apache License 2.0。
- **ML Kit**：Google ML Kit Terms，仅通过 QuickieExtended 用于端侧二维码识别。
- **Flutter / Dart**：BSD-3-Clause，Copyright 2013 The Flutter Authors / Dart project authors。
- **miuix**：Apache-2.0；仅存在于 `legacy/` 上游 Compose 基线，不进入 Flutter 构建。

## pub 包

- 直接依赖包括 `material_ui`（BSD-3-Clause）、`flutter_riverpod`（MIT）、`dynamic_color`（Apache-2.0）、`shared_preferences`（BSD-3-Clause）、`animations`（BSD-3-Clause）、`meta`（BSD-3-Clause）、`pigeon`（BSD-3-Clause）与 `material_3_expressive`（MIT）。
- 所有 pub 包（含传递依赖）的版本与许可证文本由 Flutter 许可证页自动汇总；`pubspec.lock` 是版本的唯一来源。
- 更细的逐项清单与原生依赖说明见仓库 `THIRD_PARTY_NOTICES.md` 与 `docs/THIRD_PARTY_REUSE.md`。

## 素材

- 当前 Flutter 应用不打包服务方 Logo、服务方截图或第三方字体；应用图标为 F6 手写原创「碗 + 水滴」标识（`docs/logo/`）。
- 文档与测试截图只包含本应用界面，不包含服务方商标素材。
- 如你认为仓库包含侵权素材，请通过 https://github.com/xingyiliu615/dayu-tames-the-floods/issues 联系；我们收到通知后会及时处理。

各第三方项目的许可证继续有效，本项目的 GPL-3.0 不替代它们的许可证。
