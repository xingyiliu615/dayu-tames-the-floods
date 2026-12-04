package com.dayu.zhishui.bridge

import android.app.Activity
import com.alipay.sdk.app.PayTask
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.AlipayResult
import com.dayu.zhishui.AlipayResultKind
import com.dayu.zhishui.AlipayResultParser
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.ScoreExchangeParser
import com.dayu.zhishui.TokenValidity
import com.dayu.zhishui.WalletResponseParser
import com.dayu.zhishui.bridge.pigeon.AlipayResultData
import com.dayu.zhishui.bridge.pigeon.AlipayResultKindEnum
import com.dayu.zhishui.bridge.pigeon.ExchangeOption
import com.dayu.zhishui.bridge.pigeon.ExchangeOptions
import com.dayu.zhishui.bridge.pigeon.ExchangeQuote
import com.dayu.zhishui.bridge.pigeon.ExchangeResult
import com.dayu.zhishui.bridge.pigeon.FlutterError
import com.dayu.zhishui.bridge.pigeon.RechargeCheckResult
import com.dayu.zhishui.bridge.pigeon.RechargeProductInfo
import com.dayu.zhishui.bridge.pigeon.RechargeStatusEnum
import com.dayu.zhishui.bridge.pigeon.WalletApi
import com.dayu.zhishui.bridge.pigeon.WalletInfo
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** B-015~B-019：钱包余额、充值产品、支付宝充值、订单核对、积分兑换。 */
class WalletApiImpl(private val activity: Activity) : WalletApi {

    override suspend fun loadWallets(): List<WalletInfo> = withContext(Dispatchers.IO) {
        val appToken = currentAppToken() ?: throw BridgeError.invalid("需要登录")
        // moved from WalletActivity.kt:112-188（loadWallets 的网络与解析）
        val (response, error) = awaitJson { IlifeApi.walletOwnerWithToken(appToken, it) }
        if (response == null) throw BridgeError.network("加载钱包失败：${error ?: "网络错误"}")
        // 没有钱包端点的账号：服务端返回成功但没有 data。按「暂无钱包」处理，不报错。
        if (response.optInt("code", -1) == 0 && (!response.has("data") || response.isNull("data"))) {
            return@withContext emptyList()
        }
        val wallets = try {
            WalletResponseParser.parseWallets(response)
        } catch (e: IllegalArgumentException) {
            throw BridgeError.unknown(e.message ?: "钱包响应格式错误")
        }
        wallets.map { WalletInfo(it.endpointId, it.name, it.ownerId, "¥" + money(it.balance)) }
    }

    override suspend fun loadRechargeProducts(endpointId: String): List<RechargeProductInfo> =
        withContext(Dispatchers.IO) {
            val appToken = currentAppToken() ?: throw BridgeError.invalid("需要登录")
            // moved from WalletActivity.kt:211-231（loadProducts）
            val (response, error) = awaitJson { IlifeApi.rechargeProductsWithToken(appToken, endpointId, it) }
            if (response == null) throw BridgeError.network("加载充值金额失败：${error ?: "网络错误"}")
            val products = try {
                WalletResponseParser.parseProducts(response)
            } catch (e: IllegalArgumentException) {
                throw BridgeError.unknown(e.message ?: "充值产品响应格式错误")
            }
            products.map { p ->
                RechargeProductInfo(
                    id = p.id,
                    name = p.displayName,
                    priceText = "¥" + money(p.price),
                    originalPriceText = p.originalPrice?.let { "¥" + money(it) } ?: "",
                    description = p.displayDescription ?: "",
                    hasDiscount = p.hasDiscount
                )
            }
        }

    override suspend fun loadAvailableScore(): Long = withContext(Dispatchers.IO) {
        val appToken = currentAppToken() ?: throw BridgeError.invalid("需要登录")
        // moved from WalletActivity.kt:233-252（refreshAvailableScore）
        val (response, _) = awaitJson { IlifeApi.accountScoreWithToken(appToken, it) }
        val score = try {
            response?.let(ScoreExchangeParser::availableScore)
        } catch (_: IllegalArgumentException) {
            null
        }
        if (score == null) {
            TokenValidity.expiredMessage(response, true)?.let { throw BridgeError.authExpired(it) }
            // 没有积分档案的账号：服务端明确返回「用户不存在积分信息」，给中性文案。
            if (response?.optString("msg").orEmpty().contains("不存在积分")) {
                throw BridgeError.invalid("该账号未开通积分（官方客户端未启用）")
            }
            throw BridgeError.unknown("可用积分加载失败，请下拉刷新后重试")
        }
        score.toLong()
    }

    override suspend fun loadExchangeOptions(): ExchangeOptions = withContext(Dispatchers.IO) {
        // 档位来自核心 ScoreExchangeParser.amounts，最大份数按核心 totalScore 的同一规则计算。
        val available = loadAvailableScore().toInt()
        ExchangeOptions(
            availableScore = available.toLong(),
            options = ScoreExchangeParser.amounts.map { unit ->
                ExchangeOption(
                    unitScore = unit.toLong(),
                    moneyText = "¥" + money(unit / 1000.0),
                    maxQuantity = (available / unit).toLong()
                )
            }
        )
    }

    override suspend fun exchangeQuote(unitScore: Long, quantity: Long, availableScore: Long): ExchangeQuote {
        // 规则复用核心 ScoreExchangeParser.totalScore；金额格式化也在 Kotlin。
        val total = try {
            ScoreExchangeParser.totalScore(
                unitScore.toInt(),
                quantity.toInt(),
                availableScore.toInt()
            )
        } catch (_: ArithmeticException) {
            null
        } ?: return ExchangeQuote(false, 0, "", "份数无效或积分不足，请重新选择")
        return ExchangeQuote(true, total.toLong(), "¥" + money(total / 1000.0), "")
    }

    override suspend fun exchangeScore(endpointId: String, score: Long): ExchangeResult =
        withContext(Dispatchers.IO) {
            val appToken = currentAppToken() ?: throw BridgeError.invalid("需要登录")
            // moved from WalletActivity.kt:254-307（startExchange）——score 为最终消耗积分。
            val available = try {
                (awaitJson { IlifeApi.accountScoreWithToken(appToken, it) }.json)?.let(ScoreExchangeParser::availableScore)
            } catch (_: IllegalArgumentException) {
                null
            } ?: throw BridgeError.unknown("可用积分加载失败，请下拉刷新后重试")
            val intScore = score.toInt()
            if (intScore <= 0 || intScore % 100 != 0 || intScore > available) {
                throw BridgeError.invalid("份数无效或积分不足，请重新选择")
            }
            val wallet = loadWallets().firstOrNull { it.endpointId == endpointId } ?: throw BridgeError.invalid("钱包不可用")
            val (response, _) = awaitJson { IlifeApi.exchangeScoreWithToken(appToken, wallet.endpointId, intScore, it) }
            if (response != null && response.has("code") && response.optInt("code", -1) != 0) {
                return@withContext ExchangeResult("兑换未成功：${response.optString("msg", "请刷新后核对积分")}", false)
            }
            val billId = try {
                response?.let(ScoreExchangeParser::billId)
            } catch (_: IllegalArgumentException) {
                null
            }
            if (billId == null) {
                return@withContext ExchangeResult("兑换结果待确认，请先核对官方记录，勿重复兑换", false)
            }
            val billResponse = awaitJson { IlifeApi.exchangeBillWithToken(appToken, billId, it) }.json
            val completed = try {
                billResponse?.let { ScoreExchangeParser.isCompleted(it, billId) } == true
            } catch (_: IllegalArgumentException) {
                false
            }
            ExchangeResult(
                if (completed) "兑换已完成，¥${money(intScore / 1000.0)} 已兑换至「${wallet.name}」"
                else "兑换结果待确认，请先核对官方记录，勿重复兑换",
                completed
            )
        }

    override suspend fun startRecharge(endpointId: String, ownerId: String, productId: String): AlipayResultData {
        // moved from WalletActivity.kt:338-465（startRecharge/requestAlipay/launchAlipay/checkRecharge）
        val account = AccountStore.getCurrent(activity)
            ?: return AlipayResultData(AlipayResultKindEnum.FAILED, "需要登录", "")
        val appToken = account.appToken.orEmpty()
        if (appToken.isBlank()) {
            return AlipayResultData(AlipayResultKindEnum.FAILED, "需要登录", "")
        }
        val wallet = loadWallets().firstOrNull { it.endpointId == endpointId && it.ownerId == ownerId }
            ?: return AlipayResultData(AlipayResultKindEnum.FAILED, "钱包不可用", "")

        // 创建充值订单
        val orderResponse = awaitJson {
            IlifeApi.createRechargeOrderWithToken(appToken, endpointId, ownerId, productId, it)
        }.json
        if (orderResponse == null) {
            return AlipayResultData(AlipayResultKindEnum.FAILED, "创建充值订单失败：网络错误", "")
        }
        val orderId = try {
            WalletResponseParser.parseOrderId(orderResponse)
        } catch (e: IllegalArgumentException) {
            return AlipayResultData(AlipayResultKindEnum.FAILED, e.message ?: "创建充值订单失败", "")
        }

        // 获取支付宝支付字符串
        val prepayResponse = awaitJson { IlifeApi.prepayAlipayWithToken(appToken, orderId, it) }.json
        if (prepayResponse == null) {
            return AlipayResultData(AlipayResultKindEnum.FAILED, "发起支付宝支付失败：网络错误", orderId)
        }
        val paymentString = try {
            WalletResponseParser.parsePaymentString(prepayResponse)
        } catch (e: IllegalArgumentException) {
            return AlipayResultData(AlipayResultKindEnum.FAILED, e.message ?: "发起支付宝支付失败", orderId)
        }

        // 调起支付宝（阻塞，需后台线程）
        val result = withContext(Dispatchers.IO) {
            try {
                AlipayResultParser.parse(PayTask(activity).payV2(paymentString, true))
            } catch (e: Exception) {
                AlipayResult(AlipayResultKind.PROCESSING, "未能确认支付结果，请查询充值订单")
            }
        }

        return when (result.kind) {
            AlipayResultKind.SUCCESS, AlipayResultKind.PROCESSING -> {
                val (status, message) = try {
                    doCheckRecharge(appToken, orderId)
                } catch (e: FlutterError) {
                    // 支付已返回但核对失败（网络/解析）：保留订单号让界面可再次核对，
                    // 与原 WalletActivity 保留 pendingRechargeOrderId 的行为一致。
                    return AlipayResultData(
                        AlipayResultKindEnum.PROCESSING,
                        e.message ?: "查询充值订单失败，请稍后重试",
                        orderId
                    )
                }
                when (status) {
                    3 -> AlipayResultData(AlipayResultKindEnum.SUCCESS, "充值订单已付款", orderId)
                    4 -> AlipayResultData(AlipayResultKindEnum.FAILED, "充值订单付款失败", orderId)
                    9 -> AlipayResultData(AlipayResultKindEnum.CANCELLED, "充值订单已取消", orderId)
                    else -> AlipayResultData(AlipayResultKindEnum.PROCESSING, message, orderId)
                }
            }
            AlipayResultKind.CANCELLED ->
                AlipayResultData(AlipayResultKindEnum.CANCELLED, result.message, orderId)
            AlipayResultKind.FAILED ->
                AlipayResultData(AlipayResultKindEnum.FAILED, result.message, orderId)
        }
    }

    override suspend fun checkRecharge(orderId: String): RechargeCheckResult = withContext(Dispatchers.IO) {
        // moved from WalletActivity.kt:426-465（checkRecharge）
        val appToken = currentAppToken() ?: throw BridgeError.invalid("需要登录")
        val (status, message) = doCheckRecharge(appToken, orderId)
        RechargeCheckResult(status.toRechargeStatus(), message)
    }

    private fun Int.toRechargeStatus(): RechargeStatusEnum = when (this) {
        3 -> RechargeStatusEnum.PAID
        4 -> RechargeStatusEnum.FAILED
        9 -> RechargeStatusEnum.CANCELLED
        else -> RechargeStatusEnum.PENDING
    }

    private suspend fun doCheckRecharge(appToken: String, orderId: String): Pair<Int, String> {
        // moved from WalletActivity.kt:437-463（checkRecharge）
        val (response, error) = awaitJson { IlifeApi.exchangeBillWithToken(appToken, orderId, it) }
        val status = try {
            requireNotNull(response) { "查询充值订单失败：${error ?: "网络错误"}" }
            WalletResponseParser.rechargeStatus(response, orderId)
        } catch (e: IllegalArgumentException) {
            throw BridgeError.unknown(e.message ?: "查询充值订单失败，请稍后重试")
        }
        val message = when (status) {
            3 -> "充值订单已付款"
            4 -> "充值订单付款失败"
            9 -> "充值订单已取消"
            else -> "充值订单尚未确认付款，请稍后查询；如已付款，请勿重复充值"
        }
        return status to message
    }

    private fun currentAppToken(): String? =
        AccountStore.getCurrent(activity)?.appToken?.takeIf { it.isNotBlank() }
}
