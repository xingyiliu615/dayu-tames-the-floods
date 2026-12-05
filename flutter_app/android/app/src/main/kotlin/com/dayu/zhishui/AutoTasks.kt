package com.dayu.zhishui

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalTime
import java.time.ZonedDateTime

object AutoTasks {
    const val ACTION_RUN = "com.dayu.zhishui.action.AUTO_TASKS"
    private fun preferences(context: Context) = context.getSharedPreferences("auto_tasks", Context.MODE_PRIVATE)
    fun enabled(context: Context) = preferences(context).getBoolean("enabled", false)
    fun time(context: Context): LocalTime = LocalTime.ofSecondOfDay(preferences(context).getInt("minute", 540) * 60L)
    fun permitted(context: Context) = context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

    fun setEnabled(context: Context, enabled: Boolean) {
        preferences(context).edit().putBoolean("enabled", enabled).apply()
        schedule(context)
    }

    fun setTime(context: Context, time: LocalTime) {
        preferences(context).edit().putInt("minute", time.hour * 60 + time.minute).apply()
        schedule(context)
    }

    fun schedule(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val pending = PendingIntent.getBroadcast(
            context, 2401, Intent(context, AutoTaskReceiver::class.java).setAction(ACTION_RUN),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarms.cancel(pending)
        if (!enabled(context) || !permitted(context)) return
        alarms.setExactAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            nextAutoTaskTime(ZonedDateTime.now(), time(context)).toInstant().toEpochMilli(),
            pending
        )
    }
}

internal data class AutoTaskPlan(
    val shouldStart: Boolean,
    val skipPhones: Set<String> = emptySet(),
    val message: String = ""
)

/**
 * 自动任务的前置判断：全部未开通积分/全部今日已领完时不再启动任务服务。
 * 未知（网络失败/响应不可信）不拦截，交给服务自己重试，避免一次超时把自动任务停掉。
 */
internal fun decideAutoTaskPlan(accounts: List<TaskAccountInspection>): AutoTaskPlan {
    if (accounts.isEmpty()) {
        return AutoTaskPlan(shouldStart = false, message = "请先登录账号，再运行积分任务")
    }
    val blocked = accounts.filter { it.blocked }
    val completed = accounts.filter { it.known && it.daily?.complete == true }
    val runnable = accounts.filterNot { it.blocked || (it.known && it.daily?.complete == true) }
    if (runnable.isEmpty()) {
        val message = when {
            blocked.size == accounts.size -> "当前账号未开通积分，已跳过自动任务"
            completed.size == accounts.size -> "今日积分已领取完成，已跳过自动任务"
            else -> "账号未开通积分或今日已领取完成，已跳过自动任务"
        }
        return AutoTaskPlan(shouldStart = false, message = message)
    }
    return AutoTaskPlan(
        shouldStart = true,
        skipPhones = (blocked + completed).mapNotNull { it.account.phone }.toSet()
    )
}

class AutoTaskReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AutoTasks.schedule(context)
        // 开机、升级和时间变更只恢复计划，不立即执行任务。
        if (intent.action != AutoTasks.ACTION_RUN || !AutoTasks.enabled(context)) return
        val pending = goAsync()
        CoroutineScope(SupervisorJob() + Dispatchers.IO).launch {
            val plan = if (!TaskRiskConsent.isConfirmed(context)) {
                AutoTaskPlan(
                    shouldStart = false,
                    message = "请先进入积分任务页，阅读风险提示并确认"
                )
            } else {
                try {
                    val accounts = AccountStore.list(context)
                        .filter { it.hasToken() || it.hasAppToken() }
                    decideAutoTaskPlan(TaskDailyInspector.inspect(accounts))
                } catch (_: Throwable) {
                    // 检查失败不阻断自动任务，退回原行为让服务自己处理。
                    AutoTaskPlan(shouldStart = true)
                }
            }
            withContext(Dispatchers.Main) {
                try {
                    if (plan.shouldStart) {
                        val result = TaskForegroundService.start(context, plan.skipPhones)
                        notifyIfNotStarted(context, result)
                    } else {
                        notifyAutoTaskSkipped(context, plan.message)
                    }
                } finally {
                    pending.finish()
                }
            }
        }
    }

    private fun notifyIfNotStarted(context: Context, result: TaskForegroundService.StartResult) {
        val message = when (result) {
            TaskForegroundService.StartResult.RISK_NOT_CONFIRMED -> "请先进入积分任务页，阅读风险提示并确认"
            TaskForegroundService.StartResult.NO_ACCOUNTS -> "没有可运行的积分账号，已跳过自动任务"
            TaskForegroundService.StartResult.FAILED -> "请打开应用运行积分任务"
            else -> return
        }
        notifyAutoTaskSkipped(context, message)
    }

    private fun notifyAutoTaskSkipped(context: Context, message: String) {
        AppNotifications.ensureChannels(context)
        val manager = context.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return
        manager.notify(2402, Notification.Builder(context, AppNotifications.CHANNEL_TASK_PROGRESS)
            .setSmallIcon(R.drawable.ic_water_drop)
            .setContentTitle("自动积分任务未启动")
            .setContentText(message)
            .setContentIntent(AppNotifications.openApp(context, false, 2402))
            .setAutoCancel(true)
            .build())
    }
}
