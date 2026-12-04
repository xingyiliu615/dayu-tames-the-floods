// moved from src/main/kotlin/com/dayu/zhishui/ui/TaskUiState.kt（BOUNDARY 纯逻辑，逐字复制，仅改包名）
package com.dayu.zhishui.bridge

import com.dayu.zhishui.Account
import com.dayu.zhishui.TaskLaneState
import com.dayu.zhishui.TaskRunResult
import com.dayu.zhishui.ui.TaskLogFormatter

data class TaskUiState(
    val totalAccounts: Int,
    val runnableAccounts: Int,
    val dualPlatformAccounts: Int,
    val running: Boolean,
    val totalGainedText: String,
    val canRun: Boolean,
    val summary: String,
    val logs: List<String>,
    val hasFailures: Boolean,
    val lanes: List<TaskLaneState> = emptyList(),
    val result: TaskRunResult = TaskRunResult.NONE,
    val accountLabels: Map<String, String> = emptyMap()
)

object TaskUiStateFactory {
    fun from(
        accounts: List<Account>,
        running: Boolean,
        totalGained: Int,
        logs: List<String>,
        lanes: List<TaskLaneState> = emptyList(),
        result: TaskRunResult = TaskRunResult.NONE,
        /** null 表示未探测/无法确认，不因此禁用任务；非 null 时这些手机号会被跳过。 */
        pointsBlockedPhones: Set<String>? = null
    ): TaskUiState {
        val withToken = accounts.filter { it.hasToken() || it.hasAppToken() }
        val blockedAccountList = withToken.filter { pointsBlockedPhones?.contains(it.phone) == true }
        val enabled = withToken.filterNot { pointsBlockedPhones?.contains(it.phone) == true }
        val blocked = blockedAccountList.size
        val runnable = enabled.size
        val dual = enabled.count { it.hasToken() && it.hasAppToken() }
        return TaskUiState(
            totalAccounts = accounts.size,
            runnableAccounts = runnable,
            dualPlatformAccounts = dual,
            running = running,
            totalGainedText = totalGained.toString(),
            canRun = !running && runnable > 0,
            summary = when {
                accounts.isEmpty() -> "请先添加账户"
                // F1 展示文案：原为「请完成用水登录或积分登录」，登录已统一，仅改文案，判断不变。
                withToken.isEmpty() -> "请先完成登录"
                blocked > 0 && runnable == 0 -> "$blocked 个账号未开通积分，当前不可运行"
                blocked > 0 -> "$runnable 个账号可运行（$blocked 个未开通积分）"
                else -> "$runnable 个账号可运行"
            },
            logs = logs,
            hasFailures = logs.any(TaskLogFormatter::isFailure),
            lanes = lanes,
            result = result,
            accountLabels = accounts.associate { it.phone to it.toString() }
        )
    }
}
