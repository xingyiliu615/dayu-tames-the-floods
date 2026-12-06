package com.dayu.zhishui

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TaskMissionPlannerTest {
    @Test
    fun `合并双平台任务时保留任务来源 token`() {
        val main = JSONArray()
            .put(JSONObject().put("refId", "A").put("name", "支付宝任务").put("score", 10).put("limit", 1))
        val app = JSONArray()
            .put(JSONObject().put("refId", "B").put("name", "App任务").put("score", 20).put("limit", 1))

        val merged = TaskMissionPlanner.merge(main, app)

        assertEquals(2, merged.size)
        assertEquals(TaskPlatform.MAIN, merged[0].platform)
        assertEquals(TaskPlatform.APP, merged[1].platform)
    }

    @Test
    fun `生成可执行任务时过滤无积分借贷和已完成任务`() {
        val missions = listOf(
            PlannedMission("A", "观看广告", 10, 2, TaskPlatform.MAIN),
            PlannedMission("B", "免费权益领取", 20, 1, TaskPlatform.MAIN),
            PlannedMission("C", "无积分", 0, 1, TaskPlatform.APP),
            PlannedMission("D", "已完成", 30, 1, TaskPlatform.APP)
        )

        val work = TaskMissionPlanner.buildWork(missions, mapOf("A" to 1, "D" to 1))

        assertEquals(1, work.size)
        assertEquals("A", work[0].refId)
        assertEquals(1, work[0].total)
        assertEquals(TaskPlatform.MAIN, work[0].platform)
    }

    @Test
    fun `任务数量过多时限制本轮最多一百二十次`() {
        val missions = listOf(
            PlannedMission("A", "广告", 1, 50, TaskPlatform.MAIN),
            PlannedMission("B", "视频", 1, 900, TaskPlatform.APP)
        )

        val work = TaskMissionPlanner.buildWork(missions, emptyMap())

        assertEquals(TaskMissionPlanner.MAX_WORK_ITEMS, work.size)
    }

    @Test
    fun `acc-score 的已完成次数优先于 mission-lst 内嵌 limits`() {
        // 真实账号上 mission-lst 内嵌 limits 可能是任务上限（5），独立 acc-score 才是已完成次数（1）。
        val missionData = JSONObject().put(
            "accScoreRsp",
            JSONObject().put("totalScore", 100).put(
                "limits",
                JSONArray().put(JSONObject().put("refId", "a").put("limit", 5))
            )
        )
        val scoreData = JSONObject().put("totalScore", 105).put(
            "limits",
            JSONArray().put(JSONObject().put("refId", "a").put("limit", 1))
        )

        val completed = TaskMissionPlanner.resolveCompleted(missionData, scoreData)
        val missions = TaskMissionPlanner.merge(
            JSONArray().put(
                JSONObject().put("refId", "a").put("name", "广告").put("score", 5).put("limit", 5)
            ),
            null
        )
        val work = TaskMissionPlanner.buildWork(missions, completed)

        assertEquals(1, completed["a"])
        assertEquals(4, work.size)
    }

    @Test
    fun `acc-score 不可用时回退 mission-lst 内嵌进度`() {
        val missionData = JSONObject().put(
            "accScoreRsp",
            JSONObject().put("totalScore", 100).put(
                "limits",
                JSONArray().put(JSONObject().put("refId", "a").put("limit", 2))
            )
        )

        val completed = TaskMissionPlanner.resolveCompleted(missionData, null)

        assertEquals(2, completed["a"])
    }
    @Test
    fun serverLimitsTakePrecedenceOverMissionCntAndHandleCompletedSentinel() {
        val missions = TaskMissionPlanner.merge(JSONArray().put(JSONObject().put("refId", "a")
            .put("name", "广告").put("score", 10).put("limit", 5).put("cnt", 0)), null)
        for (count in listOf(5, -1)) {
            val data = JSONObject().put("accScoreRsp", JSONObject().put("totalScore", "100")
                .put("limits", JSONArray().put(JSONObject().put("refId", "a").put("limit", count))))
            assertTrue(TaskMissionPlanner.buildWork(missions, TaskMissionPlanner.progress(data).completed).isEmpty())
        }
    }

    @Test
    fun absentLimitsMeanNoPreviousCompletionsAsInOfficialClient() {
        val progress = TaskMissionPlanner.progress(JSONObject().put("accScoreRsp", JSONObject().put("totalScore", "100")))
        assertEquals(emptyMap<String, Int>(), progress.completed)
        assertEquals(100, progress.totalScore)
    }

    @Test(expected = IllegalArgumentException::class)
    fun malformedLimitsDoNotBecomeZeroCompletions() {
        TaskMissionPlanner.progress(JSONObject().put("accScoreRsp", JSONObject().put("limits", "invalid")))
    }

    @Test
    fun onlyVerifiedCumulativeIncreaseCountsAsPoints() {
        assertEquals(0, TaskMissionPlanner.verifiedIncrease(100, 100))
        assertEquals(15, TaskMissionPlanner.verifiedIncrease(100, 115))
        assertEquals(null, TaskMissionPlanner.verifiedIncrease(100, null))
        assertEquals(null, TaskMissionPlanner.verifiedIncrease(100, 99))
    }

    @Test
    fun `今日总分由任务上限与签到分组成`() {
        val todayBit = todaySignInBit()
        val missions = listOf(
            PlannedMission("A", "广告", 5, 2, TaskPlatform.MAIN),
            PlannedMission("B", "App任务", 10, 1, TaskPlatform.APP),
            PlannedMission("C", "免费权益", 99, 1, TaskPlatform.MAIN)
        )
        val data = JSONObject()
            .put("dailyRSP", JSONObject().put("adId", "DAILY_CHECK_IN").put("score", 5))
            .put("accScoreRsp", JSONObject().put("daily", JSONObject().put("week", 0)))
        val daily = TaskMissionPlanner.dailyPoints(
            data,
            missions,
            mapOf(
                TaskPlatform.MAIN to mapOf("A" to 1),
                TaskPlatform.APP to emptyMap()
            )
        )

        assertEquals(25, daily.totalPoints)
        assertEquals(5, daily.earnedPoints)
        assertEquals(3, daily.totalItems)
        assertEquals(1, daily.earnedItems)
        assertEquals(20, daily.remainingPoints)
        assertTrue(!daily.complete)
        assertTrue(!daily.signedIn)

        // 今天已签到：签到分计入已领取，总分不变。
        val signedData = JSONObject()
            .put("dailyRSP", JSONObject().put("adId", "DAILY_CHECK_IN").put("score", 5))
            .put("accScoreRsp", JSONObject().put("daily", JSONObject().put("week", todayBit)))
        val signed = TaskMissionPlanner.dailyPoints(
            signedData,
            missions,
            mapOf(
                TaskPlatform.MAIN to mapOf("A" to 2),
                TaskPlatform.APP to mapOf("B" to 1)
            )
        )
        assertEquals(25, signed.totalPoints)
        assertEquals(25, signed.earnedPoints)
        assertEquals(0, signed.remainingPoints)
        assertTrue(signed.complete)
        assertTrue(signed.signedIn)
        assertEquals(5, signed.signInPoints)
    }

    @Test
    fun `今日无任务且签到已完成时视为已领取完成`() {
        val daily = TaskMissionPlanner.dailyPoints(
            JSONObject()
                .put("dailyRSP", JSONObject().put("adId", "DAILY_CHECK_IN").put("score", 5))
                .put("accScoreRsp", JSONObject().put("daily", JSONObject().put("week", todaySignInBit()))),
            emptyList(),
            emptyMap()
        )
        assertEquals(5, daily.totalPoints)
        assertEquals(5, daily.earnedPoints)
        assertTrue(daily.complete)
    }

    private fun todaySignInBit(): Int {
        val day = java.util.Calendar.getInstance().get(java.util.Calendar.DAY_OF_WEEK)
        val weekDay = if (day == java.util.Calendar.SUNDAY) 7 else day - 1
        return 1 shl (weekDay - 1)
    }

}
