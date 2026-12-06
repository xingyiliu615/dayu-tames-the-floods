package com.dayu.zhishui.bridge

import android.content.Context
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.TaskDailyInspector
import com.dayu.zhishui.TaskForegroundService
import com.dayu.zhishui.TaskRiskConsent
import com.dayu.zhishui.TaskRunRepository
import com.dayu.zhishui.TaskRunState
import com.dayu.zhishui.bridge.pigeon.TaskApi
import com.dayu.zhishui.bridge.pigeon.TaskLaneSnapshot
import com.dayu.zhishui.bridge.pigeon.TaskOverview
import com.dayu.zhishui.bridge.pigeon.TaskRunRecord
import com.dayu.zhishui.bridge.pigeon.TaskRunSnapshot
import com.dayu.zhishui.bridge.pigeon.TaskStartResult
import com.dayu.zhishui.bridge.pigeon.TaskStartResultEnum
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** B-020~B-022：风险确认、启动积分任务、任务进度快照与今日积分完成度。 */
class TaskApiImpl(
    private val context: Context,
    private val permissions: BridgePermissions
) : TaskApi {

    override suspend fun isRiskConfirmed(): Boolean = withContext(Dispatchers.IO) {
        TaskRiskConsent.isConfirmed(context)
    }

    override suspend fun confirmRisk() = withContext(Dispatchers.IO) {
        TaskRiskConsent.confirm(context)
    }

    override suspend fun startTasks(): TaskStartResult {
        // moved from ConfigActivity.kt:169-188（runTasksInHome）
        val accounts = AccountStore.list(context).filter { it.hasToken() || it.hasAppToken() }
        if (accounts.isEmpty()) {
            return TaskStartResult(TaskStartResultEnum.NO_ACCOUNTS, "请先添加并登录账号")
        }
        if (!TaskRiskConsent.isConfirmed(context)) {
            return TaskStartResult(
                TaskStartResultEnum.RISK_NOT_CONFIRMED,
                "请先进入积分任务页，阅读风险提示并确认"
            )
        }

        // C3/P12：先确认积分档案与今日完成度。全部未开通 → 不启动；
        // 全部已领完 → 直接返回 ALREADY_COMPLETED，避免按钮看起来可点但再按不涨分。
        val infos = withContext(Dispatchers.IO) { TaskDailyInspector.inspect(accounts) }
        val blockedPhones = infos.filter { it.blocked }.mapNotNull { it.account.phone }.toSet()
        val runnable = infos.filterNot { it.blocked }
        if (runnable.isEmpty()) {
            return TaskStartResult(
                TaskStartResultEnum.NO_ACCOUNTS,
                "当前账号未开通积分，请先在官方客户端启用积分功能"
            )
        }
        val daily = runnable.mapNotNull { it.daily }
        if (daily.size == runnable.size && daily.isNotEmpty() && daily.all { it.complete }) {
            return TaskStartResult(
                TaskStartResultEnum.ALREADY_COMPLETED,
                "今日积分已领取完成，无需重复运行"
            )
        }

        val result = withContext(Dispatchers.Main) {
            TaskForegroundService.start(context, blockedPhones)
        }
        // moved from ConfigActivity.kt:105/193-204（runWithNotificationPermission）：
        // 启动成功或已在运行时申请通知权限，失败不申请。
        if (result == TaskForegroundService.StartResult.STARTED ||
            result == TaskForegroundService.StartResult.ALREADY_RUNNING
        ) {
            withContext(Dispatchers.Main) { permissions.requestNotificationsIfNeeded() }
        }
        return when (result) {
            TaskForegroundService.StartResult.STARTED -> TaskStartResult(TaskStartResultEnum.STARTED, "")
            TaskForegroundService.StartResult.ALREADY_RUNNING ->
                TaskStartResult(TaskStartResultEnum.ALREADY_RUNNING, "积分任务正在运行，请勿重复启动")
            TaskForegroundService.StartResult.RISK_NOT_CONFIRMED ->
                TaskStartResult(TaskStartResultEnum.RISK_NOT_CONFIRMED, "请先进入积分任务页，阅读风险提示并确认")
            TaskForegroundService.StartResult.NO_ACCOUNTS ->
                TaskStartResult(TaskStartResultEnum.NO_ACCOUNTS, "当前账号未开通积分，请先在官方客户端启用积分功能")
            TaskForegroundService.StartResult.FAILED ->
                TaskStartResult(TaskStartResultEnum.FAILED, "积分任务启动失败，请保持应用在前台后重试")
        }
    }

    override suspend fun currentTaskRun(): TaskRunSnapshot = withContext(Dispatchers.IO) {
        snapshotOf(context, TaskRunRepository.state.value)
    }

    /** 可运行账号统计 + 今日积分完成度（全部网络读取在 IO 线程，DTO 只带脱敏结果）。 */
    override suspend fun taskOverview(): TaskOverview = withContext(Dispatchers.IO) {        val run = TaskRunRepository.state.value
        val accounts = AccountStore.list(context)
        val withToken = accounts.filter { it.hasToken() || it.hasAppToken() }
        val infos = TaskDailyInspector.inspect(withToken)
        val blockedPhones = infos.asSequence()
            .filter { it.blocked }
            .mapNotNull { it.account.phone }
            .toSet()
        val ui = TaskUiStateFactory.from(
            accounts = accounts,
            running = run.running,
            totalGained = run.totalGained,
            logs = run.logs,
            lanes = run.lanes,
            result = run.result,
            pointsBlockedPhones = blockedPhones
        )

        val runnable = infos.filterNot { it.blocked }
        val daily = runnable.mapNotNull { it.daily }
        val dailyKnown = runnable.isNotEmpty() && daily.size == runnable.size
        val completeAccounts = runnable.count { it.daily?.complete == true }
        TaskOverview(
            totalAccounts = ui.totalAccounts.toLong(),
            runnableAccounts = ui.runnableAccounts.toLong(),
            dualPlatformAccounts = ui.dualPlatformAccounts.toLong(),
            canRun = ui.canRun,
            summary = ui.summary,
            pointsBlockedAccounts = blockedPhones.count { phone ->
                accounts.any { it.phone == phone && (it.hasToken() || it.hasAppToken()) }
            }.toLong(),
            dailyKnown = dailyKnown,
            dailyTotalPoints = if (dailyKnown) daily.sumOf { it.totalPoints }.toLong() else 0L,
            dailyEarnedPoints = if (dailyKnown) daily.sumOf { it.earnedPoints }.toLong() else 0L,
            dailyComplete = dailyKnown && completeAccounts == runnable.size,
            dailyAccountCount = runnable.size.toLong(),
            dailyCompleteAccounts = completeAccounts.toLong()
        )
    }

    override suspend fun clearTaskRunHistory() = withContext(Dispatchers.IO) {
        if (TaskRunRepository.state.value.running) {
            throw BridgeError.invalid("任务运行中，结束后再清空运行记录")
        }
        TaskRunTimeline.clear()
    }

}

/** 兜底：11 位、1 开头的数字串按手机号处理（任务日志本身不含设备号/订单号）。 */
private val mobileLike = Regex("""(?<!\d)1\d{10}(?!\d)""")

/** 把核心 TaskRunState 转成 DTO，并对日志/通道账号标签做手机号脱敏（安全适配）。 */
internal fun snapshotOf(context: Context, state: TaskRunState): TaskRunSnapshot {
    val phoneMap = AccountStore.list(context)
        .associate { it.phone.orEmpty() to maskPhone(it.phone.orEmpty()) }
    fun sanitize(raw: String): String {
        var out = raw
        phoneMap.forEach { (phone, masked) -> if (phone.isNotEmpty()) out = out.replace(phone, masked) }
        // 账号在运行中被删除时 phoneMap 不再包含它，兜底遮蔽仍残留的 11 位手机号。
        return mobileLike.replace(out) { maskPhone(it.value) }
    }
    // 记录时间线：幂等同步，保证无论事件流还是主动拉取都能拿到带时间的记录。
    TaskRunTimeline.observe(state.logs, running = state.running)
    return TaskRunSnapshot(
        running = state.running,
        totalGained = state.totalGained.toLong(),
        logs = state.logs.map(::sanitize),
        lanes = state.lanes.map { lane ->
            TaskLaneSnapshot(
                laneId = lane.laneId.toLong(),
                laneCount = lane.laneCount.toLong(),
                accountIndex = lane.accountIndex.toLong(),
                accountCount = lane.accountCount.toLong(),
                accountLabel = sanitize(lane.accountLabel),
                currentTask = com.dayu.zhishui.ui.TaskLogFormatter.readableText(lane.currentTask),
                phase = lane.phase.toPigeon(),
                gained = lane.gained.toLong()
            )
        },
        result = state.result.toPigeon(),
        records = TaskRunTimeline.snapshot().map { entry ->
            taskRunRecordOf(sanitize(entry.line), entry.time)
        }
    )
}
