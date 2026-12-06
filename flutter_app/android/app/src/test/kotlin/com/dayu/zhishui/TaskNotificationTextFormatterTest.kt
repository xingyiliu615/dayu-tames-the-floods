package com.dayu.zhishui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TaskNotificationTextFormatterTest {
    @Test fun runningWithoutVerifiedCreditDoesNotClaimZeroEarned() {
        val content = TaskNotificationTextFormatter.format(TaskRunState(running = true))
        assertEquals("积分任务运行中", content.title)
        assertEquals("正在准备任务", content.text)
        assertEquals("任务中", content.shortCriticalText)
    }

    @Test fun partialRunWithoutVerifiedCreditDoesNotClaimZeroEarned() {
        assertEquals("暂未确认有积分增加",
            TaskNotificationTextFormatter.format(TaskRunState(result = TaskRunResult.PARTIAL)).text)
    }

    @Test
    fun formatsSingleLaneWithCurrentTaskButNoAccountIndex() {
        val state = TaskRunState(
            running = true,
            totalGained = 15,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 1,
                    accountIndex = 1,
                    accountCount = 2,
                    accountLabel = "测试账号",
                    currentTask = "[APP] 每日浏览（2/3）",
                    phase = TaskLanePhase.RUNNING_MISSION,
                    gained = 15
                )
            )
        )

        assertEquals(
            TaskNotificationText(
                title = "积分任务 · 本次 +15 分",
                text = "[APP] 每日浏览（2/3）",
                shortCriticalText = "+15分",
                publicTitle = "积分任务进行中",
                publicText = "积分任务正在后台运行，详情请打开应用"
            ),
            TaskNotificationTextFormatter.format(state)
        )
    }

    @Test
    fun runningWithDailyProgressUsesPointsAndItemRound() {
        val state = TaskRunState(
            running = true,
            totalGained = 5,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 1,
                    accountCount = 1,
                    accountLabel = "测试账号",
                    currentTask = "看视频",
                    phase = TaskLanePhase.RUNNING_MISSION
                )
            )
        )
        val progress = TaskNotificationProgress(
            completedItems = 3,
            totalItems = 10,
            dailyTotalPoints = 25,
            dailyEarnedPoints = 10,
            currentRound = 2,
            currentTotal = 3
        )

        val content = TaskNotificationTextFormatter.format(state, progress)
        assertEquals("积分任务 · 今日已增 10 分", content.title)
        assertEquals("看视频 2/3 · 今日进度 10/25", content.text)
        assertEquals("+10分", content.shortCriticalText)
    }

    @Test
    fun todayGainIncludesPointsClaimedBeforeThisRun() {
        // 用户场景：更新前已领 5 分，本次再核验 +5；收起与展开都应显示今日共 10 分。
        val state = TaskRunState(
            running = true,
            totalGained = 5,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 1,
                    accountCount = 1,
                    accountLabel = "测试账号",
                    currentTask = "看视频",
                    phase = TaskLanePhase.RUNNING_MISSION
                )
            )
        )
        val progress = TaskNotificationProgress(
            dailyTotalPoints = 205,
            dailyEarnedPoints = 10
        )

        val content = TaskNotificationTextFormatter.format(state, progress)
        assertEquals("积分任务 · 今日已增 10 分", content.title)
        assertEquals("+10分", content.shortCriticalText)
        assertEquals("看视频 · 今日进度 10/205", content.text)
    }

    @Test
    fun collapsedChipAndExpandedTitleUseTheSameConfirmedGain() {
        val state = TaskRunState(
            running = true,
            totalGained = 7,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 1,
                    accountCount = 1,
                    accountLabel = "测试账号",
                    currentTask = "看视频",
                    phase = TaskLanePhase.RUNNING_MISSION
                )
            )
        )

        val content = TaskNotificationTextFormatter.format(
            state,
            TaskNotificationProgress(totalItems = 10, completedItems = 4)
        )
        assertEquals("积分任务 · 本次 +7 分", content.title)
        assertEquals("+7分", content.shortCriticalText)
    }

    @Test
    fun formatsTwoConcurrentLanesWithoutLosingPrimaryTask() {
        val state = TaskRunState(
            running = true,
            totalGained = 10,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 2,
                    accountCount = 1,
                    accountLabel = "账号甲",
                    currentTask = "每日签到",
                    phase = TaskLanePhase.SIGNING_IN
                ),
                TaskLaneState(
                    laneId = 2,
                    laneCount = 2,
                    accountCount = 1,
                    accountLabel = "账号乙",
                    currentTask = "[支付宝] 浏览商品",
                    phase = TaskLanePhase.RUNNING_MISSION
                )
            )
        )

        val content = TaskNotificationTextFormatter.format(state)
        assertEquals("每日签到 · 另有 1 个账号", content.text)
        assertEquals("+10分", content.shortCriticalText)
    }

    @Test
    fun formatsCompletedTotal() {
        val state = TaskRunReducer.finish(
            TaskRunState(running = true, totalGained = 35)
        )

        assertEquals(
            TaskNotificationText(
                title = "今日任务已完成",
                text = "本次已确认增加 35 分",
                shortCriticalText = "已完成",
                publicTitle = "今日任务已完成",
                publicText = "详情请打开应用查看"
            ),
            TaskNotificationTextFormatter.format(state)
        )
    }

    @Test
    fun formatsCompletedDailyQuota() {
        val state = TaskRunReducer.finish(
            TaskRunState(running = true, totalGained = 5)
        )
        val progress = TaskNotificationProgress(
            dailyTotalPoints = 25,
            dailyEarnedPoints = 25,
            dailyComplete = true
        )

        val content = TaskNotificationTextFormatter.format(state, progress)
        assertEquals("今日积分已领取完成", content.title)
        assertEquals("今日 25/25 分 · 本次 +5", content.text)
        assertEquals("已完成", content.shortCriticalText)
    }

    @Test
    fun formatsPartialCompletionWithoutClaimingFullSuccess() {
        val state = TaskRunReducer.finish(
            TaskRunState(running = true, totalGained = 20),
            partial = true
        )

        assertEquals(
            TaskNotificationText(
                title = "今日任务已结束 · 部分未完成",
                text = "本次 +20 分",
                shortCriticalText = "部分完成",
                publicTitle = "今日任务已结束",
                publicText = "详情请打开应用查看"
            ),
            TaskNotificationTextFormatter.format(state)
        )
    }

    @Test
    fun formatsFailureWithActionableReason() {
        val state = TaskRunReducer.fail(
            TaskRunState(totalGained = 5),
            "上一次任务请求仍在收尾，请约半分钟后重试。"
        )

        assertEquals(
            TaskNotificationText(
                title = "今日任务运行失败",
                text = "上一次任务请求仍在收尾，请约半分钟后重试。",
                shortCriticalText = "失败",
                publicTitle = "今日任务运行失败",
                publicText = "详情请打开应用查看"
            ),
            TaskNotificationTextFormatter.format(state)
        )
    }

    @Test
    fun masksFullPhoneNumberInAccountLabel() {
        assertEquals("138****0000", TaskNotificationTextFormatter.maskSensitiveLabel("13800000000"))
    }

    @Test
    fun runningShortCriticalTextFitsStatusChip() {
        val state = TaskRunState(
            running = true,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 1,
                    accountIndex = 2,
                    accountCount = 12,
                    accountLabel = "账号",
                    currentTask = "任务",
                    phase = TaskLanePhase.RUNNING_MISSION
                )
            )
        )

        val content = TaskNotificationTextFormatter.format(
            state,
            TaskNotificationProgress(dailyTotalPoints = 30, dailyEarnedPoints = 12)
        )
        assertTrue(content.shortCriticalText.length <= 6)
        assertEquals("+12分", content.shortCriticalText)
    }

    @Test
    fun publicTextNeverContainsAccountOrPhone() {
        val state = TaskRunState(
            running = true,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 1,
                    accountIndex = 1,
                    accountCount = 1,
                    accountLabel = "13800000000",
                    currentTask = "每日签到",
                    phase = TaskLanePhase.SIGNING_IN
                )
            )
        )

        val content = TaskNotificationTextFormatter.format(state)
        assertFalse(content.publicText.contains("13800000000"))
        assertFalse(content.publicText.contains("138****0000"))
    }
}
