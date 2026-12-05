# THIRD PARTY NOTICES

> 本文件逐项列出发行物涉及的第三方组件与许可证类型。Dart pub 包的许可证文本由
> Flutter 许可证页自动汇总；本文件补充上游项目、FlClash 派生代码、原生依赖与
> `third_party/` 中 vendored 的源码。完整复用记录见 `docs/THIRD_PARTY_REUSE.md`。

## 1. 上游与项目

| 组件 | 版本/来源 | 许可证 | 说明 |
|---|---|---|---|
| WaterWidget / life-798 | commit `86566185aac1138e80c49ff0267d42a18f3452ec`，2026-10-22 | **MIT**，Copyright (c) 2026 nocookies111 | 本项目上游；MIT 全文见 `LICENSE-MIT`。上游 README 的第三方致谢与免责声明见 `NOTICE.md`。 |
| 大禹治水（本项目） | 1.0.0+1 | **GPL-3.0** | 主许可证；全文见 `LICENSE`。复用 FlClash 代码后整体采用 GPL-3.0。 |
| FlClash / prism_ui | v0.9.5、v0.8.19；https://github.com/concord-net/FlClash | **GPL-3.0** | 复用/改写的主题 token、组件与视觉；派生文件头保留来源注释，清单见 `NOTICE.md`。 |
| PiliPlus | commit `217fb54f51f6764176319bbdedab2a7522d75401`，Release 2.2.1；https://github.com/bggRGjQaUbCoE/PiliPlus | **GPL-3.0** | 仅参考悬浮底栏视觉与交互，**未复制代码**；未进入构建。 |
| InstallerX-Revived | https://github.com/wxxsfxyzm/InstallerX-Revived | 未核查 | 仅视觉参考，**未复制代码**；不作为依赖。 |

## 2. `third_party/` vendored 源码

| 组件 | 版本 | 许可证 | 位置 |
|---|---|---|---|
| material_3_expressive | 1.2.3 | **MIT**，Copyright (c) 2026 Paa Developments `<paa.code.me@gmail.com>` | `flutter_app/third_party/material_3_expressive/`；`LICENSE` 原样保留，未改代码。 |

## 3. Dart / Flutter 直接依赖

| 包 | 版本 | 许可证 | 备注 |
|---|---|---|---|
| Flutter / Dart SDK | 3.50.1 / 3.14.0 | **BSD-3-Clause** | Copyright 2013 The Flutter Authors / Dart project authors |
| material_ui | 1.12.0 | **BSD-3-Clause** | Flutter Material 组件库（flutter/packages） |
| flutter_riverpod | 3.5.0 | **MIT** | 状态管理 |
| dynamic_color | 2.1.0 | **Apache-2.0** | Android 12+ 动态取色 |
| shared_preferences | 2.5.6 | **BSD-3-Clause** | 本机设置 |
| animations | 3.0.0 | **BSD-3-Clause** | FadeThrough/SharedAxis 转场 |
| meta | 1.19.0 | **BSD-3-Clause** | 注解 |
| pigeon | 30.0.4 | **BSD-3-Clause** | 通道代码生成（dev） |
| material_3_expressive | 1.2.3 | **MIT** | 见 §2 |
| flutter_lints | 6.0.0 | **BSD-3-Clause** | 静态检查（dev） |

上表之外的 pub 传递依赖以 `flutter_app/pubspec.lock` 为准；Flutter 许可证页会按包列出其自带 LICENSE 全文。

## 4. Android 原生依赖

| 组件 | 版本/来源 | 许可证 | 备注 |
|---|---|---|---|
| AndroidX Core KTX | 1.17.0 | **Apache-2.0** | 原生基础库 |
| Kotlin / kotlinx-coroutines-android | Kotlin 2.4.20 / 1.10.2 | **Apache-2.0** | 原生运行时与协程 |
| QuickieExtended | 1.18.1 | **MIT** | 二维码扫描；由 Kotlin bridge 调用 |
| CameraX | Quickie 传递依赖 | **Apache-2.0** | 相机预览/扫码 |
| ML Kit | Quickie 传递依赖 | **Google ML Kit Terms**（https://developers.google.com/ml-kit/terms） | 端侧条码识别，闭源 |
| Alipay SDK for Android | 15.8.16 | **支付宝开放平台 SDK 条款**（闭源商业 SDK） | 仅用于充值；不重新许可 |
| AndroidX Test Runner / Ext JUnit | 1.6.2 / 1.2.1 | **Apache-2.0** | 仪器测试（dev） |
| JUnit / JSON | 4.13.2 / 20250517 | **EPL-1.0** / **JSON License** | 单元测试（dev） |
| desugar_jdk_libs | 2.1.5 | **GPL-2.0 with Classpath Exception** | Java 8+ API desugaring（构建） |
| Material Icons | Flutter `uses-material-design` | **Apache-2.0** | 应用内 Material 图标字体 |

Android/Gradle 的其余传递依赖（OkHttp、Guava、Protobuf 等，若被引入）继续遵循各自 POM/AAR 中的许可证；以 Gradle dependency graph 与 APK 内 NOTICE 为准。

## 5. 已从当前构建移除 / 仅历史保留

| 组件 | 旧版本/位置 | 许可证 | 说明 |
|---|---|---|---|
| miuix | 上游 Compose 工程 | **Apache-2.0** | F9/会话 9 后不再由 Flutter 构建使用；`legacy/` 仅作对照，不参与默认构建。 |
| 旧 Compose UI / 上游截图 | `legacy/` | 上游 MIT | 不进入 Flutter APK；`legacy/` 不参与默认构建。 |

## 6. 素材与权利方联系

- 当前 Flutter 应用不打包服务方 Logo、服务方截图或第三方字体；应用图标为原创「碗 + 水滴」（`docs/logo/`）。
- 权利方通知、侵权投诉与一般问题：https://github.com/xingyiliu615/dayu-tames-the-floods/issues
- 收到通知后会及时核实并处理；确认侵权的素材会先移除或替换。
- 许可证全文：`LICENSE`（GPL-3.0）、`LICENSE-MIT`（上游 MIT）、`NOTICE.md`、本文件。
