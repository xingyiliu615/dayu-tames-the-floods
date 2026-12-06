package com.dayu.zhishui

import com.dayu.zhishui.ui.TaskLogFormatter

data class TaskNotificationText(
    val title: String,
    val text: String,
    /** 状态栏芯片短文本（Android 16 Live Updates）；最多 6 个字符才能完整显示。 */
    val shortCriticalText: String,
    /** 锁屏公开版本：不含账号、设备等敏感信息。 */
    val publicTitle: String,
    val publicText: String
)

/**
 * 任务实时更新所需的进度快照。
 *
 * 积分任务执行在 CORE 内完成；这里只携带通知展示需要的计数，不参与调度与计分。
 * [dailyTotalPoints] 来自任务目录的 score×limit + 签到分；为 0 表示本次无法确定，
 * 此时退回“已完成项/总项数”，绝不显示无意义的 1/1。
 */
data class TaskNotificationProgress(
    val completedItems: Int = 0,
    val totalItems: Int = 0,
    val dailyTotalPoints: Int = 0,
    val dailyEarnedPoints: Int = 0,
    val currentRound: Int = 0,
    val currentTotal: Int = 0,
    val dailyComplete: Boolean = false
)

/**
 * 只负责把结构化任务状态压缩成通知栏可读的摘要。
 *
 * 账号标签来自 `Account.toString()`，没有昵称时会退化成完整手机号；
 * 通知属于系统可见内容，这里统一脱敏，绝不出现完整手机号。
 */
object TaskNotificationTextFormatter {
    private const val CHIP_MAX = 6

    fun format(
        state: TaskRunState,
        progress: TaskNotificationProgress? = null
    ): TaskNotificationText {
        if (!state.running) return finished(state, progress)

        val active = state.lanes.filter {
            it.phase != TaskLanePhase.COMPLETED && it.phase != TaskLanePhase.FAILED
        }
        val primary = active.firstOrNull() ?: state.lanes.firstOrNull()
        val baseDetail = when {
            primary == null -> "正在准备任务"
            active.size > 1 -> "${taskText(primary, progress)} · 另有 ${active.size - 1} 个账号"
            else -> taskText(primary, progress)
        }
        val daily = dailyProgressText(progress)
        val detail = if (daily.isNotEmpty()) "$baseDetail · $daily" else baseDetail
        return TaskNotificationText(
            title = runningTitle(state, progress),
            text = detail,
            shortCriticalText = runningChip(state, progress),
            publicTitle = "积分任务进行中",
            publicText = "积分任务正在后台运行，详情请打开应用"
        )
    }

    private fun runningTitle(state: TaskRunState, progress: TaskNotificationProgress?): String {
        // 收起态和展开态必须来自同一个数：优先“今日已增”，没有今日分母时才退回“本次”。
        val today = todayGained(progress)
        if (today != null && today > 0) return "积分任务 · 今日已增 $today 分"
        if (state.totalGained > 0) return "积分任务 · 本次 +${state.totalGained} 分"
        return "积分任务运行中"
    }

    /**
     * 今日已领取的积分（含运行前已签到/已完成的部分）。
     * 返回 null 表示服务端没有给出今日分母，此时只能退回“本次已核验”。
     */
    private fun todayGained(progress: TaskNotificationProgress?): Int? {
        if (progress == null || progress.dailyTotalPoints <= 0) return null
        return progress.dailyEarnedPoints.coerceIn(0, progress.dailyTotalPoints)
    }

    private fun dailyProgressText(progress: TaskNotificationProgress?): String {
        if (progress == null || progress.dailyTotalPoints <= 0) return ""
        val total = progress.dailyTotalPoints
        val earned = progress.dailyEarnedPoints.coerceIn(0, total)
        return "今日进度 $earned/$total"
    }

    private fun taskText(lane: TaskLaneState, progress: TaskNotificationProgress?): String {
        val task = TaskLogFormatter.readableText(lane.currentTask).trim().ifBlank { "正在准备任务" }
        val round = progress?.currentRound ?: 0
        val total = progress?.currentTotal ?: 0
        return if (total > 1 && round in 1..total) "$task $round/$total" else task
    }

    private fun runningChip(state: TaskRunState, progress: TaskNotificationProgress?): String {
        // 与 runningTitle 同源：有今日分母时显示“今日已增”，否则显示“本次已核验”。
        val today = todayGained(progress)
        if (today != null && today > 0) return fitChip("+${today}分")
        if (state.totalGained > 0) return fitChip("+${state.totalGained}分")
        if (progress != null && progress.totalItems > 0) {
            val value = "${progress.completedItems.coerceIn(0, progress.totalItems)}/${progress.totalItems}"
            if (value.length <= CHIP_MAX) return value
        }
        return "任务中"
    }

    private fun finished(state: TaskRunState, progress: TaskNotificationProgress?): TaskNotificationText =
        when (state.result) {
            TaskRunResult.COMPLETED -> completed(state, progress)
            TaskRunResult.PARTIAL -> TaskNotificationText(
                title = "今日任务已结束 · 部分未完成",
                text = finishedDetail(
                    state,
                    progress,
                    todayGainText(progress) ?: "本次 +${state.totalGained} 分",
                    "暂未确认有积分增加"
                ),
                shortCriticalText = "部分完成",
                publicTitle = "今日任务已结束",
                publicText = "详情请打开应用查看"
            )
            TaskRunResult.CANCELLED -> TaskNotificationText(
                title = "今日任务已停止",
                text = finishedDetail(
                    state,
                    progress,
                    "停止前 +${state.totalGained} 分",
                    "停止前暂未确认有积分增加"
                ),
                shortCriticalText = "已停止",
                publicTitle = "今日任务已停止",
                publicText = "详情请打开应用查看"
            )
            TaskRunResult.FAILED -> TaskNotificationText(
                title = "今日任务运行失败",
                text = state.logs.lastOrNull()
                    ?.takeIf(String::isNotBlank)
                    ?.let(TaskLogFormatter::readableText)
                    ?: if (state.totalGained > 0) "本次已确认增加 ${state.totalGained} 分"
                        else "暂未确认有积分增加",
                shortCriticalText = "失败",
                publicTitle = "今日任务运行失败",
                publicText = "详情请打开应用查看"
            )
            TaskRunResult.NONE -> TaskNotificationText(
                title = "今日任务",
                text = "等待开始",
                shortCriticalText = "待开始",
                publicTitle = "今日任务",
                publicText = "详情请打开应用查看"
            )
        }

    private fun completed(state: TaskRunState, progress: TaskNotificationProgress?): TaskNotificationText {
        val total = progress?.dailyTotalPoints ?: 0
        val earned = (progress?.dailyEarnedPoints ?: 0).let {
            if (total > 0) it.coerceIn(0, total) else it
        }
        val complete = progress?.dailyComplete == true || (total > 0 && earned >= total)
        return if (complete) {
            TaskNotificationText(
                title = "今日积分已领取完成",
                text = if (total > 0) {
                    "今日 $earned/$total 分" + if (state.totalGained > 0) " · 本次 +${state.totalGained}" else ""
                } else {
                    "今日任务已全部完成"
                },
                shortCriticalText = "已完成",
                publicTitle = "今日积分已领取完成",
                publicText = "详情请打开应用查看"
            )
        } else {
            TaskNotificationText(
                title = "今日任务已完成",
                text = todayGainText(progress)
                    ?: if (state.totalGained > 0) "本次已确认增加 ${state.totalGained} 分"
                    else "本次任务已全部完成",
                shortCriticalText = "已完成",
                publicTitle = "今日任务已完成",
                publicText = "详情请打开应用查看"
            )
        }
    }

    /** 有今日分母时优先展示“今日已增”，与运行中的标题/芯片保持同一口径。 */
    private fun todayGainText(progress: TaskNotificationProgress?): String? {
        val today = todayGained(progress) ?: return null
        return if (today > 0) "今日已增 $today 分" else null
    }

    private fun finishedDetail(
        state: TaskRunState,
        progress: TaskNotificationProgress?,
        withGain: String,
        withoutGain: String
    ): String {
        val base = if (state.totalGained > 0) withGain else withoutGain
        val total = progress?.dailyTotalPoints ?: 0
        return if (total > 0) {
            val earned = (progress?.dailyEarnedPoints ?: 0).coerceIn(0, total)
            "$base · 今日 $earned/$total 分"
        } else {
            base
        }
    }

    private fun fitChip(value: String): String = value.take(CHIP_MAX)

    private val phonePattern = Regex("(?<!\\d)1\\d{10}(?!\\d)")

    /** 通知里绝不出现完整手机号：无论账号标签是昵称还是手机号，都只保留脱敏片段。 */
    internal fun maskSensitiveLabel(label: String): String {
        val trimmed = label.trim()
        if (trimmed.isEmpty()) return ""
        return phonePattern.replace(trimmed) { match ->
            val value = match.value
            value.take(3) + "****" + value.takeLast(4)
        }
    }
}
