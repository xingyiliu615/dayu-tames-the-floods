package com.dayu.zhishui.bridge

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.PersistableBundle
import com.dayu.zhishui.Account
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.LoginStatusStore
import com.dayu.zhishui.TokenValidity
import com.dayu.zhishui.WalletResponseParser
import com.dayu.zhishui.WaterControlState
import com.dayu.zhishui.WaterUsageSettings
import com.dayu.zhishui.bridge.pigeon.AccountApi
import com.dayu.zhishui.bridge.pigeon.AccountSummary
import com.dayu.zhishui.bridge.pigeon.DashboardSummary
import com.dayu.zhishui.bridge.pigeon.DeviceInfo
import com.dayu.zhishui.bridge.pigeon.UsageSummary
import com.dayu.zhishui.ui.DashboardUiStateFactory
import com.dayu.zhishui.ui.DashboardSummaryUiState
import com.dayu.zhishui.ui.UsageHistoryStore
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** B-005/B-006：账户列表、登录状态、主页聚合摘要。 */
class AccountApiImpl(private val context: Context) : AccountApi {

    override suspend fun listAccounts(): List<AccountSummary> = withContext(Dispatchers.IO) {
        val currentPhone = AccountStore.getCurrent(context)?.phone
        // moved from AccountsActivity.kt:93-110（refresh，登录状态/设备摘要映射）
        AccountStore.list(context).map { account -> accountSummary(account, account.phone == currentPhone) }
    }

    override suspend fun dashboardSummary(): DashboardSummary = withContext(Dispatchers.IO) {
        val accounts = AccountStore.list(context)
        val current = AccountStore.getCurrent(context)
        val accountCount = accounts.size
        val waterEstimate = WaterUsageSettings.read(context)
        if (current == null) {
            return@withContext mapDashboard(
                DashboardUiStateFactory.from(null, accountCount, waterEstimate = waterEstimate),
                "未登录",
                pointsKnown = false,
                pointsEnabled = false
            )
        }
        // moved from ConfigActivity.kt:249-263（refreshCurrentScore）+ 265-305（scoreRefreshCallbacks）
        val token = current.token?.takeIf { it.isNotBlank() } ?: current.appToken?.takeIf { it.isNotBlank() }
        if (token.isNullOrBlank()) {
            return@withContext mapDashboard(
                DashboardUiStateFactory.from(current, accountCount, waterEstimate = waterEstimate),
                accountTitle(current),
                pointsKnown = false,
                pointsEnabled = false
            )
        }
        val useApp = !current.hasToken()
        val walletToken = current.appToken?.takeIf { it.isNotBlank() } ?: token
        val mission = awaitJson { IlifeApi.missionLstWithToken(token, useApp, it) }.json
        val logs = awaitJson { IlifeApi.scoreLstWithToken(token, useApp, it) }.json
        val wallet = awaitJson { IlifeApi.walletOwnerWithToken(walletToken, it) }.json
        // C2：可用积分以 /acc/score/acc-score 为准。mission 的 accScoreRsp 只代表
        // 任务进度里的字段，并不保证存在；用它做概览会把“有积分但 mission 没带对象”误判成 0。
        val scoreJson = awaitJson { IlifeApi.accountScoreWithToken(token, useApp, it) }.json

        if (mission != null) {
            val validity = TokenValidity.from(mission)
            if (LoginStatusStore.status(current, useApp) != validity) {
                LoginStatusStore.record(current, useApp, validity)
            }
        }
        if (current.hasAppToken() && wallet != null) {
            val validity = TokenValidity.from(wallet)
            if (LoginStatusStore.status(current, true) != validity) {
                LoginStatusStore.record(current, true, validity)
            }
        }

        val validScore = scoreJson?.takeIf { it.optInt("code", -1) == 0 }
            ?.optJSONObject("data")?.optInt("validScore")
        val balance = try {
            wallet?.let {
                // 服务端对没有钱包端点的账号返回成功但无 data：按 0 余额处理，不提示「刷新失败」。
                if (it.optInt("code", -1) == 0 && (!it.has("data") || it.isNull("data"))) {
                    0.0
                } else {
                    WalletResponseParser.dashboardBalance(it, current.eid)
                }
            }
        } catch (_: IllegalArgumentException) {
            null
        }
        // moved from DashboardViewModel.kt:145-189（publish，usage 聚合）
        val accountKey = current.phone?.takeIf { it.isNotBlank() } ?: current.uid
        val usage = if (accountKey != null) UsageHistoryStore.mergeAndRead(context, accountKey, logs) else null
        val summary = DashboardUiStateFactory.from(
            current,
            accountCount,
            validScore,
            logs,
            usageOverride = usage,
            walletBalance = balance,
            waterEstimate = waterEstimate,
            walletMessage = if (balance == null) "钱包刷新失败，请下拉重试" else null,
            appStatus = LoginStatusStore.status(current, true),
            alipayStatus = LoginStatusStore.status(current, false)
        )
        // 服务端明确说“不存在积分”时，首页文案用“未开通”而不是“未获取”，
        // 与额度页/任务页保持一致（两者都能区分未开通与网络失败）。
        val displaySummary = if (
            validScore == null &&
            scoreJson?.optString("msg").orEmpty().contains("不存在积分")
        ) {
            summary.copy(scoreSubtitle = summary.scoreSubtitle.replace("积分未获取", "积分未开通"))
        } else {
            summary
        }
        mapDashboard(
            displaySummary,
            accountTitle(current),
            pointsKnown = scoreJson != null,
            pointsEnabled = scoreJson?.optInt("code", -1) == 0 &&
                scoreJson.optJSONObject("data") != null
        )
    }

    override suspend fun setCurrentAccount(accountId: String) = withContext(Dispatchers.IO) {
        // moved from ConfigActivity.kt:224-230（switchAccount）+ DashboardViewModel.kt:137-143（selectAccount）
        val account = accountById(context, accountId) ?: throw BridgeError.invalid("账号不存在")
        AccountStore.setCurrent(context, account.phone)
    }

    override suspend fun checkLoginStatus(accountId: String) = withContext(Dispatchers.IO) {
        // moved from AccountsActivity.kt:112-133（checkLogins，网络探测 + LoginStatusStore.record）
        val account = accountById(context, accountId) ?: return@withContext
        listOf(false, true).forEach { app ->
            val token = (if (app) account.appToken else account.token).orEmpty()
            if (token.isBlank()) return@forEach
            val callback = IlifeApi.JsonCallback { json, _ ->
                // 传输失败（json==null）不写状态：一次超时不应该把「有效」改成「检测失败」。
                if (json == null) return@JsonCallback
                val current = AccountStore.get(context, account.phone) ?: return@JsonCallback
                if ((if (app) current.appToken else current.token) != token) return@JsonCallback
                val validity = TokenValidity.from(json)
                // 状态没有变化时不 record，避免事件流反复触发列表重载。
                if (LoginStatusStore.status(current, app) != validity) {
                    LoginStatusStore.record(current, app, validity)
                }
            }
            if (app) {
                awaitJson { IlifeApi.accountStatWithToken(token, account.uid, callback) }
            } else {
                awaitJson { IlifeApi.missionLstWithToken(token, false, callback) }
            }
        }
    }

    override suspend fun deleteAccount(accountId: String) = withContext(Dispatchers.IO) {
        // moved from AccountsActivity.kt:86（onDelete，AccountStore.remove）
        val account = accountById(context, accountId) ?: return@withContext
        // 接水中删除当前账号会让 WaterService 的会话失去账号凭据：
        // 停止会报“请先完成设备登录”，会话一直占着直到 10 分钟到期。
        val activeKey = WaterControlState.state.value?.accountKey
        val accountKey = account.phone?.takeIf(String::isNotBlank) ?: account.uid
        if (!activeKey.isNullOrBlank() && activeKey == accountKey) {
            throw BridgeError.invalid("请先停止接水，再删除账号")
        }
        AccountStore.remove(context, account.phone)
    }

    override suspend fun copyTokenToClipboard(accountId: String, app: Boolean) = withContext(Dispatchers.IO) {
        // moved from AccountsActivity.kt:135-140（copySensitive，敏感凭据在 Kotlin 侧复制，token 不进 DTO）
        val account = accountById(context, accountId) ?: throw BridgeError.invalid("账号不存在")
        val token = if (app) account.appToken.orEmpty() else account.token.orEmpty()
        if (token.isBlank()) throw BridgeError.invalid("未登录")
        val clip = ClipData.newPlainText("sensitive credential", token)
        clip.description.extras = PersistableBundle().apply { putBoolean("android.content.extra.IS_SENSITIVE", true) }
        val manager = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
            ?: throw BridgeError.unknown("无法访问剪贴板")
        manager.setPrimaryClip(clip)
    }

    override suspend fun clearLegacyPointsToken(accountId: String) = withContext(Dispatchers.IO) {
        val account = accountById(context, accountId) ?: throw BridgeError.invalid("账号不存在")
        val latest = AccountStore.get(context, account.phone) ?: account
        latest.token = ""
        AccountStore.addOrUpdateKeepingCurrent(context, latest)
    }

    private fun accountTitle(account: Account): String =
        account.name?.takeIf { it.isNotBlank() }
            ?: account.phone?.takeIf { it.isNotBlank() }?.let(::maskPhone)
            ?: "已登录账户"

    private fun accountSummary(account: Account, isCurrent: Boolean): AccountSummary {
        // moved from AccountsScreen.kt:67-71（pointsLoginLabel）+ AccountInfoRow 登录状态标签
        val appStatus = LoginStatusStore.status(account, true)
        val alipayStatus = LoginStatusStore.status(account, false)
        return AccountSummary(
            accountId = accountIdOf(account.phone.orEmpty()),
            maskedPhone = maskPhone(account.phone.orEmpty()),
            title = accountTitle(account),
            isCurrent = isCurrent,
            appLoginStatus = if (account.appToken.isNotBlank()) appStatus.label else "未登录",
            alipayLoginStatus = when {
                account.token.isNotBlank() -> alipayStatus.label
                account.appToken.isNotBlank() -> "随用水登录可用"
                else -> "未登录"
            },
            deviceSummary = account.rememberedDevices()
                .takeIf { it.isNotEmpty() }
                ?.let { "${it.size} 台设备" }
                ?: "暂无设备",
            hasAppToken = account.hasAppToken(),
            hasLegacyPointsToken = account.token.isNotBlank()
        )
    }

    private fun mapDashboard(
        state: DashboardSummaryUiState,
        maskedAccountTitle: String,
        pointsKnown: Boolean,
        pointsEnabled: Boolean
    ): DashboardSummary {
        val usage = state.usage
        return DashboardSummary(
            accountTitle = maskedAccountTitle,
            accountSubtitle = state.accountSubtitle,
            scoreTitle = state.scoreTitle,
            scoreSubtitle = state.scoreSubtitle,
            hasAccount = state.hasAccount,
            hasAppToken = state.hasAppToken,
            hasDevices = state.hasDevices,
            accountCount = state.accountCount.toLong(),
            devices = state.devices.map {
                DeviceInfo(
                    id = it.id,
                    name = it.name,
                    // dashboard 是设备同步失败时的本地回退视图，不携带别名；
                    // 正常设备列表由 DeviceApi.syncFavoriteDevices 带 alias。
                    alias = "",
                    isControlCenterDevice = it.isControlCenterDevice
                )
            },
            usage = UsageSummary(
                todayCostText = usage.todayCostText,
                monthCostText = usage.monthCostText,
                yearCostText = usage.yearCostText,
                todayWaterText = usage.todayWaterText,
                monthWaterText = usage.monthWaterText,
                yearWaterText = usage.yearWaterText,
                syncNote = usage.syncNote,
                showWaterEstimate = usage.showWaterEstimate
            ),
            appLoginStatusText = state.appLoginStatusText,
            alipayLoginStatusText = state.alipayLoginStatusText,
            pointsKnown = pointsKnown,
            pointsEnabled = pointsEnabled
        )
    }
}
