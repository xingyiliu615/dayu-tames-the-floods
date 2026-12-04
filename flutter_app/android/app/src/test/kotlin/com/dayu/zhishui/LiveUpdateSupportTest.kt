package com.dayu.zhishui

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LiveUpdateSupportTest {
    @Test
    fun android15AndOlderUseStandardForegroundNotification() {
        assertFalse(LiveUpdateSupport.isSupported(33))
        assertFalse(LiveUpdateSupport.isSupported(34))
        assertFalse(LiveUpdateSupport.isSupported(35))
    }

    @Test
    fun android16AndNewerMayUseLiveUpdates() {
        assertTrue(LiveUpdateSupport.isSupported(36))
        assertTrue(LiveUpdateSupport.isSupported(37))
    }
}
