package com.dayu.zhishui.bridge

import android.content.Context
import com.dayu.zhishui.Account
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.bridge.pigeon.FlutterError
import kotlinx.coroutines.suspendCancellableCoroutine
import org.json.JSONObject
import java.security.MessageDigest
import kotlin.coroutines.resume

/**
 * 稳定错误码（与 Dart 侧 AppErrorCode 一一对应）。
 * 所有 bridge 方法出错时抛 [FlutterError]，由 Pigeon 自动转成 PlatformException(code, message)。
 */
object BridgeError {
    const val NETWORK = "NETWORK"
    const val AUTH_EXPIRED = "AUTH_EXPIRED"
    const val RISK_CONSENT_REQUIRED = "RISK_CONSENT_REQUIRED"
    const val RATE_LIMITED = "RATE_LIMITED"
    const val INVALID_INPUT = "INVALID_INPUT"
    const val UNKNOWN = "UNKNOWN"

    fun network(message: String): FlutterError = FlutterError(NETWORK, message, null)
    fun authExpired(message: String): FlutterError = FlutterError(AUTH_EXPIRED, message, null)
    fun riskConsentRequired(message: String): FlutterError = FlutterError(RISK_CONSENT_REQUIRED, message, null)
    fun rateLimited(message: String): FlutterError = FlutterError(RATE_LIMITED, message, null)
    fun invalid(message: String): FlutterError = FlutterError(INVALID_INPUT, message, null)
    fun unknown(message: String): FlutterError = FlutterError(UNKNOWN, message, null)
}

/**
 * 脱敏手机号（安全适配，非业务逻辑）：绝不把完整手机号放进 DTO。
 */
fun maskPhone(phone: String): String = when {
    phone.length == 11 -> phone.take(3) + "****" + phone.takeLast(4)
    phone.length > 4 -> "***" + phone.takeLast(4)
    phone.isBlank() -> ""
    else -> "****"
}

private fun sha256Hex(value: String): String = MessageDigest.getInstance("SHA-256")
    .digest(value.toByteArray(Charsets.UTF_8))
    .joinToString("") { "%02x".format(it) }

/**
 * 不透明 accountId：SHA-256(手机号)，跨重启稳定、不泄露手机号、不可逆。
 */
fun accountIdOf(phone: String): String = sha256Hex(phone)

/** 由 accountId 反查账户；找不到返回 null。 */
fun accountById(context: Context, accountId: String): Account? =
    AccountStore.list(context).firstOrNull { accountIdOf(it.phone.orEmpty()) == accountId }

internal data class JsonOutcome(val json: JSONObject?, val err: String?)

/** 把 IlifeApi 回调式接口包装成可挂起调用（适配，不改核心）。 */
internal suspend fun awaitJson(call: (IlifeApi.JsonCallback) -> Unit): JsonOutcome =
    suspendCancellableCoroutine { cont ->
        call(IlifeApi.JsonCallback { json, err ->
            if (cont.isActive) cont.resume(JsonOutcome(json, err))
        })
    }

internal suspend fun awaitText(call: (IlifeApi.TextCallback) -> Unit): Pair<String?, String?> =
    suspendCancellableCoroutine { cont ->
        call(IlifeApi.TextCallback { text, err ->
            if (cont.isActive) cont.resume(text to err)
        })
    }

internal suspend fun awaitImage(call: (IlifeApi.ImgCallback) -> Unit): Pair<ByteArray?, String?> =
    suspendCancellableCoroutine { cont ->
        call(IlifeApi.ImgCallback { bytes, err ->
            if (cont.isActive) cont.resume(bytes to err)
        })
    }

/** 金额格式化：沿用核心 WalletActivity 的 `Double.money()` 精度（两位小数，元）。 */
internal fun money(value: Double): String = String.format(java.util.Locale.CHINA, "%.2f", value)
