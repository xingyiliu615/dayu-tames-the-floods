package com.dayu.zhishui.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LoginUiStateFactoryTest {
    @Test
    fun from_invalidPhoneCannotLoadCaptcha() {
        val state = LoginUiStateFactory.from(LoginPlatform.APP, false, false, "123", "", "")
        assertFalse(state.canLoadCaptcha)
        assertFalse(state.canSendSms)
        assertFalse(state.canLogin)
        assertEquals("输入手机号并刷新图形验证码", state.nextHint)
    }

    @Test
    fun from_validPhoneCanLoadCaptcha() {
        val state = LoginUiStateFactory.from(LoginPlatform.APP, false, false, "13800138000", "", "")
        assertTrue(state.canLoadCaptcha)
    }

    @Test
    fun from_captchaLoadedAndGraphCodeCanSendSms() {
        val state = LoginUiStateFactory.from(LoginPlatform.APP, true, false, "13800138000", "abcd", "")
        assertTrue(state.canSendSms)
        assertEquals("填写图形验证码并获取短信", state.nextHint)
    }

    @Test
    fun from_smsSentAndCodeCanLogin() {
        val state = LoginUiStateFactory.from(LoginPlatform.APP, true, true, "13800138000", "abcd", "123456")
        assertTrue(state.canLogin)
        assertEquals("填写短信验证码", state.nextHint)
    }
}
