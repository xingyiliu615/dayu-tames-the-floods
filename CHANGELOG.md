# 更新日志（CHANGELOG）

本项目自 1.0.0 起是基于上游 life-798 独立维护、重新命名的版本；上游历史提交与旧版本记录请见
[nocookies111/life-798](https://github.com/nocookies111/life-798)（MIT License）。

## 1.0.0 — 2026-12-04

首个独立版本，基于上游 life-798 的 commit `86566185aac1138e80c49ff0267d42a18f3452ec`
（2026-10-22，v5.5.0 之后）。

### 新增

- Flutter 应用外壳与全部页面：首页、任务、我的、登录、添加设备、额度详情（钱包/积分）、消费记录、
  自动任务、外观、水量设置、应用更新、关于与法律文本。
- Material 3 / Material You：动态取色、连续圆角、悬浮底栏、浅色/深色/纯黑、M3E 动效与波浪进度。
- Android 16+ Live Updates 实时通知；低版本自动降级为普通前台通知。
- 应用内更新：GitHub / Gitee 双源、ETag、应用内下载、SHA-256/包名/版本/签名校验、系统安装器确认。
- 发布链路：GitHub Actions（Action 固定 SHA、APK + `.sha256`、Release 不覆盖）与 Gitee 发布脚本。
- 发布文档：`SECURITY.md`、Issue 模板、`docs/RELEASE_CHECKLIST.md`。

### 变更

- 改名「大禹治水」：`applicationId` / `namespace` / Kotlin 包名改为 `com.dayu.zhishui`，
  Dart 包名改为 `dayu_zhishui`，版本号 `1.0.0+1`（versionCode 1）。
- 界面由 Jetpack Compose 改为 Flutter；网络、签名、账号、任务、存储、小部件、磁贴、前台服务与通知
  仍由 Kotlin 核心实现。
- 关于页、README、NOTICE 与法律文本统一新的项目名称与仓库地址；上游署名与 MIT 文本保留。

### 移除

- 关于页「支持开发者」入口、爱发电链接与相关文案/资源。
- debug 组件画廊、Bridge Playground 与旧占位页面；release 构建不再包含调试入口。
- 不再使用 miuix（原 Compose 下拉刷新组件）。

### 说明

- 许可证：上游 life-798 以 MIT 发布；本项目在复用 FlClash（GPL-3.0）设计系统代码后整体按 GPL-3.0 发布，
  `LICENSE` 全文未改，`LICENSE-MIT` 保留上游 MIT 文本。
- 应用内更新需要 `REQUEST_INSTALL_PACKAGES` 与非导出 `FileProvider`；安装始终由系统安装器确认。
- 用 debug 或测试密钥签名的版本无法覆盖升级到正式版；正式发布前请使用最终 release keystore。
