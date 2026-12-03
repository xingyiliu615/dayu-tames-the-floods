package com.dayu.zhishui

/**
 * 接水通知的展示阶段。只用于通知文案与呈现，不参与服务状态机。
 */
enum class WaterNotificationStage {
    STARTING,
    RUNNING,
    STOPPING,
    QUERYING
}

/**
 * 接水通知的文案快照。
 *
 * [publicTitle]/[publicText] 是锁屏公开版本，只放通用文案：设备名、金额、水量都不出现，
 * 避免锁屏泄露家庭设备信息。
 */
data class WaterNotificationText(
    val title: String,
    val text: String,
    val shortCriticalText: String,
    val publicTitle: String,
    val publicText: String
)

/**
 * 把接水阶段压缩成通知文案。
 *
 * 说明：接水进行中服务端还没有本次金额与水量（只有结算后才拿到账单），
 * 因此这里只显示「金额待结算」；用户关闭「显示预估水量」时，水量提示一并隐藏。
 * 已接水时长不用文字表示，由通知的计时器（setUsesChronometer）原生展示。
 */
object WaterNotificationTextFormatter {
    const val AMOUNT_PENDING = "金额待结算"
    const val ESTIMATE_PENDING = "预估水量结算后显示"

    private const val FALLBACK_DEVICE = "当前设备"

    fun format(
        stage: WaterNotificationStage,
        deviceName: String,
        estimateVisible: Boolean
    ): WaterNotificationText {
        val device = deviceName.trim().ifBlank { FALLBACK_DEVICE }
        return when (stage) {
            WaterNotificationStage.STARTING -> WaterNotificationText(
                title = "正在启动设备",
                text = "$device · 正在连接",
                shortCriticalText = "启动中",
                publicTitle = "接水提醒",
                publicText = "正在启动设备，详情请打开应用"
            )
            WaterNotificationStage.RUNNING -> WaterNotificationText(
                title = "接水中 · $device",
                text = if (estimateVisible) "$AMOUNT_PENDING · $ESTIMATE_PENDING" else AMOUNT_PENDING,
                shortCriticalText = "接水中",
                publicTitle = "接水进行中",
                publicText = "详情请打开应用查看"
            )
            WaterNotificationStage.STOPPING -> WaterNotificationText(
                title = "正在停止设备",
                text = "$device · 请稍候",
                shortCriticalText = "停止中",
                publicTitle = "接水提醒",
                publicText = "正在停止设备，详情请打开应用"
            )
            WaterNotificationStage.QUERYING -> WaterNotificationText(
                title = "正在查询本次消费",
                text = "$device · $AMOUNT_PENDING",
                shortCriticalText = "查询中",
                publicTitle = "接水提醒",
                publicText = "正在获取本次消费，详情请打开应用"
            )
        }
    }
}
