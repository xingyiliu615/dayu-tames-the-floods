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
 * 接水进行中服务端还没有本次金额（只有结算后才拿到账单），因此这里只提示
 * “本次花费结算后显示”；已接水时长由通知的计时器（setUsesChronometer）原生展示。
 * 动态岛/实时更新只放一条最重要的信息，不堆叠设备名、预估水量与说明。
 */
object WaterNotificationTextFormatter {
    const val AMOUNT_PENDING = "本次花费结算后显示"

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
                text = AMOUNT_PENDING,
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
                title = "设备已停止 · 结算中",
                text = "正在获取本次花费",
                shortCriticalText = "结算中",
                publicTitle = "接水提醒",
                publicText = "正在获取本次消费，详情请打开应用"
            )
        }
    }

    /** 结算完成：按支付方式展示积分数量 / 支付宝金额 / 两者。 */
    fun settled(consumption: WaterConsumption, estimate: WaterEstimate): WaterNotificationText {
        if (consumption.scoreEquivalent == 0) {
            return WaterNotificationText(
                title = "设备使用已结束",
                text = "本次未产生费用",
                shortCriticalText = "已结束",
                publicTitle = "接水已完成",
                publicText = "详情请打开应用查看"
            )
        }
        val text = consumption.completionText(estimate)
        return WaterNotificationText(
            title = consumption.completionTitle,
            text = text,
            shortCriticalText = chipText(consumption),
            publicTitle = "接水已完成",
            publicText = "详情请打开应用查看"
        )
    }

    /** 动态岛芯片最多 6 个字符：混合支付放不下时用「已结算」。 */
    private fun chipText(consumption: WaterConsumption): String {
        val score = consumption.spentScore.takeIf { it > 0 }
        val money = consumption.moneyOnlyText
        return when {
            score != null && money != null -> "已结算"
            score != null -> "${score}分".take(6)
            money != null -> money.take(6)
            else -> "已结算"
        }
    }
}
