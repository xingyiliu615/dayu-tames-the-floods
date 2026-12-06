package com.dayu.zhishui

import android.app.Notification
import android.os.Build
import android.os.Bundle
import androidx.core.app.NotificationCompat

/**
 * Android 16 Live Updates 的版本边界与提升逻辑（纯呈现层）。
 *
 * API 36.0（Android 16 GA，如 ColorOS 16）是旧模型：`hasPromotableCharacteristics()`
 * 要求 `android.colorized=true`；36.1+/17 是新模型：要求
 * `android.requestPromotedOngoing=true`，且 `colorized` 必须为 false。
 * 两代 ROM 的判据相反，不能只写一支。
 *
 * 这里按「平台是否存在 setRequestPromotedOngoing」分模型；不能拿
 * `canPostPromotedNotifications()` 当模型判据——旧模型上该查询可能恒为 false。
 * 提升请求始终写入，用户关闭实时更新时由系统忽略，通知仍按普通通知展示；
 * 不再用 canPostPromotedNotifications() 决定是否写请求位，避免部分 ROM 在后台
 * 返回 false 时把更新后的通知降级成普通通知，动态岛停在旧内容。
 */
object LiveUpdateSupport {
    const val MIN_SDK = 36

    private const val EXTRA_REQUEST_PROMOTED_ONGOING = "android.requestPromotedOngoing"
    private const val EXTRA_COLORIZED = "android.colorized"

    fun isSupported(sdkInt: Int): Boolean = sdkInt >= MIN_SDK

    /** 36.1+ 的“请求位”新模型；36.0 GA 为 colorized 旧模型。 */
    internal fun isNewPromotionModel(): Boolean = try {
        Notification.Builder::class.java.getMethod(
            "setRequestPromotedOngoing",
            Boolean::class.javaPrimitiveType
        )
        true
    } catch (_: Throwable) {
        false
    }

    /**
     * 把已构建的通知 Builder 增强为实时更新候选。
     *
     * 只改通知 extras 与芯片文本，不动任务调度、计分或前台服务生命周期。
     * 任何异常都不应影响通知本身；调用方在 API < 36 时不会调用到这里。
     */
    @Suppress("NewApi")
    fun applyPromotion(builder: NotificationCompat.Builder, shortText: String) {
        if (!isSupported(Build.VERSION.SDK_INT) || shortText.isBlank()) return
        val modern = isNewPromotionModel()
        builder.setShortCriticalText(shortText)
        builder.addExtras(
            Bundle().apply {
                // 36.0 旧模型靠 colorized=true 获得提升；36.1+ 必须为 false。
                putBoolean(EXTRA_COLORIZED, !modern)
                putBoolean(EXTRA_REQUEST_PROMOTED_ONGOING, true)
            }
        )
    }
}
