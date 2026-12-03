package com.dayu.zhishui.bridge

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent

import com.dayu.zhishui.WaterWidgetProvider

/**
 * 会话 8：设备列表变更后刷新桌面小部件。
 *
 * 原 ConfigActivity 在 onResume 与设备编辑/移除/设为默认后调用 `updateWidgets()`
 * （ConfigActivity.kt:147、L381-423）；Flutter 宿主没有等价时机，因此由 bridge 在
 * 同样的三个写操作成功后补一次刷新，让小部件读到的当前设备与 App 一致。
 *
 * 只发送标准 `APPWIDGET_UPDATE` 广播，小部件自身的触发条件、文案与数据来源都不变。
 */
internal object WidgetRefresh {
    fun request(context: Context) {
        try {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val component = ComponentName(context, WaterWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return
            context.sendBroadcast(
                Intent(context, WaterWidgetProvider::class.java).apply {
                    action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
            )
        } catch (_: RuntimeException) {
            // 小部件刷新失败不应影响设备写入本身。
        }
    }
}
