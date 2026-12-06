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
</p>

大禹治水把校园饮水机的启停、余额、消费记录和每日积分任务放进一个 Android 应用。界面用 Flutter 重写，网络、签名、账号、设备控制、任务调度、通知、小部件和快捷设置磁贴仍由 Kotlin 完成。

> 非官方项目，与「慧生活798」服务提供方没有隶属、合作或授权关系。请只使用你本人有权访问的账户和设备，并遵守服务规则与当地法律。

## 下载

最新正式版为 **1.3.0**（versionCode 5），要求 Android 13+，仅支持 `arm64-v8a`。

| 平台 | 发布页 |
|---|---|
| GitHub（主仓库） | <https://github.com/xingyiliu615/dayu-tames-the-floods/releases> |
| Gitee（镜像） | <https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases> |

APK 与 `.sha256` 同名，两个源可以互相校验。安装前请确认文件哈希，首次安装需允许来源安装未知应用。

## 功能概览

- 饮水设备启动、停止、状态同步与消费结算。
- 多账号短信登录、设备别名、默认设备、扫码添加。
- 钱包余额、支付宝充值、今日/本月/本年消费统计与账单明细。
- 每日签到、积分任务、自动任务与按账号分组的运行记录。
- Android 16+ 实时更新、桌面小部件、快捷设置磁贴。
- GitHub / Gitee 双源应用内更新，下载后校验 SHA-256 与签名。

## 源码与文档

完整的 README、构建说明、设计文档与桥接清单在 [`feature/v2-polish`](https://github.com/xingyiliu615/dayu-tames-the-floods/tree/feature/v2-polish) 分支：

- [完整 README](https://github.com/xingyiliu615/dayu-tames-the-floods/blob/feature/v2-polish/README.md)
- [更新日志](https://github.com/xingyiliu615/dayu-tames-the-floods/blob/feature/v2-polish/CHANGELOG.md)
- [登录页设计](https://github.com/xingyiliu615/dayu-tames-the-floods/blob/feature/v2-polish/docs/login-redesign.md)

本 `main` 分支目前只作为仓库首页与发布入口。源码、测试与最新开发内容在 `feature/v2-polish`。

## 说明

本项目采用 GPL-3.0。上游 life-798 的 MIT 文本保留在 [LICENSE-MIT](LICENSE-MIT)。请阅读完整 README 中的隐私、积分任务风险与免责声明后再使用。

问题与安全报告请通过 [GitHub Issues](https://github.com/xingyiliu615/dayu-tames-the-floods/issues) 提交。
