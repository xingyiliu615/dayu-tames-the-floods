package com.water.widget.bridge

import android.content.Context
import com.water.widget.AccountStore
import com.water.widget.IlifeApi
import com.water.widget.TokenValidity
import com.water.widget.WaterUsageSettings
import com.water.widget.bridge.pigeon.BillPage
import com.water.widget.bridge.pigeon.BillRecord
import com.water.widget.bridge.pigeon.PaymentPart
import com.water.widget.bridge.pigeon.StatsApi
import com.water.widget.ui.UsageHistoryStore
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** B-023~B-025：主页近期账单补齐、账单翻页、账单支付明细。 */
class StatsApiImpl(private val context: Context) : StatsApi {

    override suspend fun refreshRecentWaterBills(): String = withContext(Dispatchers.IO) {
        // moved from ConfigActivity.kt:319-375（refreshRecentWaterBills）
        val account = AccountStore.getCurrent(context)
        val token = account?.appToken?.takeIf { it.isNotBlank() }
        val accountKey = account?.phone?.takeIf { it.isNotBlank() } ?: account?.uid
        if (token == null || accountKey.isNullOrBlank()) return@withContext "仅统计已获取的记录"
        val (json, err) = awaitJson { IlifeApi.billListWithToken(token, it) }
        if (err != null) return@withContext "部分记录未同步，下拉可重试"
        val ids = try {
            WaterBillUiStateFactory.records(json).map { it.id }
        } catch (_: IllegalArgumentException) {
            return@withContext "部分记录未同步，下拉可重试"
        }
        for (id in ids) {
            val (detail, detailErr) = awaitJson { IlifeApi.exchangeBillWithToken(token, id, it) }
            if (detailErr != null) return@withContext "部分记录未同步，下拉可重试"
            val consumption = try {
                WaterBillUiStateFactory.consumption(detail, id)
            } catch (_: IllegalArgumentException) {
                return@withContext "部分记录未同步，下拉可重试"
            }
            if (consumption != null) UsageHistoryStore.record(context, accountKey, consumption)
        }
        "近期账单已同步"
    }

    override suspend fun loadBills(accountId: String, page: Long): BillPage = withContext(Dispatchers.IO) {
        // moved from ScoreActivity.kt:74-100（loadBillPage）
        val account = accountById(context, accountId) ?: throw BridgeError.invalid("账号不存在")
        val token = account.appToken.orEmpty()
        if (token.isBlank()) throw BridgeError.invalid("完成设备登录后可查看接水记录")
        val (json, err) = awaitJson { IlifeApi.billListWithToken(token, page.toInt(), it) }
        try {
            require(TokenValidity.from(json) != TokenValidity.EXPIRED) {
                requireNotNull(TokenValidity.expiredMessage(json, true))
            }
            require(err == null) { "接水记录获取失败，请重试" }
            val records = WaterBillUiStateFactory.records(json)
            val hasMore = json!!.getJSONArray("data").length() == 20
            val message = when {
                records.isEmpty() && !hasMore -> "暂无已完成的接水记录"
                records.isEmpty() -> "已读取的账单中暂无接水消费，可继续加载"
                hasMore -> "已加载 ${page + 1} 页账单 · 仅显示接水消费"
                else -> "已加载全部可查询账单 · 仅显示接水消费"
            }
            BillPage(
                records = records.map {
                    BillRecord(
                        id = it.id,
                        timeText = it.timeText,
                        title = it.title,
                        paymentText = "",
                        paymentLoaded = false,
                        error = "",
                        waterText = "",
                        parts = emptyList()
                    )
                },
                hasMore = hasMore,
                message = message
            )
        } catch (e: IllegalArgumentException) {
            throw BridgeError.unknown(e.message.orEmpty())
        }
    }

    override suspend fun loadBillPayment(accountId: String, billId: String): BillRecord = withContext(Dispatchers.IO) {
        // moved from ScoreActivity.kt:102-124（loadBill）
        val account = accountById(context, accountId) ?: throw BridgeError.invalid("账号不存在")
        val token = account.appToken.orEmpty()
        if (token.isBlank()) throw BridgeError.invalid("完成设备登录后可查看接水记录")
        val (json, err) = awaitJson { IlifeApi.exchangeBillWithToken(token, billId, it) }
        try {
            require(err == null) { "支付明细获取失败，请重试" }
            val payment = WaterBillUiStateFactory.payment(json, billId)
            // 水量沿用核心 WaterEstimate 的估算与格式化；消费解析复用 WaterConsumption。
            val estimate = WaterUsageSettings.read(context)
            val consumption = try {
                WaterBillUiStateFactory.consumption(json, billId)
            } catch (_: IllegalArgumentException) {
                null
            }
            val waterText = if (estimate.visible && consumption != null) {
                estimate.waterText(consumption.scoreEquivalent)
            } else {
                ""
            }
            BillRecord(
                id = billId,
                timeText = "",
                title = "",
                paymentText = payment.totalText,
                paymentLoaded = true,
                error = "",
                waterText = waterText,
                parts = payment.parts.map { PaymentPart(it.label, it.value) }
            )
        } catch (e: IllegalArgumentException) {
            throw BridgeError.unknown(e.message.orEmpty())
        }
    }
}
