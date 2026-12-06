# 大禹治水

<p align="center">
  <img src="docs/logo/logo-512.png" width="160" alt="大禹治水">
</p>

<p align="center">
  慧生活798 的非官方 Android 客户端<br>
  Flutter 界面 · Kotlin 原生核心 · Material 3
</p>

<p align="center">
  <a href="https://github.com/xingyiliu615/dayu-tames-the-floods/releases"><img src="https://img.shields.io/github/v/release/xingyiliu615/dayu-tames-the-floods?label=release&color=0A1B3D" alt="Release"></a>
  <a href="https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases"><img src="https://img.shields.io/badge/Gitee-Releases-2B7BF0" alt="Gitee Releases"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-0A1B3D" alt="License"></a>
  <img src="https://img.shields.io/badge/Android-13%2B-2B7BF0" alt="Android 13+">
  <img src="https://img.shields.io/badge/Flutter-3.50.1-2B7BF0" alt="Flutter 3.50.1">
</p>

大禹治水把校园饮水机的启停、余额、消费记录和每日积分任务放进一个 Android 应用。界面用 Flutter 重写，网络、签名、账号、设备控制、任务调度、通知、小部件和快捷设置磁贴仍由 Kotlin 完成。

它适合需要在自己的手机上管理饮水设备、查看消费记录、运行签到任务，并且能接受非官方客户端风险的用户。只想找官方客户端的用户请不要使用本项目。

> 非官方项目，与「慧生活798」服务提供方没有隶属、合作或授权关系。请只使用你本人有权访问的账户和设备，并遵守服务规则与当地法律。
>
> 当前正式版为 **1.2.0**。登录页重做、120/240 任务上限、开屏通知权限和新图标已在 `feature/v2-polish` 开发分支完成，尚未打包进正式版；安装包请以 Releases 为准。

## 下载

最新正式版为 **1.2.0**（versionCode 4）。GitHub 和 Gitee 发布同名 APK 与 `.sha256`，两个源可以互相校验。

| 平台 | 发布页 |
|---|---|
| GitHub（主仓库） | <https://github.com/xingyiliu615/dayu-tames-the-floods/releases> |
| Gitee（镜像） | <https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases> |

安装包命名固定为：

```text
DayuZhishui-<version>-arm64-v8a.apk
DayuZhishui-<version>-arm64-v8a.apk.sha256
```

下载后可以先校验：

```bash
sha256sum -c DayuZhishui-1.2.0-arm64-v8a.apk.sha256
```

要求 Android 13（API 33）及以上，仅支持 `arm64-v8a`。首次从浏览器或文件管理器安装时，需要允许对应来源安装未知应用。用 debug 或测试密钥签名的包不能覆盖升级到正式版，需要先卸载，卸载会丢失本机数据。

## 快速开始

1. 安装 APK，打开应用，阅读并同意使用须知与隐私说明。
2. 进入「我的」，用手机号短信登录。应用只保存脱敏账号信息，token 留在原生层。
3. 回到首页，点设备区的「添加设备」，扫码或手动输入设备编号。
4. 点设备的「启动」开始接水，点「停止」结束。设备在实体面板上停止时，应用会自动同步状态。
5. 需要积分任务时进入「任务」，先读风险提示，再运行。开发分支会在首次进入应用时申请通知权限，1.2.0 则在启动任务或设备后申请。

## 功能

### 设备与账户

- 饮水设备启动、停止、状态同步与消费结算。
- 设备别名、默认设备、删除与撤销。
- 扫码或手动添加设备，支持从官方收藏和账单补全设备名称。
- 多账号短信登录、切换账号、重新登录、复制登录信息与删除账号。
- 接水进行中禁止删除账号或设备，避免原生会话错位。

### 钱包、账单与统计

- 查看钱包余额、支付宝充值与充值订单核对。
- 今日、本月、本年消费统计，按账号翻页查看消费记录。
- 每笔账单可展开支付明细：钱包礼品金、金额支付和积分抵扣。
- 消费合计按支付方式展示：积分数量、支付宝金额，或两者同时显示。
- 可关闭预估水量，或自定义金额与水量比例。

### 积分任务

- 每日签到和积分任务，按账号分组显示执行记录。
- 任务页显示今日积分进度、当前任务和已核验积分变化。
- 任务结束、跨天或切换账号后自动刷新额度和统计。
- 自动任务：每天在设定时间运行全部账号，支持精确闹钟与电池优化授权。
- 任务执行上限（开发分支）：单轮最多 120 项，今日总分上限 240 分，受 30 秒请求间隔和 2 小时安全运行上限约束。1.2.0 仍为 30 项。服务端任务限额优先。

### 系统集成

- 桌面小部件和快捷设置磁贴。
- Android 16+ 实时更新：接水显示计时与结算金额，任务显示积分进度，结束后短暂保留完成态。
- 通知栏进度、完成通知与锁屏隐私版本。
- 浅色、深色、跟随系统、纯黑和动态取色。
- 应用内更新：GitHub / Gitee 双源、ETag 缓存、SHA-256 与签名校验、下载进度和失败重试。

## 界面

登录页采用三级步骤：手机号、图形验证码、短信验证码。每一步只有一个输入框，下面是「确定」和「返回上一级」。当前开发分支使用 A 方案「分步卡片」，步骤图标使用 Material 3 Expressive 的 `cookie9Sided` 不规则形状；1.2.0 仍是旧版单页登录。

<p align="center">
  <img src="docs/screenshots/login-designs/flow-step1.png" width="240" alt="登录第一步">
  <img src="docs/screenshots/login-designs/flow-step2.png" width="240" alt="登录第二步">
  <img src="docs/screenshots/login-designs/flow-step3.png" width="240" alt="登录第三步">
</p>

<p align="center">
  <img src="docs/logo/icon-preview-circle.png" width="120" alt="应用图标">
</p>

更多设计稿见 [docs/login-redesign.md](docs/login-redesign.md)，图标源文件见 [docs/logo/source/dayu-4-seigaiha.svg](docs/logo/source/dayu-4-seigaiha.svg)。

## 架构

```text
Flutter UI
  lib/app, lib/features, lib/widgets, lib/theme
        |
        | Pigeon
        v
Kotlin bridge
  bridge/*ApiImpl, Pigeon DTO, 脱敏与线程切换
        |
        v
Kotlin CORE
  网络、签名、账号、设备、任务、存储、通知、小部件、前台服务
        |
        v
服务方接口
```

Dart 负责应用内全部页面。原生层负责网络、签名、凭据、设备会话、任务执行、通知和系统集成。界面层不解析 token，不计算积分，不自行拼装签名参数。

## 与上游项目的关系

本项目基于 [nocookies111/life-798](https://github.com/nocookies111/life-798)（MIT License）修改并重命名，基线为 commit [`8656618`](https://github.com/nocookies111/life-798/commit/86566185aac1138e80c49ff0267d42a18f3452ec)。

- 本项目独立维护，与上游作者、贡献者和「慧生活798」服务提供方没有隶属、合作或授权关系。
- 问题、建议、权利方通知和安全报告请在本仓库反馈，不要打扰上游作者。
- 主要改动：界面由 Jetpack Compose 改为 Flutter；包名改为 `com.dayu.zhishui`；品牌、文案和更新链路独立维护；旧 Compose 工程保留在 `legacy/` 供对照。
- 上游 MIT 文本保留在 [LICENSE-MIT](LICENSE-MIT)。本项目整体采用 GPL-3.0。

## 构建

环境：

- Flutter 3.50.1 stable（Dart 3.14）
- JDK 21
- Android SDK platform 37，build-tools 36.0.0
- 仅构建 `arm64-v8a`

API 地址、签名盐值和渠道参数从根目录 `secrets.properties` 读取，该文件已被 gitignore。仓库只提供 `secrets.properties.example`：

```bash
cp secrets.properties.example secrets.properties
# 编辑 secrets.properties，填入你本人有权使用的配置
```

没有 `secrets.properties` 时项目仍能编译，但无法连接服务端。不要提交真实参数。

```bash
cd flutter_app
flutter pub get
flutter analyze
flutter test

cd android
./gradlew testDebugUnitTest
cd ..

flutter build apk --debug --target-platform android-arm64
flutter build apk --release --target-platform android-arm64
```

Release 签名从环境变量读取：`ANDROID_KEYSTORE_PATH`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`。四项齐全时才会启用正式签名。

Pigeon 代码由 `flutter_app/tool/gen_pigeon.sh` 生成。常用检查：

```bash
bash flutter_app/tool/check_core_unchanged.sh
bash flutter_app/tool/check_core_vs_tag.sh
bash flutter_app/tool/check_rename.sh
bash flutter_app/tool/check_forbidden_terms.sh
python flutter_app/tool/check_icon_padding.py
```

## 项目结构

```text
flutter_app/
  lib/                  Flutter 页面、主题、组件、数据层
  android/              Android 宿主、Kotlin CORE、bridge、原生资源
  pigeons/              Pigeon 通道契约
  tool/                 生成与检查脚本
  test/                 Dart 单元与 Widget 测试
  assets/legal/         应用内法律文本
docs/                   设计、桥接、隐私、发布与截图
legacy/                 改造前的 Jetpack Compose 工程
tool/                   Gitee Release 辅助脚本
.github/                CI、Release、Issue 与 PR 模板
```

## 隐私与数据

账号、设备与设置保存在应用私有目录。应用不会把数据发送到开发者服务器。只有在你主动操作时，才会访问服务方网关、GitHub/Gitee 更新接口和发布页。

详细说明：

- [隐私说明](flutter_app/assets/legal/privacy.md)
- [安全策略](SECURITY.md)
- [第三方许可](THIRD_PARTY_NOTICES.md)

请不要把设备登录信息、账号数据或二维码内容发给他人。

## 积分任务风险

积分任务由自动化请求完成，可能触发平台的频率限制、风控或账号处罚。平台可能扣除、清零或冻结积分，任务也可能失败或不到账。请求成功不等于奖励到账。

本项目的风险提示弹窗会说明执行上限和账号风险。出现异常时请停止任务，并向官方核实。不要为了跑完任务而缩短请求间隔或绕过限流。

## 免责声明

本项目按现状提供，不对可用性、准确性或使用结果作保证。使用本项目产生的风险由使用者承担。依法不得免除或限制的责任不受本声明影响。

## 许可证

本项目采用 [GNU General Public License v3.0](LICENSE)。上游 MIT 文本保留在 [LICENSE-MIT](LICENSE-MIT)。复用或改写的第三方代码与素材见 [NOTICE.md](NOTICE.md) 和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 致谢

- [life-798](https://github.com/nocookies111/life-798)：上游项目与基础功能，MIT License。
- [FlClash](https://github.com/concord-net/FlClash)：Material You 视觉、主题 token 和通用组件的参考，GPL-3.0。
- [QuickieExtended](https://github.com/T8RIN/QuickieExtended)：二维码扫描，MIT。
- Flutter、Riverpod、dynamic_color、shared_preferences、Pigeon 等开源项目。
- 上游贡献者 wasdwx、zhuying66、luckjokerwang 的 PR 与问题分析。

## 贡献与联系

欢迎提交 Issue 和 Pull Request。开始前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。不要提交 `secrets.properties`、keystore、token、完整手机号或真实账号数据。

- GitHub Issues：<https://github.com/xingyiliu615/dayu-tames-the-floods/issues>
- Gitee Issues：<https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/issues>
- 安全报告：见 [SECURITY.md](SECURITY.md)

## 开发进度

`1.2.0` 是当前正式发布版。`feature/v2-polish` 分支包含尚未发布的修复：任务进度源、120/240 上限、打开时通知权限、跨天刷新、消费双币种和新图标。正式安装包以 Releases 为准。
