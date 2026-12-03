package com.dayu.zhishui

import com.dayu.zhishui.ui.TaskLogFormatter

data class TaskNotificationText(
    val title: String,
    val text: String,
    /** 状态栏芯片短文本（Android 16 Live Updates）；不超过 6 个字符才能完整显示。 */
    val shortCriticalText: String,
    /** 锁屏公开版本：不含账号、设备等敏感信息。 */
    val publicTitle: String,
    val publicText: String
)

/**
 * 只负责把结构化任务状态压缩成通知栏可读的摘要。
 *
 * 账号标签来自 `Account.toString()`，没有昵称时会退化成完整手机号；
 * 通知属于系统可见内容，这里统一脱敏，绝不出现完整手机号。
 */
object TaskNotificationTextFormatter {
    fun format(state: TaskRunState): TaskNotificationText {
        if (!state.running) return finished(state)

        val active = state.lanes.filter {
            it.phase != TaskLanePhase.COMPLETED && it.phase != TaskLanePhase.FAILED
        }
        val detail = when {
            active.isEmpty() -> "正在收尾"
            active.size == 1 -> laneText(active.first())
            else -> active.take(2).joinToString("；") { laneText(it) }.let {
                if (active.size > 2) "$it；还有其他账号正在处理" else it
            }
        }
        val progress = progressText(state, active.firstOrNull())
        val title = if (state.totalGained > 0) {
            "今日任务运行中 · 已确认 +${state.totalGained} 分"
        } else {
            "今日任务运行中"
        }
        return TaskNotificationText(
            title = title,
            text = if (progress.isBlank()) detail else "$progress · $detail",
            shortCriticalText = shortProgress(state, active.firstOrNull()),
            publicTitle = "今日任务运行中",
            publicText = "积分任务正在后台运行，详情请打开应用"
        )
    }

    private fun finished(state: TaskRunState): TaskNotificationText = when (state.result) {
        TaskRunResult.COMPLETED -> TaskNotificationText(
            title = "今日任务已完成",
            text = "本次已确认增加 ${state.totalGained} 分",
            shortCriticalText = "已完成",
            publicTitle = "今日任务已完成",
            publicText = "详情请打开应用查看"
        )
        TaskRunResult.PARTIAL -> TaskNotificationText(
            title = "今日任务已结束 · 部分未完成",
            text = if (state.totalGained > 0) "本次已确认增加 ${state.totalGained} 分，可在运行记录中查看详情"
            else "暂未确认有积分增加，可在运行记录中查看详情",
            shortCriticalText = "部分完成",
            publicTitle = "今日任务已结束",
            publicText = "详情请打开应用查看"
        )
        TaskRunResult.CANCELLED -> TaskNotificationText(
            title = "今日任务已停止",
            text = if (state.totalGained > 0) "停止前已确认增加 ${state.totalGained} 分"
            else "停止前暂未确认有积分增加",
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

    /** 「第 x/共 y 个账号」；多通道时补上通道序号，避免只看到单个通道就误判全局进度。 */
    private fun progressText(state: TaskRunState, primary: TaskLaneState?): String {
        val lane = primary ?: return ""
        val accountIndex = lane.accountIndex.coerceIn(
            if (lane.accountCount > 0) 1 else 0,
            lane.accountCount.coerceAtLeast(0)
        )
        val accounts = if (lane.accountCount > 0) "第 $accountIndex/${lane.accountCount} 个账号" else ""
        return if (state.lanes.size > 1) {
            joinNonBlank("通道 ${lane.laneId}/${lane.laneCount}", accounts)
        } else {
            accounts
        }
    }

    /** 状态栏芯片最多显示 6 个字符：「2/5」或「通道 1/2」的简化形式。 */
    private fun shortProgress(state: TaskRunState, primary: TaskLaneState?): String {
        val lane = primary ?: return "任务中"
        return if (state.lanes.size > 1) {
            "${lane.laneId}/${lane.laneCount}"
        } else if (lane.accountCount > 0) {
            "${lane.accountIndex.coerceIn(1, lane.accountCount)}/${lane.accountCount}"
        } else {
            "任务中"
        }
    }

    private fun laneText(lane: TaskLaneState): String {
        val account = maskSensitiveLabel(lane.accountLabel).takeIf(String::isNotBlank)?.let { "$it · " }.orEmpty()
        return "$account${TaskLogFormatter.readableText(lane.currentTask)}"
    }

    private fun joinNonBlank(vararg parts: String): String =
        parts.filter(String::isNotBlank).joinToString(" · ")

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
