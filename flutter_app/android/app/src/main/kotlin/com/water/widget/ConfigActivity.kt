package com.water.widget

import android.app.Activity

/**
 * 占位 Activity（会话 1）。
 *
 * 原 Compose 的 ConfigActivity 按 docs/core-vs-ui.md 属于 UI，本会话不复制、manifest 不声明。
 * 但 CORE 的 AppNotifications / WaterTileService / WaterWidgetProvider 直接持有
 * `ConfigActivity.class` 字面量，因此这里提供一个最小占位类，仅保证 CORE 可编译。
 *
 * 会话 8 将把「通知 / 磁贴 / 小部件点击后打开 App」的真实路由重定向到 Flutter 页面，
 * 届时再替换或接回本占位。
 */
class ConfigActivity : Activity() {
    companion object {
        const val EXTRA_OPEN_WATER_RECOVERY = "com.water.widget.EXTRA_OPEN_WATER_RECOVERY"
    }
}
