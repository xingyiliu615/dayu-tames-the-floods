// F9：应用内更新链路已恢复（双源检查、应用内下载、SHA-256 与 APK 身份校验）。
//
// 自动检查仍由 AppShell 在启动/回前台触发，是否到期由 Kotlin 判断（最多每 24 小时一次）。
const bool kAppUpdateCheckEnabled = true;
