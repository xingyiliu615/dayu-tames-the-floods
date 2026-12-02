package com.water.widget.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BridgeSupportTest {
    @Test
    fun maskPhone_masksElevenDigits() {
        assertEquals("138****8000", maskPhone("13800138000"))
    }

    @Test
    fun maskPhone_masksShort() {
        assertEquals("***2345", maskPhone("12345"))
    }

    @Test
    fun maskPhone_blankAndTiny() {
        assertEquals("", maskPhone(""))
        assertEquals("****", maskPhone("1234"))
    }

    @Test
    fun accountId_isOpaqueDeterministicHex() {
        val a = accountIdOf("13800138000")
        val b = accountIdOf("13800138000")
        assertEquals(a, b)
        assertEquals(64, a.length)
        assertTrue(a.matches(Regex("[0-9a-f]{64}")))
        assertNotEquals(a, accountIdOf("13800138001"))
        // 不包含手机号原文
        assertTrue(!a.contains("13800138000"))
    }

    @Test
    fun money_twoDecimals() {
        assertEquals("12.34", money(12.34))
        assertEquals("12.00", money(12.0))
        assertEquals("12.35", money(12.345))
    }
}
