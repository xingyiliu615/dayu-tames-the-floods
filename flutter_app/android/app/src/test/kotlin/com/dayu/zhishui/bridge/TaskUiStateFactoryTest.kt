package com.dayu.zhishui.bridge

import com.dayu.zhishui.Account
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TaskUiStateFactoryTest {
    @Test
    fun `未开通积分的账号被排除且提示数量`() {
        val a = Account("账号A").apply { appToken = "app-a" }
        val b = Account("账号B").apply { appToken = "app-b" }

        val state = TaskUiStateFactory.from(
            listOf(a, b),
            running = false,
            totalGained = 0,
            logs = emptyList(),
            pointsBlockedPhones = setOf("账号B")
        )

        assertEquals(1, state.runnableAccounts)
        assertTrue(state.canRun)
        assertEquals("1 个账号可运行（1 个未开通积分）", state.summary)
    }

    @Test
    fun `全部账号未开通积分时不可运行`() {
        val account = Account("账号A").apply { appToken = "app-a" }

        val state = TaskUiStateFactory.from(
            listOf(account),
            running = false,
            totalGained = 0,
            logs = emptyList(),
            pointsBlockedPhones = setOf("账号A")
        )

        assertEquals(0, state.runnableAccounts)
        assertFalse(state.canRun)
        assertEquals("1 个账号未开通积分，当前不可运行", state.summary)
    }

    @Test
    fun `探测失败时不阻断任务`() {
        val account = Account("账号A").apply { appToken = "app-a" }

        val state = TaskUiStateFactory.from(
            listOf(account),
            running = false,
            totalGained = 0,
            logs = emptyList(),
            pointsBlockedPhones = null
        )

        assertTrue(state.canRun)
        assertEquals(1, state.runnableAccounts)
    }
}
