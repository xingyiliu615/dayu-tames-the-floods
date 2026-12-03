package com.water.widget.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TaskRunTimelineTest {

    @Test
    fun firstLogs_useNow() {
        val times = alignTaskLogTimes(
            previousLines = emptyList(),
            previousTimes = emptyList(),
            newLines = listOf("开始运行全部账号", "正在处理：138****8000"),
            now = "10:00:00"
        )
        assertEquals(listOf("10:00:00", "10:00:00"), times)
    }

    @Test
    fun append_keepsPreviousTimes() {
        val times = alignTaskLogTimes(
            previousLines = listOf("开始运行全部账号", "正在处理：138****8000"),
            previousTimes = listOf("10:00:00", "10:00:02"),
            newLines = listOf("开始运行全部账号", "正在处理：138****8000", "每日签到: 今日已签到"),
            now = "10:00:05"
        )
        assertEquals(listOf("10:00:00", "10:00:02", "10:00:05"), times)
    }

    @Test
    fun inPlaceUpdate_onlyThatLineGetsNow() {
        val times = alignTaskLogTimes(
            previousLines = listOf("开始运行全部账号", "[138****8000] 签到成功 +5分"),
            previousTimes = listOf("10:00:00", "10:00:02"),
            newLines = listOf("开始运行全部账号", "[138****8000] 签到成功 +10分（5分 × 2）"),
            now = "10:00:30"
        )
        assertEquals(listOf("10:00:00", "10:00:30"), times)
    }

    @Test
    fun headDrop_keepsTailTimes() {
        val times = alignTaskLogTimes(
            previousLines = listOf("a", "b", "c"),
            previousTimes = listOf("10:00:00", "10:00:01", "10:00:02"),
            newLines = listOf("b", "c", "d"),
            now = "10:00:03"
        )
        assertEquals(listOf("10:00:01", "10:00:02", "10:00:03"), times)
    }

    @Test
    fun reset_shorterWithoutOverlap_usesNow() {
        val times = alignTaskLogTimes(
            previousLines = listOf("开始运行全部账号", "全部完成，已核验增加 8 分"),
            previousTimes = listOf("10:00:00", "10:05:00"),
            newLines = listOf("开始运行全部账号"),
            now = "11:00:00"
        )
        assertEquals(listOf("11:00:00"), times)
    }

    @Test
    fun sameLogsTwice_areIdempotent() {
        val lines = listOf("开始运行全部账号", "[138****8000] 本账号已核验增加 8 分")
        val first = alignTaskLogTimes(emptyList(), emptyList(), lines, "10:00:00")
        val second = alignTaskLogTimes(lines, first, lines, "10:00:30")
        assertEquals(first, second)
    }

    @Test
    fun record_readsVerifiedGainFromCoreLog() {
        val record = taskRunRecordOf(
            line = "[138****8000] 本账号已核验增加 8 分",
            time = "10:00:05"
        )
        assertEquals("138****8000", record.accountLabel)
        assertEquals("10:00:05", record.time)
        assertEquals("本账号已确认增加 8 分", record.text)
        assertTrue(record.verified)
        assertEquals(8L, record.gained)
        assertFalse(record.failure)
    }

    @Test
    fun record_verifiedDeltaFromCoreLog() {
        val record = taskRunRecordOf(
            line = "[138****8000] 已核验新增 5 分，执行期间累计增加 8 分（包含期间其他渠道入账）",
            time = "10:00:04"
        )
        assertTrue(record.verified)
        assertEquals(5L, record.gained)
    }

    @Test
    fun record_failureLine() {
        val record = taskRunRecordOf(
            line = "[138****8000] 到账核验失败，保留此前已核验积分；请稍后刷新积分明细",
            time = "10:00:06"
        )
        assertTrue(record.failure)
        assertFalse(record.verified)
        assertEquals("138****8000", record.accountLabel)
    }

    @Test
    fun record_overallLine_hasNoAccountOrGain() {
        val record = taskRunRecordOf(
            line = "全部完成，已核验增加 8 分",
            time = "10:05:00"
        )
        assertEquals("", record.accountLabel)
        assertFalse(record.verified)
        assertEquals(0L, record.gained)
    }

    @Test
    fun record_accountHeader_becomesStartMarker() {
        val record = taskRunRecordOf(line = "正在处理：138****8000", time = "10:00:01")
        assertEquals("138****8000", record.accountLabel)
        assertEquals("开始处理", record.text)
    }
}
