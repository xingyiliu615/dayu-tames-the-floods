package com.dayu.zhishui.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class TaskRunHistoryStoreTest {
    @Test
    fun roundTrip_keepsLineAndDatePrefixedTime() {
        val entries = listOf(
            TaskRunLogEntry("===== 首页任务中心：一键运行全部账号 =====", "12-06 10:00:00"),
            TaskRunLogEntry("[138****8000] 本账号已核验增加 5 分", "12-06 10:00:35")
        )

        val decoded = TaskRunHistoryCodec.decode(TaskRunHistoryCodec.encode(entries))

        assertEquals(entries, decoded)
    }

    @Test
    fun malformedJson_returnsEmptyInsteadOfCrashing() {
        assertTrue(TaskRunHistoryCodec.decode("not-json").isEmpty())
        assertTrue(TaskRunHistoryCodec.decode(null).isEmpty())
        assertTrue(TaskRunHistoryCodec.decode("[]").isEmpty())
    }

    @Test
    fun incompleteEntries_areDropped() {
        val raw = """[{"line":"a","time":"12-06 10:00:00"},{"line":"","time":"12-06 10:00:01"},{"line":"b"}]"""
        assertEquals(
            listOf(TaskRunLogEntry("a", "12-06 10:00:00")),
            TaskRunHistoryCodec.decode(raw)
        )
    }

    @Test
    fun storageConstants_keepBoundedHistory() {
        assertEquals(5000, TaskRunHistoryStore.MAX_STORED_RECORDS)
        assertEquals(300, TaskRunHistoryStore.MAX_VISIBLE_RECORDS)
        assertTrue(TaskRunHistoryStore.MAX_VISIBLE_RECORDS < TaskRunHistoryStore.MAX_STORED_RECORDS)
    }
}
