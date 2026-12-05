package com.dayu.zhishui

import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import org.json.JSONObject
import kotlin.coroutines.resume

/** 一个账号的今日积分检查结果；[daily] 为 null 表示网络/响应不可信，不能据此拦截。 */
data class TaskAccountInspection(
    val account: Account,
    val daily: TaskDailyPoints?,
    val blocked: Boolean,
    val known: Boolean
)

/**
 * 读取账号的 mission-lst + acc-score，计算今日积分完成度。
 *
 * 任务页（bridge）与自动任务入口共用这段只读检查，避免两套判断漂移。
 * 所有请求并行、单请求 6 秒超时；任何失败只把账号标为“未知”，不误拦截。
 */
object TaskDailyInspector {
    suspend fun inspect(accounts: List<Account>): List<TaskAccountInspection> = coroutineScope {
        accounts.map { account -> async { inspectAccount(account) } }.awaitAll()
    }

    private data class PlatformTaskData(
        val useApp: Boolean,
        val missionJson: JSONObject?,
        val scoreJson: JSONObject?
    ) {
        val missionData: JSONObject?
            get() = missionJson?.takeIf { it.optInt("code", -1) == 0 }?.optJSONObject("data")

        val scoreData: JSONObject?
            get() = scoreJson?.takeIf { it.optInt("code", -1) == 0 }?.optJSONObject("data")

        val blocked: Boolean
            get() = scoreJson?.optInt("code", -1) == 1 &&
                scoreJson.optString("msg").contains("不存在积分")

        val known: Boolean
            get() = missionData != null && scoreData != null
    }

    private suspend fun inspectAccount(account: Account): TaskAccountInspection {
        val platforms = buildList {
            if (account.hasToken()) add(false)
            if (account.hasAppToken()) add(true)
        }
        if (platforms.isEmpty()) {
            return TaskAccountInspection(account, daily = null, blocked = false, known = false)
        }
        val loaded = coroutineScope {
            platforms.map { useApp -> async { loadPlatform(account, useApp) } }.awaitAll()
        }
        val main = loaded.firstOrNull { !it.useApp }
        val app = loaded.firstOrNull { it.useApp }
        val missions = TaskMissionPlanner.merge(
            main?.missionData?.optJSONArray("missions"),
            app?.missionData?.optJSONArray("missions")
        )
        val mainCounts = countsOf(main?.scoreData)
        val appCounts = countsOf(app?.scoreData)
        val signInSource = main?.missionData ?: app?.missionData
        val weekSource = main?.scoreData ?: app?.scoreData
        val data = JSONObject()
        signInSource?.optJSONObject("dailyRSP")?.let { data.put("dailyRSP", it) }
        weekSource?.optJSONObject("daily")?.let {
            data.put("accScoreRsp", JSONObject().put("daily", it))
        }
        val known = loaded.all { it.known } && signInSource != null
        val daily = if (known) {
            TaskMissionPlanner.dailyPoints(
                data = data,
                missions = missions,
                doneCounts = mapOf(
                    TaskPlatform.MAIN to mainCounts,
                    TaskPlatform.APP to appCounts
                )
            )
        } else {
            null
        }
        return TaskAccountInspection(
            account = account,
            daily = daily,
            blocked = loaded.any { it.blocked },
            known = known
        )
    }

    private suspend fun loadPlatform(account: Account, useApp: Boolean): PlatformTaskData {
        val token = if (useApp) account.appToken else account.token
        if (token.isNullOrBlank()) return PlatformTaskData(useApp, null, null)
        return coroutineScope {
            val mission = async { awaitJson { IlifeApi.missionLstWithToken(token, useApp, it) } }
            val score = async { awaitJson { IlifeApi.accountScoreWithToken(token, useApp, it) } }
            PlatformTaskData(useApp, mission.await(), score.await())
        }
    }

    private suspend fun awaitJson(call: (IlifeApi.JsonCallback) -> Unit): JSONObject? =
        withTimeoutOrNull(6_000L) {
            suspendCancellableCoroutine { cont ->
                call(IlifeApi.JsonCallback { json, _ ->
                    if (cont.isActive) cont.resume(json)
                })
            }
        }

    private fun countsOf(scoreData: JSONObject?): Map<String, Int> {
        if (scoreData == null) return emptyMap()
        return try {
            TaskMissionPlanner.progress(JSONObject().put("accScoreRsp", scoreData)).completed
        } catch (_: IllegalArgumentException) {
            emptyMap()
        }
    }
}
