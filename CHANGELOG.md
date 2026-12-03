# 更新日志（CHANGELOG）

本项目自 1.0.0 起是基于上游 life-798 独立维护、重新命名的版本；上游历史提交与旧版本记录请见
[nocookies111/life-798](https://github.com/nocookies111/life-798)（MIT License）。

## 1.0.0 — 2026-12-03

基于上游 life-798 的 commit `86566185aac1138e80c49ff0267d42a18f3452ec`（2026-10-22，v5.5.0 之后）的独立版本。

- 改名「大禹治水」：`applicationId` / `namespace` / Kotlin 包名改为 `com.dayu.zhishui`，Dart 包名改为
  `dayu_zhishui`，版本号 1.0.0+1（versionCode 1）。
- Android 组件、Intent action、Pigeon 通道名、Gradle 项目名与 APK 产物名随之更新；迁移只做包名字符串的
  机械替换，业务逻辑未改。
- 应用内更新检查在 F9（发布与更新链路重建）完成前暂停：Dart 层隐藏「检查更新」入口，启动与回前台不再
  自动检查；Kotlin 侧能力保留。
- 文档新增 README「与上游项目的关系」；关于页标注「基于 life-798（MIT）修改」；新增本 CHANGELOG。
- 许可证：上游 life-798 以 MIT 发布；本项目自 FlClash 设计系统复用起整体按 GPL-3.0 发布，LICENSE 全文未改。
