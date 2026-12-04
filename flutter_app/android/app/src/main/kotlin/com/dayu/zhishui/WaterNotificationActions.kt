package com.dayu.zhishui

import android.content.Context
import com.dayu.zhishui.bridge.DeviceApiImpl
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/** 通知动作的结果回调（Java 侧直接传 lambda）。 */
fun interface WaterStopCallback {
    fun onResult(message: String?)
}

/**
 * 通知动作「停止」的入口。
 *
 * 复用 bridge 的 `DeviceApiImpl.stopDevice`（页面内停止的同一段逻辑），
 * 成功后由 WaterService.queryAfterManualStop 继续查询本次消费；失败只回传文案。
 * 不新增网络请求、轮询或状态机，只把既有动作接到通知按钮上。
 */
object WaterNotificationActions {
    fun stopDevice(context: Context, deviceId: String, callback: WaterStopCallback) {
        val appContext = context.applicationContext
        CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate).launch {
            val message = try {
                val result = DeviceApiImpl(appContext, null).stopDevice(deviceId)
                if (result.outcome == com.dayu.zhishui.bridge.pigeon.DeviceStopOutcomeEnum.STOPPED) {
                    null
                } else {
                    result.message.ifBlank { "停止失败，请稍后重试" }
                }
            } catch (error: Throwable) {
                error.message?.takeIf(String::isNotBlank) ?: "停止失败，请稍后重试"
            }
            callback.onResult(message)
        }
    }
}
