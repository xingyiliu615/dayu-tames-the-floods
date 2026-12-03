package com.dayu.zhishui

import android.app.Notification
import android.content.Context
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.graphics.drawable.IconCompat

/**
 * 积分任务通知的呈现层（F5）。
 *
 * 运行中：Android 16+ 用 ProgressStyle 参与实时更新（Live Updates），
 * 锁屏公开版本不含账号信息；结束/失败：一次性总结通知，可点击进入任务页。
 * 不参与任务触发、轮询与计分逻辑。
 */
object TaskNotifications {
    fun build(context: Context, state: TaskRunState): Notification {
        val content = TaskNotificationTextFormatter.format(state)
        val builder = AppNotifications.builder(context, AppNotifications.CHANNEL_TASK_PROGRESS)
            .setContentTitle(content.title)
            .setContentText(content.text)
            .setContentIntent(
                AppNotifications.openApp(
                    context,
                    NativeRoutes.ROUTE_TASKS,
                    false,
                    AppNotifications.TASK_PROGRESS_ID
                )
            )
            .setCategory(
                if (state.running) NotificationCompat.CATEGORY_PROGRESS
                else NotificationCompat.CATEGORY_STATUS
            )
            .setPublicVersion(
                AppNotifications.publicVersion(
                    context,
                    AppNotifications.CHANNEL_TASK_PROGRESS,
                    content.publicTitle,
                    content.publicText,
                    NativeRoutes.ROUTE_TASKS,
                    AppNotifications.TASK_PROGRESS_ID + 10
                )
            )
            .setOngoing(state.running)
            .setAutoCancel(!state.running)
            .setShowWhen(false)

        if (state.running) {
            builder.setProgress(0, 0, true)
            if (LiveUpdateSupport.isSupported(Build.VERSION.SDK_INT)) {
                builder.setStyle(
                    NotificationCompat.ProgressStyle()
                        .setProgressIndeterminate(true)
                        .setProgressTrackerIcon(
                            IconCompat.createWithResource(context, R.drawable.ic_water_drop)
                        )
                )
                if (AppNotifications.canPromote(context)) {
                    builder.setRequestPromotedOngoing(true)
                    builder.setShortCriticalText(content.shortCriticalText)
                }
            } else {
                builder.setStyle(NotificationCompat.BigTextStyle().bigText(content.text))
            }
        } else {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(content.text))
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
        }
        return builder.build()
    }
}
