package com.dayu.zhishui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WaterNotificationTextFormatterTest {
    @Test
    fun runningShowsDeviceAndPendingAmount() {
        val content = WaterNotificationTextFormatter.format(
            WaterNotificationStage.RUNNING,
            "客厅饮水机",
            estimateVisible = true
        )

        assertEquals("接水中 · 客厅饮水机", content.title)
        assertEquals(WaterNotificationTextFormatter.AMOUNT_PENDING, content.text)
        assertEquals("接水中", content.shortCriticalText)
    }

    @Test
    fun runningDoesNotStackEstimateExplanation() {
        val content = WaterNotificationTextFormatter.format(
            WaterNotificationStage.RUNNING,
            "客厅饮水机",
            estimateVisible = true
        )

        assertFalse(content.text.contains("预估"))
        assertFalse(content.text.contains("待结算"))
    }

    @Test
    fun fallsBackWhenDeviceNameIsBlank() {
        val content = WaterNotificationTextFormatter.format(
            WaterNotificationStage.RUNNING,
            "   ",
            estimateVisible = true
        )

        assertTrue(content.title.contains("当前设备"))
    }

    @Test
    fun shortCriticalTextFitsStatusChipForEveryStage() {
        WaterNotificationStage.entries.forEach { stage ->
            val content = WaterNotificationTextFormatter.format(stage, "设备", true)
            assertTrue("$stage: ${content.shortCriticalText}", content.shortCriticalText.length <= 6)
        }
    }

    @Test
    fun publicVersionNeverContainsDeviceName() {
        WaterNotificationStage.entries.forEach { stage ->
            val content = WaterNotificationTextFormatter.format(stage, "客厅饮水机", true)
            assertFalse(content.publicTitle.contains("客厅饮水机"))
            assertFalse(content.publicText.contains("客厅饮水机"))
        }
    }

    @Test
    fun queryingMakesItClearTheDeviceHasStopped() {
        val content = WaterNotificationTextFormatter.format(
            WaterNotificationStage.QUERYING,
            "客厅饮水机",
            estimateVisible = true
        )

        assertEquals("设备已停止 · 结算中", content.title)
        assertEquals("正在获取本次花费", content.text)
        assertEquals("结算中", content.shortCriticalText)
    }

    @Test
    fun settledShowsFinalAmountInTitleAndChip() {
        val content = WaterNotificationTextFormatter.settled(
            WaterConsumption(
                spentScore = 0,
                occurredAt = 1_800_000_000_000L,
                paymentYuan = 0.16,
                historyKey = "bill:id:1"
            ),
            WaterEstimate()
        )

        assertEquals("接水完成", content.title)
        assertEquals("本次消费 ¥0.16 · 水量约 500 ml", content.text)
        assertEquals("¥0.16", content.shortCriticalText)
        assertEquals("接水已完成", content.publicTitle)
    }

    @Test
    fun settledZeroCostDoesNotPretendWaterWasProduced() {
        val content = WaterNotificationTextFormatter.settled(
            WaterConsumption(
                spentScore = 0,
                occurredAt = 1_800_000_000_000L,
                paymentYuan = 0.0,
                historyKey = "bill:id:zero"
            ),
            WaterEstimate()
        )

        assertEquals("设备使用已结束", content.title)
        assertEquals("本次未产生费用", content.text)
        assertEquals("已结束", content.shortCriticalText)
    }

    @Test
    fun settledHidesEstimateWhenUserDisabledIt() {
        val content = WaterNotificationTextFormatter.settled(
            WaterConsumption(
                spentScore = 0,
                occurredAt = 1_800_000_000_000L,
                paymentYuan = 0.16,
                historyKey = "bill:id:1"
            ),
            WaterEstimate(visible = false)
        )

        assertEquals("本次消费 ¥0.16", content.text)
    }

    @Test
    fun settledPointsOnlyShowsScoreCount() {
        val content = WaterNotificationTextFormatter.settled(
            WaterConsumption(
                spentScore = 160,
                occurredAt = 1_800_000_000_000L,
                historyKey = "score:id:1"
            ),
            WaterEstimate()
        )

        assertEquals("接水完成", content.title)
        assertEquals("本次消费 160 积分 · 水量约 500 ml", content.text)
        assertEquals("160分", content.shortCriticalText)
    }

    @Test
    fun settledMixedShowsScoreAndAmount() {
        val content = WaterNotificationTextFormatter.settled(
            WaterConsumption(
                spentScore = 200,
                occurredAt = 1_800_000_000_000L,
                paymentYuan = 0.30,
                historyKey = "bill:id:mixed"
            ),
            WaterEstimate(visible = false)
        )

        assertEquals("本次消费 200 积分 + ¥0.30", content.text)
        assertEquals("已结算", content.shortCriticalText)
    }
}
