package com.dayu.zhishui

import android.content.Intent

/**
 * 原生入口（通知 / 快捷设置磁贴 / 桌面小部件）到 Flutter 页面的路由参数。
 *
 * 会话 8：上述组件的点击 Intent 统一改为「带路由参数打开 MainActivity」，
 * 页面映射与兜底由 Flutter 端处理（见 `lib/app/native_entry.dart`）。
 * 触发时机与业务逻辑不变：Intent 仍由 AppNotifications / WaterTileService /
 * WaterWidgetProvider 在原有位置构造，只是目标 Activity 换成 Flutter 宿主。
 */
object NativeRoutes {
    /** 目标路由：home / tasks / me；未知值由 Flutter 兜底到首页。 */
    const val EXTRA_ROUTE = "com.dayu.zhishui.EXTRA_ROUTE"

    /** 与旧 Compose ConfigActivity 的常量同名同值：打开 App 后提示「控制中心出水失败…」。 */
    const val EXTRA_OPEN_WATER_RECOVERY = "com.dayu.zhishui.EXTRA_OPEN_WATER_RECOVERY"

    const val ROUTE_HOME = "home"
    const val ROUTE_TASKS = "tasks"
    const val ROUTE_ME = "me"

    /**
     * 从 Intent 提取路由参数；普通启动（既无路由也无恢复标记）返回 null。
     */
    fun entryFrom(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val recovery = intent.getBooleanExtra(EXTRA_OPEN_WATER_RECOVERY, false)
        val route = intent.getStringExtra(EXTRA_ROUTE)
        if (route == null && !recovery) return null
        return mapOf(
            "route" to (route ?: ROUTE_HOME),
            "waterRecovery" to recovery,
        )
    }

    /**
     * 消费后移除路由 extra，避免 Activity 重建或再次进入时重复提示。
     * 对应原 ConfigActivity.consumeRecoveryIntent（ConfigActivity.kt:132-138）。
     */
    fun consume(intent: Intent) {
        intent.removeExtra(EXTRA_ROUTE)
        intent.removeExtra(EXTRA_OPEN_WATER_RECOVERY)
    }
}
