# 大禹治水

<p align="center">
  <img src="docs/logo/logo-512.png" width="160" alt="大禹治水 Logo">
</p>

Logo 源文件：[展示版 SVG](docs/logo/logo-512.svg) · [应用内/图标版 SVG](docs/logo/logo-mark.svg) · [512 PNG](docs/logo/logo-512.png)

## 与上游项目的关系

本项目基于 [nocookies111/life-798](https://github.com/nocookies111/life-798)（MIT License）修改并重命名，所基于的上游 commit 为 [`8656618`](https://github.com/nocookies111/life-798/commit/86566185aac1138e80c49ff0267d42a18f3452ec)（2026-10-22，v5.5.0 之后）。

- 本项目是独立维护的衍生项目，与上游作者、贡献者以及「慧生活798」服务提供方均无隶属、合作或授权关系；相关名称与服务的权利归各自权利人所有。
- 本项目的问题、建议与安全报告请**在本仓库**反馈，不要打扰上游作者与贡献者。
- 主要改动：界面由 Jetpack Compose 改为 Flutter（网络、签名、账号、任务、存储、小部件、磁贴、前台服务与通知仍由 Kotlin CORE 实现）；改名「大禹治水」，独立包名 `com.dayu.zhishui`；品牌、文案与更新链路去上游化；详见 [CHANGELOG](CHANGELOG.md)。
- 致谢：上游作者 [nocookies111](https://github.com/nocookies111) 与各位贡献者；[FlClash](https://github.com/concord-net/FlClash)（GPL-3.0）提供 Material You 设计系统与通用组件的参考。

大禹治水是一个面向慧生活798用户的第三方 Android 设备控制客户端，提供多账户管理、饮水设备启动、钱包充值、用水消费统计、桌面小部件、快捷设置磁贴与设备二维码添加功能。

> 非官方项目，与慧生活798服务提供方无关。请仅使用你本人有权访问的账户和设备，并遵守相关服务规则。

## 功能

- 饮水设备一键启动 / 停止，接水结束后通知本次消费与估算水量
- 自动同步设备名称，支持设备别名、快捷移除和控制中心默认设备切换
- 短信登录与账户管理，分别检测用水与积分登录状态，支持重新验证对应端
- 查看校园钱包余额、通过支付宝充值，并核对服务端充值订单
- 扫描二维码或手动添加设备编号
- 每日签到、积分任务与按账号分组的执行记录，通知栏显示进度及已核验积分变化
- 自动任务：每天在设定时间由系统闹钟触发全部账号的签到与积分任务，可授权精确闹钟、忽略电池优化
- 本地优先的今日 / 本月 / 本年消费统计，支持按账号翻页查看消费记录
- 可隐藏预估水量或自定义金额与水量的统一兑换比例（不区分账号与设备）
- 桌面小部件、设备启动快捷设置磁贴
- 浅色、深色和跟随系统的显示模式
- 应用内更新：GitHub / Gitee 双源、SHA-256 与 APK 身份校验，安装交由系统安装器确认

## 更新机制

- 更新源可在「我的 → 应用更新」选择 **自动 / GitHub / Gitee**。自动模式依次尝试两个源（每源约 8 秒），都成功时取版本更高者；请求使用 ETag 缓存，只带版本与 User-Agent，不带设备标识或账号信息。
- 自动检查最多每 24 小时一次，仅在应用前台且联网时进行；首次使用须知同意前不会构建应用外壳，因此不会检查。可随时关闭。
- 只从同一个 Release 下载固定命名的 `DayuZhishui-<version>-arm64-v8a.apk` 与 `.sha256`。仅允许 HTTPS 与白名单主机（GitHub / Gitee 的 API、发布页与附件域），每次重定向都重新校验。
- 下载后校验 SHA-256、包名、版本号与签名证书；任一不一致都会删除文件并提示。APK 放在应用缓存，最多保留 7 天；安装由系统安装器由你确认，应用不会静默安装；首次使用需在系统设置中允许本应用安装未知应用。
- 发布仓库：[GitHub](https://github.com/xingyiliu615/-) · [Gitee](https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods)。

## 积分任务风险

首次进入积分任务页需阅读并确认风险提示。平台可能限制账号、扣除 / 清零 / 冻结积分，任务也可能失败或无法获得奖励；请求成功不等于奖励到账。本项目会核验执行期间的积分变化，但不能保证收益、到账或账号安全，也不能解除平台限制。

**目前积分冻结、任务提示成功但未到账等问题仍未解决，原因尚未确认。** 出现异常时请停止任务并向官方核实，勿反复运行期待自动恢复。

## 运行环境

- Android 13（API 33）及以上
- 仅提供 `arm64-v8a` 安装包，适用于现代 64 位 Android 设备

## 构建

本项目现在的应用是 `flutter_app/`：**Flutter 3.50.1（Dart 3.14）+ 原生 Kotlin 核心**。界面全部由 Flutter 绘制，网络、签名、账号、任务、存储、桌面小部件、快捷设置磁贴、前台服务与通知仍由 Kotlin 实现。原 Jetpack Compose 工程完整保留在 `legacy/`，仅作参考与回退，不参与默认构建。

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
GITEE_TOKEN=... bash tool/publish_gitee_release.sh --tag v1.0.0 \
  --apk /path/DayuZhishui-1.0.0-arm64-v8a.apk --dry-run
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

## 隐私与数据

应用的账户和设备配置保存在本机。请不要将设备控制登录信息、账户数据或二维码内容分享给他人。

## 致谢与第三方项目

- [QuickieExtended](https://github.com/T8RIN/QuickieExtended)：提供基于 CameraX 与 ML Kit 的二维码扫描能力（由 Kotlin bridge 调用，Flutter 不直接依赖）；MIT License。
- [Flutter](https://flutter.dev) 与 [Riverpod](https://riverpod.dev)、[dynamic_color](https://pub.dev/packages/dynamic_color)、[shared_preferences](https://pub.dev/packages/shared_preferences)、[Pigeon](https://pub.dev/packages/pigeon)：Flutter 应用框架、状态管理、动态取色、本地设置与类型安全通道。
- [FlClash](https://github.com/concord-net/FlClash)：Material You 视觉、连续圆角、主题 token 与通用组件的参考与部分复用来源；GPL-3.0 License。复用的源码文件在文件头保留来源注释，完整声明见 [NOTICE.md](NOTICE.md)。
- 感谢 [wasdwx](https://github.com/wasdwx) 在 [PR #5](https://github.com/nocookies111/life-798/pull/5) 中贡献底部导航栏避让系统导航栏的修复。
- 感谢 [zhuying66](https://github.com/zhuying66) 在 [PR #22](https://github.com/nocookies111/life-798/pull/22) 中提出刷新验证码后的焦点改进；已结合异步加载流程适配整合。
- 感谢 [luckjokerwang](https://github.com/luckjokerwang) 在 [PR #24](https://github.com/nocookies111/life-798/pull/24) 中提供官方版本兼容问题的分析与修复建议；当前修复由本项目独立分析实现，未直接合并该 PR。

上述项目及其代码继续遵循各自的许可证，本项目的 GPL-3.0 不替代其许可证。改造为 Flutter 后已不再使用 miuix（原 Compose 下拉刷新组件），相关依赖与致谢条目已移除。

## 免责声明

本项目按现状提供，不对可用性、准确性或使用结果作任何保证，使用风险由使用者自行承担；不免除或限制法律规定不得免除或限制的责任。

## 许可证

本项目自会话 3（Flutter 设计系统复用 FlClash 组件）起采用 [GNU General Public License v3.0](LICENSE)（GPL-3.0）。

- 复用/改写的 FlClash 代码来源、版权与文件清单见 [NOTICE.md](NOTICE.md)。
- 上游 life-798 的 MIT 全文与版权行完整保留在 [LICENSE-MIT](LICENSE-MIT)；此前以 MIT License 发布的版本，其授权对已发布的副本继续有效。
- 第三方组件、原生依赖与素材来源逐项见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 权利方联系

- 问题、建议与权利方通知：请通过 [GitHub Issues](https://github.com/xingyiliu615/-/issues) 联系。
- 收到权利方通知后我们会及时核实并处理；确认侵权的素材会先移除或替换，再继续分发。
- 本项目为非官方客户端，与「慧生活798」服务提供方无隶属、合作或授权关系。
