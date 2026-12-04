package com.dayu.zhishui

/**
 * Android 16 Live Updates 的版本边界（纯函数，方便单测）。
 *
 * API 36.0 的 android.jar 还没有 POST_PROMOTED_NOTIFICATIONS 与
 * Builder#setRequestPromotedOngoing；36.1 起补齐。因此低于 36 直接走普通通知，
 * 36.0 由 canPromote() 的权限探测继续降级。
 */
object LiveUpdateSupport {
    const val MIN_SDK = 36

    fun isSupported(sdkInt: Int): Boolean = sdkInt >= MIN_SDK
}
