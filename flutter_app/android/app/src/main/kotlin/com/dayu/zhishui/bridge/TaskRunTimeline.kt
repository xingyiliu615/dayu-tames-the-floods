// 会话 6 新增（bridge 适配层）：给核心任务日志补「首次出现时间」并结构化。
//
// P14：运行记录改为持久化——核心 `TaskRunRepository` 仍是进程级状态，这里把
// bridge 生成的（脱敏日志, 时间）保存到新文件，应用重启后继续展示；同时提供清空入口。
// - 不改变任务执行、并发、频率限制或积分核验逻辑，只观察 `TaskRunRepository.state`；
// - 文本、结果与积分数值全部来自核心日志，不重新计算积分；
// - 一个批次开始/结束时归档上一批，避免新批次把旧记录覆盖。
package com.dayu.zhishui.bridge

import android.content.Context
import com.dayu.zhishui.TaskRunRepository
import com.dayu.zhishui.bridge.pigeon.TaskRunRecord
import com.dayu.zhishui.ui.TaskLogFormatter
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** 运行记录时间线：与核心日志一一对应的（文本, 时间），并持久化保留历史批次。 */
object TaskRunTimeline {
    private val timeFormat = SimpleDateFormat("MM-dd HH:mm:ss", Locale.getDefault())
    private val scope: CoroutineScope by lazy {
        CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    }

    private var current: List<TaskRunLogEntry> = emptyList()
    private var history: List<TaskRunLogEntry> = emptyList()
    private var store: TaskRunHistoryStore? = null
    private var job: Job? = null

    /** 清空后，核心日志仍会因快照请求再次传入；记住这一份以免记录立即复活。 */
    private var clearedLines: List<String>? = null

    /** 应用启动时调用一次；持续观察核心任务状态，保证后台期间的时间也准确。 */
    @Synchronized
    fun start(context: Context) {
        if (job != null) return
        val historyStore = TaskRunHistoryStore(context)
        store = historyStore
        current = historyStore.loadCurrent()
        history = historyStore.loadHistory()
        job = scope.launch {
            TaskRunRepository.state.collect { state ->
                observe(state.logs, running = state.running)
            }
        }
    }

    /**
     * 同步核心日志。可重复调用（同一份日志不会重置时间）；
     * 运行开始时日志为空表示新批次，先把上一批归档到历史，再开始新批次。
     */
    @Synchronized
    fun observe(
        lines: List<String>,
        running: Boolean = false,
        now: String = timeFormat.format(Date())
    ) {
        if (clearedLines != null) {
            if (lines == clearedLines) return
            clearedLines = null
        }
        if (lines.isEmpty()) {
            if (running) {
                archiveCurrent()
            }
            return
        }
        // 兜底：事件流断档后直接收到新批次第一行（同一固定表头）时，先归档旧批次。
        if (running &&
            current.isNotEmpty() &&
            lines.size == 1 &&
            lines[0].startsWith(BATCH_HEADER_PREFIX) &&
            current.none { it.line == lines[0] }
        ) {
            archiveCurrent()
        }
        val times = alignTaskLogTimes(
            previousLines = current.map { it.line },
            previousTimes = current.map { it.time },
            newLines = lines,
            now = now
        )
        val next = lines.mapIndexed { index, line -> TaskRunLogEntry(line, times[index]) }
        if (next == current) return
        current = next
        store?.saveCurrent(current)
    }

    @Synchronized
    fun snapshot(): List<TaskRunLogEntry> =
        (history + current).takeLast(TaskRunHistoryStore.MAX_VISIBLE_RECORDS)

    /**
     * 清空本机保存的全部运行记录（不影响账号、积分或正在执行的任务）。
     * 调用方必须保证当前没有任务在运行；运行中的实时状态由核心持有。
     */
    @Synchronized
    fun clear() {
        current = emptyList()
        history = emptyList()
        clearedLines = TaskRunRepository.state.value.logs
        store?.clear()
    }

    @Synchronized
    private fun archiveCurrent() {
        if (current.isEmpty()) return
        history = (history + current).takeLast(TaskRunHistoryStore.MAX_STORED_RECORDS)
        current = emptyList()
        store?.saveHistory(history)
        store?.saveCurrent(emptyList())
    }

    private const val BATCH_HEADER_PREFIX = "===== 首页任务中心"
}

/**
 * 纯函数（可直接 JVM 单测）：根据上一轮日志/时间与新一轮日志，给出新一轮每行的时间。
 *
 * 核心日志只会追加、原地更新聚合行，或在超过上限时从头部丢弃；
 * 这里按「尾部追加 → 前后缀重合（头部丢弃）→ 位置对比」的顺序识别。
 */
internal fun alignTaskLogTimes(
    previousLines: List<String>,
    previousTimes: List<String>,
    newLines: List<String>,
    now: String
): List<String> {
    require(previousLines.size == previousTimes.size) { "日志与时间数量不一致" }
    if (newLines.isEmpty()) return emptyList()
    if (previousLines.isEmpty()) return List(newLines.size) { now }
    // 1) 只在尾部追加（最常见）。
    if (newLines.size >= previousLines.size &&
        newLines.subList(0, previousLines.size) == previousLines
    ) {
        return previousTimes + List(newLines.size - previousLines.size) { now }
    }
    // 2) 达到日志上限后从头部丢弃：新日志前缀与旧日志后缀重合，保留重合部分的时间。
    val overlap = tailPrefixOverlap(previousLines, newLines)
    if (overlap > 0) {
        return previousTimes.takeLast(overlap) + List(newLines.size - overlap) { now }
    }
    // 3) 日志变短且没有可对齐的尾部：视为新批次重置，全部使用当前时间。
    if (newLines.size < previousLines.size) return List(newLines.size) { now }
    // 4) 其余情况按位置对比：不变的保留时间，原地更新/新增的记为当前时间。
    return newLines.indices.map { index ->
        if (index < previousLines.size && previousLines[index] == newLines[index]) {
            previousTimes[index]
        } else {
            now
        }
    }
}

private fun tailPrefixOverlap(previousLines: List<String>, newLines: List<String>): Int {
    val limit = minOf(previousLines.size, newLines.size)
    for (size in limit downTo 1) {
        val previousTail = previousLines.subList(previousLines.size - size, previousLines.size)
        if (newLines.subList(0, size) == previousTail) return size
    }
    return 0
}

/** 已核验积分变化：只匹配核心执行层写出的两类日志，不做任何换算。 */
private val verifiedGainRegex = Regex("""(?:本账号已核验增加|已核验新增)\s+(\d+)\s*分""")

/**
 * 把一行核心日志转成结构化运行记录。
 *
 * 账号分组复用核心 `TaskLogFormatter.groupByAccount`，文案沿用 `readableText`；
 * 已核验积分只从核心日志里读取，账号级汇总行（无账号前缀）不取数值。
 */
internal fun taskRunRecordOf(line: String, time: String): TaskRunRecord {
    val group = TaskLogFormatter.groupByAccount(listOf(line)).firstOrNull()
    val account = group?.account.orEmpty()
    val message = group?.lines?.singleOrNull() ?: line
    val gainMatch = if (account.isNotEmpty()) verifiedGainRegex.find(line) else null
    return TaskRunRecord(
        accountLabel = account,
        time = time,
        text = TaskLogFormatter.readableText(message),
        failure = TaskLogFormatter.isFailure(line),
        verified = gainMatch != null,
        gained = gainMatch?.groupValues?.get(1)?.toLongOrNull() ?: 0L
    )
}
