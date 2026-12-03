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
        assertTrue(content.text.contains(WaterNotificationTextFormatter.AMOUNT_PENDING))
        assertTrue(content.text.contains(WaterNotificationTextFormatter.ESTIMATE_PENDING))
        assertEquals("接水中", content.shortCriticalText)
    }

    @Test
    fun hidesEstimateWhenUserDisabledIt() {
        val content = WaterNotificationTextFormatter.format(
            WaterNotificationStage.RUNNING,
            "客厅饮水机",
            estimateVisible = false
        )

        assertEquals(WaterNotificationTextFormatter.AMOUNT_PENDING, content.text)
        assertFalse(content.text.contains("预估水量"))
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
    fun queryingKeepsAmountPending() {
        val content = WaterNotificationTextFormatter.format(
            WaterNotificationStage.QUERYING,
            "客厅饮水机",
            estimateVisible = true
        )

        assertEquals("正在查询本次消费", content.title)
        assertTrue(content.text.contains(WaterNotificationTextFormatter.AMOUNT_PENDING))
    }
}
