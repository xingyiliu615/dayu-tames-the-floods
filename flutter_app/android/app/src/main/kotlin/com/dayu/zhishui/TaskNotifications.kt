package com.dayu.zhishui

import android.app.Notification
import android.content.Context
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.graphics.drawable.IconCompat

/**
 * 积分任务通知的呈现层（F5 / P12）。
 *
 * 运行中：Android 16+ 用确定进度 ProgressStyle 参与实时更新（Live Updates），
 * 低版本退回普通确定进度条；结束：一次性总结通知，可点击进入任务页。
 * 不参与任务触发、轮询与计分逻辑。
 */
object TaskNotifications {
    /** 任务运行中的实时更新。 */
    fun build(
        context: Context,
        state: TaskRunState,
        progress: TaskNotificationProgress? = null
    ): Notification {
        val content = TaskNotificationTextFormatter.format(state, progress)
        val builder = base(context, state, content)
        if (state.running) {
            builder.setOngoing(true)
            builder.setAutoCancel(false)
            builder.setShowWhen(false)
            applyProgress(context, builder, content.text, progress)
        } else {
            builder.setOngoing(false)
            builder.setAutoCancel(true)
            builder.setShowWhen(false)
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(content.text))
        }
        return builder.build()
    }

    /**
     * 任务结束瞬间的“完成岛”：短暂保持 ongoing + 置顶，让系统把它当作
     * 实时更新的结束态展示；8 秒后由服务主动移除，避免看似仍在运行。
     */
    fun buildCompletion(
        context: Context,
        state: TaskRunState,
        progress: TaskNotificationProgress?
    ): Notification {
        val content = TaskNotificationTextFormatter.format(state, progress)
        return base(context, state, content, allowPromotion = true)
            // 完成态仍保持 ongoing + 置顶 8 秒，才能作为“任务结束岛”显示；
            // 8 秒后由服务主动移除，不是让一条普通通知长期占着。
            .setOngoing(true)
            .setAutoCancel(false)
            .setTimeoutAfter(8_000L)
            .setShowWhen(false)
            .setStyle(NotificationCompat.BigTextStyle().bigText(content.text))
            .build()
    }

    private fun base(
        context: Context,
        state: TaskRunState,
        content: TaskNotificationText,
        allowPromotion: Boolean = state.running
    ): NotificationCompat.Builder {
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
            .setOnlyAlertOnce(true)
            .setSilent(true)

        if (state.running && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
        }
        if (allowPromotion &&
            LiveUpdateSupport.isSupported(Build.VERSION.SDK_INT) &&
            AppNotifications.canPromote(context)
        ) {
            builder.setRequestPromotedOngoing(true)
            builder.setShortCriticalText(content.shortCriticalText)
        }
        return builder
    }

    /**
     * 有明确分母时才画进度条：优先“今日积分 X/Y”，其次“已完成项/总项数”。
     * 两者都未知时不画线，避免用户看到一条没有意义的白条。
     */
    private fun applyProgress(
        context: Context,
        builder: NotificationCompat.Builder,
        contentText: String,
        progress: TaskNotificationProgress?
    ) {
        val max: Int
        val value: Int
        if (progress != null && progress.dailyTotalPoints > 0) {
            max = progress.dailyTotalPoints
            value = progress.dailyEarnedPoints.coerceIn(0, max)
        } else if (progress != null && progress.totalItems > 0) {
            max = progress.totalItems
            value = progress.completedItems.coerceIn(0, max)
        } else {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(contentText))
            return
        }

        builder.setProgress(max, value, false)
        if (LiveUpdateSupport.isSupported(Build.VERSION.SDK_INT)) {
            builder.setStyle(
                NotificationCompat.ProgressStyle()
                    .setProgressSegments(
                        listOf(NotificationCompat.ProgressStyle.Segment(max))
                    )
                    .setProgress(value)
                    .setProgressTrackerIcon(
                        IconCompat.createWithResource(context, R.drawable.ic_logo_mark)
                    )
            )
        } else {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(contentText))
        }
    }
}
