package com.dayu.zhishui.bridge

import org.junit.Assert.assertEquals
import org.junit.Test

class WaterBillPaymentTextTest {
    @Test
    fun pointsOnly_showsScoreCount() {
        assertEquals("200 积分", WaterBillUiStateFactory.paymentText(0.0, 0.2))
    }

    @Test
    fun moneyOnly_showsAmount() {
        assertEquals("¥0.30", WaterBillUiStateFactory.paymentText(0.3, 0.0))
    }

    @Test
    fun mixed_showsBothScoreAndAmount() {
        assertEquals("200 积分 + ¥0.30", WaterBillUiStateFactory.paymentText(0.3, 0.2))
    }

    @Test
    fun zero_showsZeroAmount() {
        assertEquals("¥0.00", WaterBillUiStateFactory.paymentText(0.0, 0.0))
    }

    @Test
    fun scoreCount_usesThousandPerYuan() {
        assertEquals(1250, WaterBillUiStateFactory.scoreCount(1.25))
    }
}
