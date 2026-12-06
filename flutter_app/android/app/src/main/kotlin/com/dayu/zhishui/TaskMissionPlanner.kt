package com.dayu.zhishui

import org.json.JSONArray
import org.json.JSONObject

enum class TaskPlatform { MAIN, APP }

data class PlannedMission(
    val refId: String,
    val name: String,
    val score: Int,
    val limit: Int,
    val platform: TaskPlatform
)

data class MissionWorkItem(
    val refId: String,
    val name: String,
    val score: Int,
    val round: Int,
    val total: Int,
    val platform: TaskPlatform
)

data class TaskScoreProgress(val completed: Map<String, Int>, val totalScore: Int?)

/** 今日可领取积分与完成度；[totalPoints] 由任务列表的 score×limit + 当日签到分计算。 */
data class TaskDailyPoints(
    val totalPoints: Int,
    val earnedPoints: Int,
    val totalItems: Int,
    val earnedItems: Int,
    val signedIn: Boolean,
    val signInPoints: Int
) {
    val remainingPoints: Int get() = (totalPoints - earnedPoints).coerceAtLeast(0)
    val remainingItems: Int get() = (totalItems - earnedItems).coerceAtLeast(0)
    val complete: Boolean get() = remainingPoints <= 0 && remainingItems <= 0
}

class TaskPointsTracker(private val before: Int?) {
    var total: Int = 0
        private set

    /** 最近一次服务端累计积分；用于通知展示“积分总数”，不参与增量计算。 */
    var latestTotal: Int? = before
        private set

    fun record(after: Int?): Int? {
        val increase = TaskMissionPlanner.verifiedIncrease(before, after) ?: return null
        if (after != null) latestTotal = after
        if (increase < total) return null
        val added = increase - total
        total = increase
        return added
    }
}

object TaskMissionPlanner {
    fun progress(data: JSONObject): TaskScoreProgress {
        val score = requireNotNull(data.optJSONObject("accScoreRsp")) { "缺少账户积分进度" }
        val limits = if (!score.has("limits") || score.isNull("limits")) JSONArray()
            else requireNotNull(score.optJSONArray("limits")) { "任务次数格式错误" }
        val completed = buildMap {
            for (index in 0 until limits.length()) {
                val limit = requireNotNull(limits.optJSONObject(index)) { "任务次数条目格式错误" }
                val refId = limit.optString("refId")
                require(refId.isNotBlank()) { "任务次数缺少 refId" }
                val count = requireNotNull(limit.opt("limit")?.toString()?.toIntOrNull()) { "任务次数缺失" }
                require(count >= -1) { "任务次数无效" }
                put(refId, if (count == -1) Int.MAX_VALUE else count)
            }
        }
        return TaskScoreProgress(completed, score.opt("totalScore")?.toString()?.toIntOrNull()?.takeIf { it >= 0 })
    }

    /**
     * 读取服务端 acc-score 的已完成次数。
     *
     * P15 修复：mission-lst 内嵌的 `accScoreRsp.limits` 在部分账号上是任务上限（不是已完成
     * 次数），旧服务直接拿它当 doneCount，导致 buildWork 为空：签到 +5 分后立刻“全部完成”。
     * 独立 acc-score 接口返回的 limits 才是已完成次数（任务页 `TaskDailyInspector` 也用它）。
     *
     * [scoreData] 为 null/格式异常时返回 null，由调用方回退到 mission-lst 内嵌进度，
     * 保证网络短暂失败不会把全部任务当成已完成。
     */
    fun completedFromScore(scoreData: JSONObject?): Map<String, Int>? {
        if (scoreData == null) return null
        return try {
            progress(JSONObject().put("accScoreRsp", scoreData)).completed
        } catch (_: IllegalArgumentException) {
            null
        }
    }

    /**
     * 服务端 acc-score 进度优先；不可用时回退到 mission-lst 内嵌进度。
     * 只做进度来源选择，不改变任务执行/积分核验顺序。
     */
    fun resolveCompleted(missionData: JSONObject?, scoreData: JSONObject?): Map<String, Int> =
        completedFromScore(scoreData) ?: missionData?.let(TaskMissionPlanner::progress)?.completed.orEmpty()

    fun verifiedIncrease(before: Int?, after: Int?): Int? =
        if (before == null || after == null || after < before) null else after - before

    fun merge(mainMissions: JSONArray?, appMissions: JSONArray?): List<PlannedMission> {
        val out = mutableListOf<PlannedMission>()
        val seen = mutableSetOf<String>()

        fun addAll(arr: JSONArray?, platform: TaskPlatform) {
            if (arr == null) return
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val refId = obj.optString("refId", "")
                if (refId.isBlank() || !seen.add(refId)) continue
                out += PlannedMission(
                    refId = refId,
                    name = obj.optString("name", obj.optString("title", "任务")),
                    score = obj.optInt("score", 0),
                    limit = obj.optInt("limit", 0),
                    platform = platform
                )
            }
        }

        addAll(mainMissions, TaskPlatform.MAIN)
        addAll(appMissions, TaskPlatform.APP)
        return out
    }

    fun buildWork(missions: List<PlannedMission>, doneCount: Map<String, Int>, maxItems: Int = MAX_WORK_ITEMS): List<MissionWorkItem> {
        val out = mutableListOf<MissionWorkItem>()
        for (mission in missions) {
            if (!isExecutable(mission)) continue
            val remaining = (mission.limit - (doneCount[mission.refId] ?: 0)).coerceAtLeast(0)
            if (remaining <= 0) continue
            for (round in 1..remaining) {
                out += MissionWorkItem(
                    refId = mission.refId,
                    name = mission.name,
                    score = mission.score,
                    round = round,
                    total = remaining,
                    platform = mission.platform
                )
                if (out.size >= maxItems) return out
            }
        }
        return out
    }

    /** 可执行任务：与 [buildWork] 的过滤条件一致，供每日总分计算复用。 */
    fun isExecutable(mission: PlannedMission): Boolean =
        mission.refId.isNotBlank() &&
            mission.score > 0 &&
            mission.limit > 0 &&
            !shouldSkip(mission.name)

    /**
     * 今日可领取总分与已领取分。
     *
     * 服务端没有可验证的“每日固定上限”字段，因此用任务目录的 score×limit 加上
     * 当日签到分作为分母；[doneCounts] 按平台区分（同一 refId 在两个平台各自计数）。
     * 只统计实际可执行的任务（与 buildWork 一致），不把免费权益/借贷类算进去。
     */
    fun dailyPoints(
        data: JSONObject?,
        missions: List<PlannedMission>,
        doneCounts: Map<TaskPlatform, Map<String, Int>>
    ): TaskDailyPoints {
        var totalPoints = 0
        var earnedPoints = 0
        var totalItems = 0
        var earnedItems = 0
        for (mission in missions) {
            if (!isExecutable(mission)) continue
            val limit = mission.limit.coerceAtMost(MAX_DAILY_ITEMS)
            val used = (doneCounts[mission.platform]?.get(mission.refId) ?: 0).coerceIn(0, limit)
            totalPoints += mission.score * limit
            earnedPoints += mission.score * used
            totalItems += limit
            earnedItems += used
        }
        val signIn = dailySignInPoints(data)
        return TaskDailyPoints(
            totalPoints = totalPoints + signIn.total,
            earnedPoints = earnedPoints + signIn.earned,
            totalItems = totalItems,
            earnedItems = earnedItems,
            signedIn = signIn.signedIn,
            signInPoints = signIn.earned
        )
    }

    /**
     * 签到分：未签到时“今日可领”含基础分与今日可触发的连签奖励；
     * 已签到时只把今天实际触发的基础分与新增连签奖励计入已领取。
     */
    private data class SignInPoints(val total: Int, val earned: Int, val signedIn: Boolean)

    private fun dailySignInPoints(data: JSONObject?): SignInPoints {
        val dailyRsp = data?.optJSONObject("dailyRSP") ?: return SignInPoints(0, 0, false)
        val adId = dailyRsp.optString("adId", "").trim()
        if (adId.isEmpty()) return SignInPoints(0, 0, false)
        val baseScore = dailyRsp.optInt("score", 5).coerceAtLeast(0)
        val rules = parseSignInRules(dailyRsp)
        val weekMask = data.optJSONObject("accScoreRsp")
            ?.optJSONObject("daily")
            ?.optInt("week", 0) ?: 0
        val weekDay = currentWeekDay()
        val plan = DailySignInPlanner.plan(
            weekMask = weekMask,
            weekDay = weekDay,
            adId = adId,
            score = baseScore,
            rules = rules
        )
        if (!plan.alreadySigned) {
            return SignInPoints(plan.totalScore, 0, false)
        }
        val normalized = weekMask and VALID_WEEK_MASK
        val todayBit = 1 shl (weekDay - 1)
        val beforeToday = normalized and todayBit.inv()
        val bonusToday = rules.filter { rule ->
            val mask = rule.weekMask
            mask > 0 && mask and VALID_WEEK_MASK == mask && rule.score > 0 &&
                normalized and mask == mask && beforeToday and mask != mask
        }.sumOf { it.score }
        val earned = baseScore + bonusToday
        return SignInPoints(earned, earned, true)
    }

    private fun parseSignInRules(dailyRsp: JSONObject): List<DailySignInRule> {
        val config = dailyRsp.optJSONArray("config") ?: return emptyList()
        return buildList {
            for (index in 0 until config.length()) {
                val rule = config.optJSONObject(index) ?: continue
                add(
                    DailySignInRule(
                        weekMask = rule.optInt("rule", 0),
                        score = rule.optInt("score", 0),
                        description = rule.optString("msg", "")
                    )
                )
            }
        }
    }

    private fun currentWeekDay(): Int {
        val calendarDay = java.util.Calendar.getInstance().get(java.util.Calendar.DAY_OF_WEEK)
        return if (calendarDay == java.util.Calendar.SUNDAY) 7 else calendarDay - 1
    }

    private const val MAX_DAILY_ITEMS = 240
    private const val VALID_WEEK_MASK = 0b1111111

    /**
     * 单轮安全上限：120 项 × 最少 30 秒间隔 ≈ 1 小时，覆盖 205 分截图场景（约 41 项）；
     * 不采用 500，避免给用户“可以跑 500 次”的误导。防止异常响应无限循环。
     */
    const val MAX_WORK_ITEMS = 120

    private fun shouldSkip(name: String): Boolean = listOf("免费权益", "借贷", "贷款").any { name.contains(it) }
}
