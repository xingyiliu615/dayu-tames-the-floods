package com.dayu.zhishui.bridge

import android.content.Context
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.IlifeApi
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

/** B-020~B-022：风险确认、启动积分任务、任务进度快照。 */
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
        // C3：先探一次积分档案。全部账号都未开通时直接返回，避免服务启动后 1 秒失败、
        // 只在日志里留下“用户不存在积分信息”。
        val blocked = probePointsBlockedPhones()
        val withToken = AccountStore.list(context).filter { it.hasToken() || it.hasAppToken() }
        if (withToken.isNotEmpty() && withToken.all { it.phone in blocked }) {
            return TaskStartResult(
                TaskStartResultEnum.NO_ACCOUNTS,
                "当前账号未开通积分，请先在官方客户端启用积分功能"
            )
        }
        val result = withContext(Dispatchers.Main) { TaskForegroundService.start(context) }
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

    /** 可运行账号统计：复用核心 TaskUiStateFactory，不在 Dart 侧重新判断登录状态。 */
    override suspend fun taskOverview(): TaskOverview = withContext(Dispatchers.IO) {
        val run = TaskRunRepository.state.value
        val accounts = AccountStore.list(context)
        val blocked = probePointsBlockedPhones()
        val ui = TaskUiStateFactory.from(
            accounts = accounts,
            running = run.running,
            totalGained = run.totalGained,
            logs = run.logs,
            lanes = run.lanes,
            result = run.result,
            pointsBlockedPhones = blocked
        )
        TaskOverview(
            totalAccounts = ui.totalAccounts.toLong(),
            runnableAccounts = ui.runnableAccounts.toLong(),
            dualPlatformAccounts = ui.dualPlatformAccounts.toLong(),
            canRun = ui.canRun,
            summary = ui.summary,
            pointsBlockedAccounts = blocked.count { phone ->
                accounts.any { it.phone == phone && (it.hasToken() || it.hasAppToken()) }
            }.toLong()
        )
    }

    /**
     * 用 /acc/score/acc-score 探测积分档案（与任务服务实际读取的接口一致）。
     * 只有服务端明确返回“不存在积分”才判为未开通；网络失败/登录失效/其它错误不阻断任务，
     * 避免一次超时把可用账号全禁掉。
     */
    private suspend fun probePointsBlockedPhones(): Set<String> {
        val blocked = mutableSetOf<String>()
        for (account in AccountStore.list(context)) {
            val useApp = !account.hasToken()
            val token = if (useApp) account.appToken else account.token
            if (token.isBlank()) continue
            val (json, _) = awaitJson { IlifeApi.accountScoreWithToken(token, useApp, it) }
            if (json == null) continue
            val code = json.optInt("code", -999)
            if (code == 0) continue
            if (code == 1 && json.optString("msg").contains("不存在积分")) {
                blocked += account.phone
            }
        }
        return blocked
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
    TaskRunTimeline.observe(state.logs)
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
