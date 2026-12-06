package com.dayu.zhishui

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

data class WaterControlSession(
    val reservationId: Long,
    val accountKey: String,
    val deviceId: String,
    val starting: Boolean = true,
    /** P15：本次会话开始时间，供应用回前台时核对服务端是否已生成完成账单。 */
    val startedAtMillis: Long = System.currentTimeMillis()
)

/** 仅保存当前进程的真实接水会话，不从历史记录恢复运行状态。 */
object WaterControlState {
    private val mutableState = MutableStateFlow<WaterControlSession?>(null)
    val state = mutableState.asStateFlow()

    @JvmStatic
    @JvmOverloads
    fun begin(
        id: Long,
        accountKey: String,
        deviceId: String,
        startedAtMillis: Long = System.currentTimeMillis()
    ) {
        mutableState.value = WaterControlSession(id, accountKey, deviceId, startedAtMillis = startedAtMillis)
    }
    @JvmStatic fun started(id: Long) {
        mutableState.update { if (it?.reservationId == id) it.copy(starting = false) else it }
    }
    @JvmStatic fun clear(id: Long) {
        mutableState.update { if (it?.reservationId == id) null else it }
    }
}
