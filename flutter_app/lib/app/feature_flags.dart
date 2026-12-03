// R1 功能开关：改名后、F9（发布与更新链路重建）完成前，暂停应用内更新检查。
//
// 只作用于 Dart 层：隐藏「我的 → 更新」入口，启动/回前台不再自动检查；
// Kotlin 侧 UpdateApi 与自动检查策略保留不动，便于 F9 直接恢复并重新验证。
// TODO(F9)：确认新仓库发布流水线与 APK 资产名后改为 true，并恢复
// `_autoCheckUpdate`、更新入口与相关测试。
const bool kAppUpdateCheckEnabled = false;
