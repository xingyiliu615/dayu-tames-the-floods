package com.dayu.zhishui.bridge

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import com.dayu.zhishui.Account
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.DeviceIdParser
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.TokenValidity
import com.dayu.zhishui.WaterBillParser
import com.dayu.zhishui.WaterControlState
import com.dayu.zhishui.WaterService
import com.dayu.zhishui.bridge.pigeon.DeviceAddResult
import com.dayu.zhishui.bridge.pigeon.DeviceApi
import com.dayu.zhishui.bridge.pigeon.DeviceInfo
import com.dayu.zhishui.bridge.pigeon.DeviceInspection
import com.dayu.zhishui.bridge.pigeon.DeviceStartResult
import com.dayu.zhishui.bridge.pigeon.DeviceStopOutcomeEnum
import com.dayu.zhishui.bridge.pigeon.DeviceStopResult
import com.dayu.zhishui.bridge.pigeon.WaterStartResultEnum
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** B-007~B-013：设备同步、增删改、默认设备、启停。 */
class DeviceApiImpl(
    private val context: Context,
    /** 通知动作等非 Activity 场景没有权限弹窗，传 null 即可；只有 startDevice 会用到。 */
    private val permissions: BridgePermissions? = null
) : DeviceApi {

    override suspend fun syncFavoriteDevices(): List<DeviceInfo> = withContext(Dispatchers.IO) {
        // moved from ConfigActivity.kt:431-459（fetchDevices）+ 461-508（applyDeviceSyncResult）
        val captured = AccountStore.getCurrent(context)
        if (captured == null || (!captured.hasToken() && !captured.hasAppToken())) {
            throw BridgeError.invalid("请先登录")
        }
        val useApp = captured.hasAppToken()
        val token = if (useApp) captured.appToken else captured.token
        val (json, err) = awaitJson { IlifeApi.masterWithToken(token, useApp, it) }
        if (json == null) throw BridgeError.network("同步失败：${err ?: "未知错误"}")
        val code = json.optInt("code", -999)
        when {
            code == -99 -> throw BridgeError.authExpired(
                TokenValidity.expiredMessage(json, captured.hasAppToken()) ?: "登录状态已失效"
            )
            code != 0 -> throw BridgeError.unknown("同步失败：code=$code")
        }
        // 使用最新本地账户，保留同步期间新增的设备、别名和默认选择。
        val account = AccountStore.get(context, captured.phone) ?: return@withContext emptyList()
        val favos = json.optJSONObject("data")?.optJSONArray("favos")
        val devices = mutableListOf<Pair<String, String>>()
        if (favos != null) {
            for (index in 0 until favos.length()) {
                favos.optJSONObject(index)?.let { device ->
                    device.optString("id", "").takeIf(String::isNotBlank)?.let { id ->
                        devices += id to device.optString("name", "")
                    }
                }
            }
        }
        val selectedDevice = account.selectedDeviceId()
        devices.asReversed().forEach { (id, name) -> account.rememberDevice(id, name) }
        (selectedDevice.takeIf(String::isNotBlank) ?: devices.firstOrNull()?.first)
            ?.let(account::selectDevice)
        // A2：扫码/手动添加的设备不在收藏列表时，从最近账单详情回填服务端设备名。
        // 账单详情带 dev.name（列表通常为空）；只对缺名设备最多查 3 条，避免每次刷新都发大量请求。
        backfillMissingDeviceNames(account, captured.appToken.ifBlank { token })
        AccountStore.addOrUpdateKeepingCurrent(context, account)
        toDeviceInfos(account)
    }

    private suspend fun backfillMissingDeviceNames(account: Account, billToken: String) {
        if (billToken.isBlank()) return
        val missing = account.rememberedDevices().filter { id ->
            account.deviceAliases[id].isNullOrBlank() && account.deviceNames[id].isNullOrBlank()
        }.take(3)
        if (missing.isEmpty()) return
        val (list, _) = awaitJson { IlifeApi.billListWithToken(billToken, it) }
        val records = list?.optJSONArray("data") ?: return
        var fetched = 0
        for (index in 0 until records.length()) {
            if (fetched >= 3) break
            val bill = records.optJSONObject(index) ?: continue
            if (bill.optInt("type") != 91 || bill.optInt("status") != 3) continue
            val did = bill.optJSONObject("dev")?.optString("id").orEmpty()
            // 账单列表的 dev.id 经常为空，只有详情才带 id/name；不能因为列表缺 id 就跳过。
            if (did.isNotBlank() && did !in missing) continue
            val billId = bill.optString("id")
            if (billId.isBlank()) continue
            val (detail, _) = awaitJson { IlifeApi.exchangeBillWithToken(billToken, billId, it) }
            val dev = detail?.optJSONObject("data")?.optJSONObject("bill")?.optJSONObject("dev")
            val id = dev?.optString("id").orEmpty()
            val name = dev?.optString("name").orEmpty()
            if (id.isNotBlank() && name.isNotBlank() && id in missing) {
                account.rememberDevice(id, name)
            }
            fetched++
        }
    }

    private fun toDeviceInfos(account: Account): List<DeviceInfo> =
        account.rememberedDevices().map { id ->
            DeviceInfo(
                id = id,
                name = account.deviceDisplayName(id),
                alias = account.deviceAliases[id].orEmpty(),
                isControlCenterDevice = id == account.selectedDeviceId()
            )
        }

    override suspend fun inspectDevice(rawDeviceId: String): DeviceInspection = withContext(Dispatchers.IO) {
        // 解析与重复判断都沿用核心 DeviceIdParser / AccountStore，Dart 不复制规则。
        val normalized = DeviceIdParser.normalize(rawDeviceId)
        if (normalized.isBlank()) {
            return@withContext DeviceInspection("", false, false, "请输入有效的设备编号")
        }
        val account = AccountStore.getCurrent(context)
            ?: return@withContext DeviceInspection("", false, false, "请先登录账户后再添加设备")
        val duplicate = account.rememberedDevices().contains(normalized)
        DeviceInspection(normalized, true, duplicate, "")
    }

    override suspend fun addDevice(rawDeviceId: String): DeviceAddResult = withContext(Dispatchers.IO) {
        // moved from DeviceAddActivity.kt:72-88（saveDevice）
        val account = AccountStore.getCurrent(context)
        if (account == null) throw BridgeError.invalid("请先登录账户后再添加设备")
        val normalized = DeviceIdParser.normalize(rawDeviceId)
        if (normalized.isBlank()) throw BridgeError.invalid("请输入有效的设备编号")
        account.selectDevice(normalized)
        AccountStore.updateCurrent(context, account)
        WidgetRefresh.request(context)
        // A1：把设备同步加入服务端收藏，下次 /ui/app/master 才会返回官方设备名。
        // 失败不阻断本地添加；名称仍可由账单详情回填（A2）。
        val (_, favoriteError) = awaitText { IlifeApi.deviceFavorite(context, normalized, false, it) }
        // 无论收藏调用是否报错都同步一次：设备可能本来就在收藏里，服务端会返回 name。
        runCatching { syncFavoriteDevices() }
        val current = AccountStore.getCurrent(context)
        val officialName = current?.deviceNames?.get(normalized).orEmpty()
        WidgetRefresh.request(context)
        return@withContext if (favoriteError == null || officialName.isNotBlank()) {
            DeviceAddResult(true, "设备已保存，并已同步到官方收藏")
        } else {
            DeviceAddResult(false, "设备已保存；官方收藏未同步，名称可能稍后同步")
        }
    }

    override suspend fun editDeviceAlias(deviceId: String, alias: String) = withContext(Dispatchers.IO) {
        // moved from ConfigActivity.kt:381-388（editDevice）
        val account = AccountStore.getCurrent(context)
        if (account == null || deviceId.isBlank()) return@withContext
        account.setDeviceAlias(deviceId, alias)
        AccountStore.updateCurrent(context, account)
    }

    override suspend fun removeDevice(deviceId: String): String = withContext(Dispatchers.IO) {
        // moved from ConfigActivity.kt:390-409（removeDevice）
        val account = AccountStore.getCurrent(context)
        if (account == null || deviceId.isBlank()) return@withContext ""
        if (WaterControlState.state.value?.deviceId == deviceId) {
            throw BridgeError.invalid("请先停止接水，再移除设备")
        }
        account.forgetDevice(deviceId)
        AccountStore.updateCurrent(context, account)
        WidgetRefresh.request(context)
        val (_, err) = awaitText { IlifeApi.deviceFavorite(context, deviceId, true, it) }
        if (err != null) return@withContext "本地已移除，服务器收藏未同步"
        "设备已从本地移除"
    }

    override suspend fun selectControlCenterDevice(deviceId: String) = withContext(Dispatchers.IO) {
        // moved from ConfigActivity.kt:411-423（selectControlCenterDevice）
        val account = AccountStore.getCurrent(context)
        if (account == null || deviceId.isBlank()) return@withContext
        if (account.selectedDeviceId() == deviceId) throw BridgeError.invalid("已是控制中心默认设备")
        account.selectDevice(deviceId)
        AccountStore.updateCurrent(context, account)
        WidgetRefresh.request(context)
    }

    override suspend fun startDevice(deviceId: String): DeviceStartResult {
        // moved from ConfigActivity.kt:510-543（startDevice）
        val account = AccountStore.getCurrent(context)
        if (account == null) return DeviceStartResult(WaterStartResultEnum.FAILED, "请先登录")
        if (!account.hasAppToken()) {
            return DeviceStartResult(WaterStartResultEnum.FAILED, "请用同一手机号再次短信登录")
        }
        if (deviceId.isBlank()) return DeviceStartResult(WaterStartResultEnum.FAILED, "请先选择设备")
        val result = withContext(Dispatchers.Main) {
            WaterService.start(context, deviceId, AppWidgetManager.INVALID_APPWIDGET_ID)
        }
        // moved from ConfigActivity.kt:116（runWithNotificationPermission { startDevice(...) }）：
        // 先启动再申请通知权限，STARTED / ALREADY_RUNNING 都申请，FAILED 不申请。
        if (result != WaterService.StartResult.FAILED) {
            withContext(Dispatchers.Main) { permissions?.requestNotificationsIfNeeded() }
        }
        return when (result) {
            WaterService.StartResult.STARTED -> DeviceStartResult(WaterStartResultEnum.STARTED, "")
            WaterService.StartResult.ALREADY_RUNNING ->
                DeviceStartResult(WaterStartResultEnum.ALREADY_RUNNING, "已有接水会话正在监测，请勿重复启动")
            WaterService.StartResult.FAILED ->
                DeviceStartResult(WaterStartResultEnum.FAILED, "设备启动失败，请稍后重试")
        }
    }

    override suspend fun stopDevice(deviceId: String): DeviceStopResult = withContext(Dispatchers.IO) {
        // moved from DashboardViewModel.kt:107-135（stopDevice）
        val account = AccountStore.getCurrent(context)
        if (account == null || !account.hasAppToken()) {
            return@withContext DeviceStopResult(
                DeviceStopOutcomeEnum.LOGIN_EXPIRED,
                "请先完成设备登录"
            )
        }
        if (deviceId.isBlank()) {
            return@withContext DeviceStopResult(DeviceStopOutcomeEnum.NOT_MONITORING, "请先选择设备")
        }
        if (WaterService.isStarting()) {
            return@withContext DeviceStopResult(
                DeviceStopOutcomeEnum.NOT_MONITORING,
                "设备正在启动，请稍后再停止"
            )
        }
        val current = WaterControlState.state.value
            ?: return@withContext DeviceStopResult(
                DeviceStopOutcomeEnum.NOT_MONITORING,
                "当前没有进行中的接水监测"
            )
        val accountKey = account.phone?.takeIf(String::isNotBlank) ?: account.uid
        if (current.deviceId != deviceId || current.accountKey != accountKey) {
            return@withContext DeviceStopResult(
                DeviceStopOutcomeEnum.NOT_MONITORING,
                "本机接水监测属于另一个账号或设备"
            )
        }
        val token = account.appToken
        val (_, err) = awaitText { IlifeApi.devEndWithToken(token, deviceId, it) }
        // 收尾不依赖页面生命周期：成功停止后仍应查询本次账单。
        if (err == null) {
            withContext(Dispatchers.Main) { WaterService.queryAfterManualStop(context, current.reservationId) }
            return@withContext DeviceStopResult(
                DeviceStopOutcomeEnum.STOPPED,
                "停止请求已发送，请等待设备结束与账单结算"
            )
        }
        val outcome = when {
            err.contains("登录") || err.contains("验证") || err.contains("失效") -> DeviceStopOutcomeEnum.LOGIN_EXPIRED
            err.contains("未能确认") || err.contains("网络") || err.contains("超时") -> DeviceStopOutcomeEnum.NETWORK
            else -> DeviceStopOutcomeEnum.SERVER_REJECTED
        }
        DeviceStopResult(outcome, err)
    }

    override suspend fun forceEndMonitoring() = withContext(Dispatchers.IO) {
        val session = WaterControlState.state.value ?: return@withContext
        // 复用现有 STOP_MONITORING 分支：释放 reservation、停止前台服务、清除运行态；
        // 不发送 /dev/end，页面必须二次确认并说明“设备可能仍在出水”。
        context.startService(
            Intent(context, WaterService::class.java)
                .setAction(WaterService.ACTION_STOP_MONITORING)
                .putExtra(WaterService.EXTRA_RESERVATION_ID, session.reservationId)
        )
    }

    /**
     * P15：应用回前台时核对一次服务端是否已经生成本次接水的完成账单。
     *
     * 厂商省电策略可能杀掉 WaterService，导致进程内 WaterControlState 一直停在“接水中”；
     * 这里只读账单列表，发现本次设备在会话开始后已有 status=3 的完成账单时，复用
     * STOP_MONITORING 清掉本机运行态（不发送 /dev/end，不影响设备）。
     * 没有会话/无 token/网络失败时返回 false，绝不误清仍在出水的会话。
     */
    override suspend fun reconcileWaterSession(): Boolean = withContext(Dispatchers.IO) {
        val session = WaterControlState.state.value ?: return@withContext false
        val account = AccountStore.getCurrent(context) ?: return@withContext false
        val token = account.appToken?.takeIf { it.isNotBlank() } ?: return@withContext false
        val (json, err) = awaitJson { IlifeApi.billListWithToken(token, it) }
        if (err != null || json == null) return@withContext false
        val completed = try {
            WaterBillParser.candidateIds(
                billJson = json,
                sinceMillis = session.startedAtMillis,
                excludedRecordKeys = emptySet(),
                expectedDeviceId = session.deviceId,
                statuses = setOf(3)
            )
        } catch (_: Exception) {
            emptyList()
        }
        if (completed.isEmpty()) return@withContext false
        context.startService(
            Intent(context, WaterService::class.java)
                .setAction(WaterService.ACTION_STOP_MONITORING)
                .putExtra(WaterService.EXTRA_RESERVATION_ID, session.reservationId)
        )
        true
    }
}
