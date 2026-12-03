package com.dayu.zhishui.bridge

import android.content.Context
import android.text.TextUtils
import com.dayu.zhishui.Account
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.TokenImportResolver
import com.dayu.zhishui.bridge.pigeon.Captcha
import com.dayu.zhishui.bridge.pigeon.LoginApi
import com.dayu.zhishui.bridge.pigeon.LoginPlatformEnum
import com.dayu.zhishui.bridge.pigeon.LoginResult
import com.dayu.zhishui.bridge.pigeon.TokenInspection
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject

/** B-001~B-004：短信登录、图形验证码、Token 只读探测。 */
class LoginApiImpl(private val context: Context) : LoginApi {

    override suspend fun loadCaptcha(phone: String): Captcha = withContext(Dispatchers.IO) {
        // moved from LoginActivity.kt:78-103（loadCaptcha）
        if (!isValidPhone(phone)) throw BridgeError.invalid("请输入正确的手机号")
        val captchaKey = IlifeApi.newCaptchaKey()
        val (bytes, err) = awaitImage { IlifeApi.captcha(captchaKey, it) }
        if (bytes == null) throw BridgeError.network("获取图形码失败: ${err ?: "未知错误"}")
        // 注：Bitmap 解码校验（"图形码解析失败"）随界面迁移到 Dart（Dart 负责把字节解码成图片）。
        Captcha(bytes = bytes, captchaKey = captchaKey)
    }

    override suspend fun sendSms(phone: String, graphCode: String, captchaKey: String) = withContext(Dispatchers.IO) {
        // moved from LoginActivity.kt:105-134（sendSms）
        if (!isValidPhone(phone)) throw BridgeError.invalid("请输入正确的手机号")
        if (graphCode.isBlank()) throw BridgeError.invalid("请输入图形验证码")
        // 短信与登录必须走同一通道：1,5 通道需要支付宝小程序 openCode，第三方客户端无法生成。
        val (json, err) = awaitJson { IlifeApi.sendSms(phone, graphCode, captchaKey, true, it) }
        if (json == null) throw BridgeError.network("发送出错: ${err ?: "未知错误"}")
        val code = json.optInt("code", -999)
        if (code != 0) throw BridgeError.unknown("发送失败: ${json.optString("msg", "code=$code")}")
    }

    override suspend fun login(phone: String, smsCode: String, platform: LoginPlatformEnum): LoginResult =
        withContext(Dispatchers.IO) {
            // moved from LoginActivity.kt:136-155（doLogin）
            // F1：通道参数保留在契约里（不改登录请求参数/通道标识），但两个旧入口行为一致
            // （都传 asApp = true，只写 appToken），因此不再按通道区分提示文案。
            if (smsCode.isBlank()) throw BridgeError.invalid("请输入短信验证码")
            val (json, err) = awaitJson { IlifeApi.login(phone, smsCode, true, it) }
            if (json == null) throw BridgeError.network("登录出错: ${err ?: "未知错误"}")
            handleLoginResult(json, phone)
        }

    // moved from LoginActivity.kt:157-192（handleLoginResult）
    private fun handleLoginResult(json: JSONObject, requestPhone: String): LoginResult {
        val code = json.optInt("code", -999)
        if (code != 0) throw BridgeError.unknown("登录失败: ${json.optString("msg", "code=$code")}")
        val al = json.optJSONObject("data")?.optJSONObject("al")
        val newToken = al?.optString("token") ?: ""
        if (newToken.isBlank()) throw BridgeError.unknown("登录返回异常：无 token")
        val loginData = al ?: return LoginResult("登录返回异常：无 token")

        val existing = AccountStore.get(context, requestPhone)
        val account = existing ?: Account(requestPhone)
        // 这里拿到的永远是 App 通道 token，只能写入 appToken。
        // 写入 token 会让任务链路误判为 1,5 通道并用 MINI_SIGN_SALT 签名，导致验签失败。
        account.appToken = newToken
        if (TextUtils.isEmpty(account.uid)) account.uid = loginData.optString("uid")
        if (TextUtils.isEmpty(account.eid)) account.eid = loginData.optString("eid")
        AccountStore.addOrUpdate(context, account)
        fetchUidAsync(requestPhone, newToken)
        // F1：统一文案。源码注释确认该 token 同时满足积分接口（只校验 Authorization），
        // 因此不再出现「用水登录已完成 / 积分登录已完成」的二分提示。
        return LoginResult("登录已完成；额度、积分与任务随登录可用。")
    }

    // moved from LoginActivity.kt:194-204（fetchUidAsync）：后台补全 uid，不阻塞登录返回。
    private fun fetchUidAsync(targetPhone: String, token: String) {
        IlifeApi.viewInfoWithToken(token) { json, _ ->
            if (json != null && json.optInt("code", -999) == 0) {
                val data = json.optJSONObject("data")
                val id = data?.optString("id") ?: ""
                if (id.isNotBlank()) {
                    AccountStore.updateUid(context, targetPhone, token, id)
                }
            }
        }
    }

    override suspend fun inspectToken(token: String, expectedPhone: String): TokenInspection =
        withContext(Dispatchers.IO) {
            // moved from TokenImportResolver.kt（inspect，只读探测；写回 AccountStore 的入口会话 5 决定）
            val (probe, requestError) = awaitJson { IlifeApi.probeToken(token, it) }
            val inspection = TokenImportResolver.inspect(token, probe, requestError)
            TokenInspection(
                valid = inspection.valid,
                platform = inspection.platform.name,
                maskedPhone = maskPhone(inspection.phone),
                error = inspection.error,
                notices = emptyList()
            )
        }

    // moved from LoginActivity.kt:211（isValidPhone）
    private fun isValidPhone(value: String): Boolean = value.matches(Regex("^1\\d{10}$"))
}
