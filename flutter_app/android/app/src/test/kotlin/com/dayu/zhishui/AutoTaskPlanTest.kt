package com.dayu.zhishui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AutoTaskPlanTest {
    @Test
    fun `all accounts without points are skipped`() {
        val plan = decideAutoTaskPlan(
            listOf(state("a", blocked = true), state("b", blocked = true))
        )

        assertFalse(plan.shouldStart)
        assertTrue(plan.message.contains("未开通积分"))
    }

    @Test
    fun `all accounts with daily quota complete are skipped`() {
        val plan = decideAutoTaskPlan(
            listOf(state("a", complete = true), state("b", complete = true))
        )

        assertFalse(plan.shouldStart)
        assertTrue(plan.message.contains("已领取完成"))
    }

    @Test
    fun `blocked and completed accounts are excluded but remaining account runs`() {
        val plan = decideAutoTaskPlan(
            listOf(
                state("blocked", blocked = true),
                state("done", complete = true),
                state("runnable")
            )
        )

        assertTrue(plan.shouldStart)
        assertEquals(setOf("blocked", "done"), plan.skipPhones)
    }

    @Test
    fun `unknown account is not skipped`() {
        val plan = decideAutoTaskPlan(listOf(state("unknown", known = false)))

        assertTrue(plan.shouldStart)
        assertTrue(plan.skipPhones.isEmpty())
    }

    @Test
    fun `no account is not started`() {
        val plan = decideAutoTaskPlan(emptyList())

        assertFalse(plan.shouldStart)
    }

    private fun state(
        phone: String,
        blocked: Boolean = false,
        complete: Boolean = false,
        known: Boolean = true
    ): TaskAccountInspection {
        val daily = if (known) {
            TaskDailyPoints(
                totalPoints = 20,
                earnedPoints = if (complete) 20 else 5,
                totalItems = 2,
                earnedItems = if (complete) 2 else 1,
                signedIn = true,
                signInPoints = 5
            )
        } else {
            null
        }
        return TaskAccountInspection(
            account = Account(phone),
            daily = daily,
            blocked = blocked,
            known = known
        )
    }
}
