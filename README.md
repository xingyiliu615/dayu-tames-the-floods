# 大禹治水 · Dayu Zhishui

<p align="center">
  <img src="docs/logo/logo-512.png" width="168" alt="大禹治水 Logo">
</p>

<p align="center">
  <strong>慧生活798 的非官方第三方 Android 客户端</strong><br>
  Flutter 界面 · Kotlin 原生核心 · Material You
</p>

> 非官方项目，与「慧生活798」服务提供方无隶属、合作或授权关系。请仅使用你本人有权访问的账户与设备，并遵守相关服务规则。
>
> 当前版本 **1.2.0**（versionCode 4），仅提供 `arm64-v8a`，要求 Android 13（API 33）及以上。

## 目录

- [简介](#简介)
- [功能](#功能)
- [截图](#截图)
- [下载与安装](#下载与安装)
- [更新机制](#更新机制)
- [与上游项目的关系](#与上游项目的关系)
- [运行环境](#运行环境)
- [构建](#构建)
- [项目结构](#项目结构)
- [质量与检查](#质量与检查)
- [隐私与数据](#隐私与数据)
- [积分任务风险](#积分任务风险)
- [免责声明](#免责声明)
- [许可证](#许可证)
- [致谢](#致谢)
- [联系](#联系)
- [贡献](#贡献)

## 简介

大禹治水是一个面向慧生活798用户的第三方 Android 设备控制客户端，提供多账户管理、饮水设备启动、钱包充值、用水消费统计、桌面小部件、快捷设置磁贴与设备二维码添加功能。

项目采用「Flutter 界面 + 原生 Kotlin 核心」的混合结构：

- **界面**：Flutter 绘制全部应用内页面，遵循 Material 3 / Material You，支持动态取色、连续圆角、深色与纯黑。
- **核心**：网络、签名、账号、任务、存储、桌面小部件、快捷设置磁贴、前台服务与通知继续由 Kotlin 实现，业务逻辑保持原样。
- **更新**：GitHub / Gitee 双源检查，应用内下载后校验 SHA-256、包名、版本号与签名，再由系统安装器确认安装。
- **历史工程**：改造前的 Jetpack Compose 工程完整保留在 `legacy/`，仅作对照与回退，不参与默认构建。

## 功能

### 设备与账户

- 饮水设备一键启动 / 停止；物理停止后 4–10 秒内同步状态，结算完成后通知本次消费与估算水量。
- 自动同步设备名称，支持设备别名、快捷移除与控制中心默认设备切换。
- 短信登录与多账户管理；账号切换、重新登录、复制登录信息与删除账号。
- 扫描二维码或手动输入设备编号添加设备。

### 钱包、统计与任务

- 查看校园钱包余额、通过支付宝充值，并核对服务端充值订单。
- 本地优先的今日 / 本月 / 本年消费统计，支持按账号翻页查看消费记录与支付明细。
- 每日签到、积分任务与按账号分组的执行记录；任务页与实时通知显示「今日积分 X/Y」、当前任务进度与已核验积分变化。
- 今日积分领完后禁用重复运行并显示完成态；任务页可打开与首页一致的积分开通引导。
- 自动任务：每天在设定时间触发全部账号的签到与积分任务，可授权精确闹钟、忽略电池优化；整批未开通/已领完时不再启动任务服务。
- 可隐藏预估水量，或自定义金额与水量的统一兑换比例。

### 系统集成

- 桌面小部件与「启动设备」快捷设置磁贴。
- Android 16+ Live Updates / 动态岛：接水显示计时与结算金额，任务显示积分/任务进度，完成后短暂显示完成态；低版本自动降级为普通前台通知。
- 浅色、深色、跟随系统与纯黑模式。
- 应用内更新：双源、断点重试、下载进度、取消与失败重试。

## 截图

| 关于页（浅色） | 关于页（深色） |
|---|---|
| ![关于页浅色](docs/screenshots/f6-about-light.png) | ![关于页深色](docs/screenshots/f6-about-dark.png) |

| 实时接水通知 | 桌面小部件 |
|---|---|
| ![实时接水通知](docs/screenshots/f5-live-update-shade-api36.png) | ![桌面小部件](docs/screenshots/f6-widget.png) |

| 快捷设置磁贴 | 应用图标 |
|---|---|
| ![快捷设置磁贴](docs/screenshots/f6-tile.png) | ![应用图标](docs/screenshots/f6-launcher.png) |

> 截图来自开发期模拟器，仅展示界面与系统集成；截图中的版本号/个别入口可能早于当前版本，真实设备上的字体、壁纸色与厂商样式也可能略有差异。

## 下载与安装

发布后从以下任一发布页下载 `DayuZhishui-<version>-arm64-v8a.apk` 与同名 `.sha256`：

- GitHub Releases：<https://github.com/xingyiliu615/dayu-tames-the-floods/releases>
- Gitee Releases：<https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases>

下载后可先校验文件（内容为 `sha256  APK 文件名`）：

```bash
sha256sum -c DayuZhishui-1.2.0-arm64-v8a.apk.sha256
```

安装说明：

- 仅支持 `arm64-v8a` 的 Android 13+ 设备。
- 首次从浏览器/文件管理器安装时，需要允许对应来源「安装未知应用」。
- 应用内更新同样只下载 Release 中固定命名的 APK 与校验文件；安装由系统安装器弹窗确认，不会静默安装。
- 用 debug 或测试密钥签名的版本无法覆盖升级到正式版；需要先卸载（会丢失本机数据）。

## 更新机制

- 更新源可在「我的 → 应用更新」选择 **自动 / GitHub / Gitee**。自动模式依次尝试两个源（每源约 8 秒），都成功时取版本更高者；请求使用 ETag 缓存，只带版本与 User-Agent，不带设备标识或账号信息。
- 自动检查最多每 24 小时一次，仅在应用前台且联网时进行；首次使用须知同意前不会构建应用外壳，因此不会检查。可随时关闭。
- 只从同一个 Release 下载固定命名的 `DayuZhishui-<version>-arm64-v8a.apk` 与 `.sha256`。仅允许 HTTPS 与白名单主机（GitHub / Gitee 的 API、发布页与附件域），每次重定向都重新校验。
- 下载后校验 SHA-256、包名、版本号与签名证书；任一不一致都会删除文件并提示。APK 放在应用缓存，最多保留 7 天；安装由系统安装器由你确认，应用不会静默安装。
- 发布仓库：[GitHub](https://github.com/xingyiliu615/dayu-tames-the-floods) · [Gitee](https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods)。

## 与上游项目的关系

本项目基于 [nocookies111/life-798](https://github.com/nocookies111/life-798)（MIT License）修改并重命名，所基于的上游 commit 为 [`8656618`](https://github.com/nocookies111/life-798/commit/86566185aac1138e80c49ff0267d42a18f3452ec)（2026-10-22，v5.5.0 之后）。

- 本项目是独立维护的衍生项目，与上游作者、贡献者以及「慧生活798」服务提供方均无隶属、合作或授权关系；相关名称与服务的权利归各自权利人所有。
- 本项目的问题、建议与安全报告请**在本仓库**反馈，不要打扰上游作者与贡献者。
- 主要改动：界面由 Jetpack Compose 改为 Flutter（网络、签名、账号、任务、存储、小部件、磁贴、前台服务与通知仍由 Kotlin CORE 实现）；改名「大禹治水」，独立包名 `com.dayu.zhishui`；品牌、文案与更新链路去上游化；详见 [CHANGELOG](CHANGELOG.md)。
- 致谢：上游作者 [nocookies111](https://github.com/nocookies111) 与各位贡献者；[FlClash](https://github.com/concord-net/FlClash)（GPL-3.0）提供 Material You 设计系统与通用组件的参考。

## 运行环境

- Android 13（API 33）及以上。
- 仅提供 `arm64-v8a` 安装包，适用于现代 64 位 Android 设备。
- 构建使用 Flutter 3.50.1（Dart 3.14）、JDK 21、Android SDK platform 37 / build-tools 36.0.0。

## 构建

本项目应用位于 `flutter_app/`：**Flutter 3.50.1（Dart 3.14）+ 原生 Kotlin 核心**。界面全部由 Flutter 绘制，网络、签名、账号、任务、存储、桌面小部件、快捷设置磁贴、前台服务与通知仍由 Kotlin 实现。

### 环境

- Flutter 3.50.1 stable（Dart 3.14），Android SDK platform 37 / build-tools 36.0.0
- JDK 21（`JAVA_HOME` 指向 JDK 21；更高版本 JDK 可能不被 AGP 接受）
- 仅 `arm64-v8a`，Android 13（API 33）及以上

### 配置参数

项目中的 API 地址、签名盐值等信息通过仓库根目录的 `secrets.properties` 注入，**不会提交到版本控制**。构建前需手动创建：

1. 复制项目根目录的 `secrets.properties.example` 为 `secrets.properties`
2. 将其中的占位值替换为实际值

```bash
cp secrets.properties.example secrets.properties
# 然后编辑 secrets.properties 填入实际配置
```

配置项为 `API_GATEWAY`、`SIGN_SALT`、`APP_SIGN_SALT`、`MINI_SIGN_SALT` 与 `API_CID`。App 与支付宝小程序使用各自的积分签名盐值，不可混用。示例值仅用于离线构建和测试，不可用于实际服务请求。

> **说明**：未配置 `secrets.properties` 时项目仍可正常编译，但构建出的 APK 因缺少必要参数无法连接服务端。
> 仓库只提供占位示例文件，不提供、也不暗示任何真实 secret 的来源；请使用你自己有权使用的配置。

### 构建命令

```bash
cd flutter_app

# 依赖与静态检查
flutter pub get
flutter analyze

# Flutter 单元 / Widget 测试
flutter test

# 原生 Kotlin CORE 单元测试（需 JAVA_HOME=JDK21）
cd android && ./gradlew testDebugUnitTest && cd ..

# Debug APK（arm64）
flutter build apk --debug --target-platform android-arm64

# 正式 Release（需设置签名环境变量）
flutter build apk --release --target-platform android-arm64
```

Release 签名环境变量：`ANDROID_KEYSTORE_PATH`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`（四者齐全才启用 release 签名，与改造前一致）。不要提交密钥或密码。

Pigeon 通道代码由 `flutter_app/tool/gen_pigeon.sh` 生成；核心一致性检查：

```bash
bash flutter_app/tool/check_core_unchanged.sh   # Flutter 副本 vs legacy/src/main
bash flutter_app/tool/check_core_vs_tag.sh      # legacy/src/main vs pre-flutter tag
```

GitHub PR 验证使用示例配置构建 Flutter（`flutter analyze` / `flutter test` / Kotlin CORE 测试 / debug APK），不需要真实服务参数；标签发布还需配置上述五项 API Secrets，以及 `ANDROID_KEYSTORE_BASE64`、三个签名密码 / 别名 Secrets 与 `EXPECTED_RELEASE_CERT_SHA256`。推送 `v*` 标签会触发发布流水线，已有同名 Release 时流水线不会替换其附件。

### 发布签名（只给命令，请在本机执行）

仓库不保存 keystore、密码或真实参数。第一次正式发布前，请生成**最终** release keystore 并立即离线备份两次；丢失后无法再给已安装用户发布可覆盖升级的版本。不要把 keystore、base64 或密码发到聊天、Issue 或提交里。

```bash
# 仅示意，请自行替换路径与 DN；执行时会交互询问密码
keytool -genkeypair -v -keystore ~/dayu-release.jks \
  -alias dayu-release -keyalg RSA -keysize 4096 -validity 10000 \
  -dname "CN=DayuZhishui, O=DayuZhishui, C=CN"

# 仅在本机生成 CI 用的 base64；不要打印到终端或日志
base64 -w0 ~/dayu-release.jks > ~/dayu-release.jks.base64
```

GitHub Actions Secrets 名称与含义：

| Secret | 含义 |
|---|---|
| `API_GATEWAY` / `SIGN_SALT` / `APP_SIGN_SALT` / `MINI_SIGN_SALT` / `API_CID` | 业务构建参数（只在 CI 临时写入 `secrets.properties`） |
| `ANDROID_KEYSTORE_BASE64` | 最终 release keystore 的 base64 |
| `ANDROID_KEYSTORE_PASSWORD` | keystore 密码 |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key 密码 |
| `EXPECTED_RELEASE_CERT_SHA256` | 最终证书的 SHA-256（用于 CI 校验产物签名） |

> 第一次正式发布必须用最终密钥签名。此前用 debug 或测试密钥安装的版本无法覆盖升级，需要先卸载；卸载会丢失本机数据。发布前请按 [发布清单](docs/RELEASE_CHECKLIST.md) 逐项验证，安全报告见 [SECURITY.md](SECURITY.md)。

Gitee 附件上传（令牌只从环境变量读取，不写入仓库）：

```bash
GITEE_TOKEN=... bash tool/publish_gitee_release.sh --tag v1.2.0 \
  --apk /path/DayuZhishui-1.2.0-arm64-v8a.apk --dry-run
```

确认 dry-run 输出后去掉 `--dry-run` 才会真正上传。GitHub 为主仓库，Gitee 为单向同步/发布副本；不要反向 force-push。

APK 默认输出位置：

```text
flutter_app/build/app/outputs/flutter-apk/app-debug.apk
flutter_app/build/app/outputs/flutter-apk/app-release.apk
```

### 旧 Compose 工程（legacy/）

`legacy/` 是改造前的完整工程，保留 `app/`、`src/`、Gradle wrapper 与构建脚本，可在其中单独构建用于对比：

```bash
cd legacy
./gradlew testDebugUnitTest assembleDebug
```

注意：`legacy/app/build.gradle.kts` 读取的是 `legacy/secrets.properties`；如需连接真实服务端，请自行复制一份 `secrets.properties` 到 `legacy/`（该文件同样被 gitignore）。CI 不再构建 `legacy/`。

## 项目结构

```text
flutter_app/              Flutter 宿主与全部应用内页面
  lib/                    Dart：app / theme / widgets / features / data / l10n
  android/                Android 宿主、Kotlin CORE、bridge 与原生资源
  pigeons/                Pigeon 通道契约
  tool/                   Pigeon 生成、CORE/改名/禁用词/图标检查
  test/                   Dart 单元与 Widget 测试
  third_party/            原样保留的第三方 Dart 包
docs/                     设计、桥接、许可、进度、发布清单与截图
legacy/                   改造前的 Jetpack Compose 工程（不参与默认构建）
tool/                     发布辅助脚本（Gitee Release）
.github/                  CI、Release 与 Issue 模板
```

## 质量与检查

本地提交前至少运行：

```bash
cd flutter_app
flutter analyze
flutter test

cd android && ./gradlew testDebugUnitTest && cd ..

cd ../..
bash flutter_app/tool/check_core_unchanged.sh
bash flutter_app/tool/check_core_vs_tag.sh
bash flutter_app/tool/check_rename.sh
bash flutter_app/tool/check_forbidden_terms.sh
python flutter_app/tool/check_icon_padding.py
```

- 核心一致性：CORE 文件与 `legacy/` 基线逐字节比较；F5/F9 的白名单文件与各自基线比较。
- 图标留白：断言前景/单色层 ≤52×52dp、居中，启动页 ≤70% 圆径。
- 禁用词：GPL-3.0 必要来源声明在 `docs/forbidden-terms-allowed.txt` 中豁免，其余命中即失败。
- CI：PR 验证 analyze / 全部已有测试 / debug 构建；`v*` 标签发布 arm64 release 与 `.sha256`。

## 隐私与数据

应用的账户、设备与设置保存在本机应用私有目录，未开启系统备份。应用不向开发者服务器发送数据；只在用户主动操作时访问服务方网关、GitHub/Gitee 更新接口与发布页。

详细说明：

- [隐私说明（应用内文本）](flutter_app/assets/legal/privacy.md)
- [安全策略与报告方式](SECURITY.md)
- [第三方许可与来源](THIRD_PARTY_NOTICES.md)

请不要将设备控制登录信息、账户数据或二维码内容分享给他人。

## 积分任务风险

首次进入积分任务页需阅读并确认风险提示。平台可能限制账号、扣除 / 清零 / 冻结积分，任务也可能失败或无法获得奖励；请求成功不等于奖励到账。本项目会核验执行期间的积分变化，但不能保证收益、到账或账号安全，也不能解除平台限制。

**目前积分冻结、任务提示成功但未到账等问题仍未解决，原因尚未确认。** 出现异常时请停止任务并向官方核实，勿反复运行期待自动恢复。

## 免责声明

本项目按现状提供，不对可用性、准确性或使用结果作任何保证，使用风险由使用者自行承担；不免除或限制法律规定不得免除或限制的责任。

## 许可证

本项目采用 [GNU General Public License v3.0](LICENSE)（GPL-3.0）。

- 复用/改写的 FlClash 代码来源、版权与文件清单见 [NOTICE.md](NOTICE.md)。
- 上游 life-798 的 MIT 全文与版权行完整保留在 [LICENSE-MIT](LICENSE-MIT)；此前以 MIT License 发布的版本，其授权对已发布的副本继续有效。
- 第三方组件、原生依赖与素材来源逐项见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 致谢

- [life-798](https://github.com/nocookies111/life-798)：上游项目与基础功能；MIT License。
- [FlClash](https://github.com/concord-net/FlClash)：Material You 视觉、连续圆角、主题 token 与通用组件的参考及部分复用来源；GPL-3.0。
- [QuickieExtended](https://github.com/T8RIN/QuickieExtended)：基于 CameraX 与 ML Kit 的二维码扫描；MIT。
- [Flutter](https://flutter.dev)、[Riverpod](https://riverpod.dev)、[dynamic_color](https://pub.dev/packages/dynamic_color)、[shared_preferences](https://pub.dev/packages/shared_preferences)、[Pigeon](https://pub.dev/packages/pigeon)：应用框架、状态管理、动态取色、本地设置与类型安全通道。
- 感谢上游贡献者 [wasdwx](https://github.com/wasdwx)、[zhuying66](https://github.com/zhuying66)、[luckjokerwang](https://github.com/luckjokerwang) 的 PR 与问题分析。

上述项目及其代码继续遵循各自的许可证，本项目的 GPL-3.0 不替代其许可证。改造为 Flutter 后已不再使用 miuix（原 Compose 下拉刷新组件），相关依赖与致谢条目已移除。

## 联系

- 问题、建议、权利方通知与安全报告：请通过 [GitHub Issues](https://github.com/xingyiliu615/dayu-tames-the-floods/issues) 联系。
- 收到权利方通知后我们会及时核实并处理；确认侵权的素材会先移除或替换，再继续分发。
- 本项目为非官方客户端，与「慧生活798」服务提供方无隶属、合作或授权关系。

## 贡献

欢迎提交 Issue 与 Pull Request。开始前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)：不要提交 `secrets.properties`、keystore、token、完整手机号或真实账号数据；提交前请运行「质量与检查」中的命令。
