package com.dayu.zhishui.bridge

import android.appwidget.AppWidgetManager
import android.content.Context
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.DeviceIdParser
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.TokenValidity
import com.dayu.zhishui.WaterControlState
import com.dayu.zhishui.WaterService
import com.dayu.zhishui.bridge.pigeon.DeviceApi
import com.dayu.zhishui.bridge.pigeon.DeviceInfo
import com.dayu.zhishui.bridge.pigeon.DeviceInspection
import com.dayu.zhishui.bridge.pigeon.DeviceStartResult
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
        val favos = json.optJSONObject("data")?.optJSONArray("favos")
        if (favos == null || favos.length() == 0) return@withContext toDeviceInfos(captured)
        // 使用最新本地账户，保留同步期间新增的设备、别名和默认选择。
        val account = AccountStore.get(context, captured.phone) ?: return@withContext emptyList()
        val devices = mutableListOf<Pair<String, String>>()
        for (index in 0 until favos.length()) {
            favos.optJSONObject(index)?.let { device ->
                device.optString("id", "").takeIf(String::isNotBlank)?.let { id ->
                    devices += id to device.optString("name", "")
                }
            }
        }
        val selectedDevice = account.selectedDeviceId()
        devices.asReversed().forEach { (id, name) -> account.rememberDevice(id, name) }
        (selectedDevice.takeIf(String::isNotBlank) ?: devices.firstOrNull()?.first)
            ?.let(account::selectDevice)
        AccountStore.addOrUpdateKeepingCurrent(context, account)
        toDeviceInfos(account)
    }

    private fun toDeviceInfos(account: com.dayu.zhishui.Account): List<DeviceInfo> =
        account.rememberedDevices().map { id ->
            DeviceInfo(id = id, name = account.deviceDisplayName(id), isControlCenterDevice = id == account.selectedDeviceId())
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

    override suspend fun addDevice(rawDeviceId: String) = withContext(Dispatchers.IO) {
        // moved from DeviceAddActivity.kt:72-88（saveDevice）
        val account = AccountStore.getCurrent(context)
        if (account == null) throw BridgeError.invalid("请先登录账户后再添加设备")
        val normalized = DeviceIdParser.normalize(rawDeviceId)
        if (normalized.isBlank()) throw BridgeError.invalid("请输入有效的设备编号")
        account.selectDevice(normalized)
        AccountStore.updateCurrent(context, account)
        WidgetRefresh.request(context)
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

    override suspend fun stopDevice(deviceId: String): String = withContext(Dispatchers.IO) {
        // moved from DashboardViewModel.kt:107-135（stopDevice）
        val account = AccountStore.getCurrent(context)
        val error = when {
            account == null || !account.hasAppToken() -> "请先完成设备登录"
            deviceId.isBlank() -> "请先选择设备"
            WaterService.isStarting() -> "设备正在启动，请稍后再停止"
            else -> null
        }
        if (error != null) throw BridgeError.invalid(error)
        val current = WaterControlState.state.value ?: return@withContext ""
        val accountKey = account!!.phone?.takeIf(String::isNotBlank) ?: account.uid
        if (current.deviceId != deviceId || current.accountKey != accountKey) return@withContext ""
        val token = account.appToken
        val (_, err) = awaitText { IlifeApi.devEndWithToken(token, deviceId, it) }
        // 收尾不依赖页面生命周期：成功停止后仍应查询本次账单。
        if (err == null) {
            withContext(Dispatchers.Main) { WaterService.queryAfterManualStop(context, current.reservationId) }
        }
        err ?: ""
    }
}
