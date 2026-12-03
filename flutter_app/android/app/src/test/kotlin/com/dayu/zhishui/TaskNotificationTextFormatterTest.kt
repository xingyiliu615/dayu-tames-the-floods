package com.dayu.zhishui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TaskNotificationTextFormatterTest {
    @Test fun runningWithoutVerifiedCreditDoesNotClaimZeroEarned() {
        val content = TaskNotificationTextFormatter.format(TaskRunState(running = true))
        assertEquals("今日任务运行中", content.title)
        assertEquals("正在收尾", content.text)
        assertEquals("任务中", content.shortCriticalText)
    }

    @Test fun partialRunWithoutVerifiedCreditDoesNotClaimZeroEarned() {
        assertEquals("暂未确认有积分增加，可在运行记录中查看详情",
            TaskNotificationTextFormatter.format(TaskRunState(result = TaskRunResult.PARTIAL)).text)
    }

    @Test
    fun formatsSingleLaneWithCurrentAccountAndTask() {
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
                title = "今日任务运行中 · 已确认 +15 分",
                text = "第 1/2 个账号 · 测试账号 · [APP] 每日浏览（2/3）",
                shortCriticalText = "1/2",
                publicTitle = "今日任务运行中",
                publicText = "积分任务正在后台运行，详情请打开应用"
            ),
            TaskNotificationTextFormatter.format(state)
        )
    }

    @Test
    fun formatsTwoConcurrentLanesWithoutLosingEitherCurrentTask() {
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
        assertEquals(
            "通道 1/2 · 第 1/1 个账号 · 账号甲 · 每日签到；账号乙 · [支付宝] 浏览商品",
            content.text
        )
        assertEquals("1/2", content.shortCriticalText)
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
    fun formatsPartialCompletionWithoutClaimingFullSuccess() {
        val state = TaskRunReducer.finish(
            TaskRunState(running = true, totalGained = 20),
            partial = true
        )

        assertEquals(
            TaskNotificationText(
                title = "今日任务已结束 · 部分未完成",
                text = "本次已确认增加 20 分，可在运行记录中查看详情",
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

        val text = TaskNotificationTextFormatter.format(state).text
        assertTrue(text.contains("138****0000"))
        assertFalse(text.contains("13800000000"))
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

        val content = TaskNotificationTextFormatter.format(state)
        assertTrue(content.shortCriticalText.length <= 6)
        assertEquals("2/12", content.shortCriticalText)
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
