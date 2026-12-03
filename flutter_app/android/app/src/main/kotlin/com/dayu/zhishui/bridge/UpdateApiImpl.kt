package com.dayu.zhishui.bridge

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.dayu.zhishui.AppUpdateClient
import com.dayu.zhishui.AutoUpdateCheck
import com.dayu.zhishui.BuildConfig
import com.dayu.zhishui.bridge.pigeon.AutoCheckResult
import com.dayu.zhishui.bridge.pigeon.AutoUpdateCheckEnum
import com.dayu.zhishui.bridge.pigeon.FlutterError
import com.dayu.zhishui.bridge.pigeon.UpdateApi
import com.dayu.zhishui.bridge.pigeon.UpdateCheckResult
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONException
import java.io.IOException

/** B-027/B-028：检查更新、更新策略、应用版本与外部链接。 */
class UpdateApiImpl(private val context: Context) : UpdateApi {

    private val preferences get() = context.getSharedPreferences("app_updates", 0)

    override suspend fun checkUpdate(): UpdateCheckResult = withContext(Dispatchers.IO) {
        // moved from AppUpdateViewModel.kt:39-59（check）+ 61-63（showFailure）
        performCheck()
    }

    override suspend fun checkUpdateIfDue(): AutoCheckResult = withContext(Dispatchers.IO) {
        // moved from AppUpdateViewModel.kt:35-37（checkAutomatically）+ AppUpdates.kt:17-18（isDue）
        val policy = readPolicy()
        if (!policy.isDue(System.currentTimeMillis(), preferences.getLong("last_attempt", 0L))) {
            return@withContext AutoCheckResult(checked = false, result = null)
        }
        // 自动检查失败保持静默：原实现 manual=false 时不弹 message，只把状态改成“检查失败，可点击重试”。
        val result = try {
            performCheck()
        } catch (_: FlutterError) {
            null
        }
        AutoCheckResult(checked = true, result = result)
    }

    override suspend fun readUpdatePolicy(): AutoUpdateCheckEnum = withContext(Dispatchers.IO) {
        readPolicy().toPigeon()
    }

    override suspend fun setUpdatePolicy(policy: AutoUpdateCheckEnum) = withContext(Dispatchers.IO) {
        // moved from AppUpdateViewModel.kt:30-33（setPolicy）
        preferences.edit().putString("policy", policy.toCore().name).apply()
    }

    override suspend fun appVersion(): String = BuildConfig.VERSION_NAME

    override suspend fun openExternalUrl(url: String) = withContext(Dispatchers.Main) {
        // moved from ConfigActivity.kt:151-157（openWebsite）
        val uri = Uri.parse(url)
        val scheme = uri.scheme?.lowercase()
        if (scheme != "https" && scheme != "http") {
            throw BridgeError.invalid("只支持打开 http(s) 链接")
        }
        try {
            context.startActivity(
                Intent(Intent.ACTION_VIEW, uri).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (_: ActivityNotFoundException) {
            throw BridgeError.unknown("没有可打开网页的应用，请先安装浏览器")
        }
    }

    private fun readPolicy(): AutoUpdateCheck =
        // moved from AppUpdateViewModel.kt:24-27（policy 读取）
        AutoUpdateCheck.entries.firstOrNull { it.name == preferences.getString("policy", null) }
            ?: AutoUpdateCheck.DAILY

    private fun performCheck(): UpdateCheckResult {
        preferences.edit().putLong("last_attempt", System.currentTimeMillis()).apply()
        val release = try {
            AppUpdateClient.latest()
        } catch (error: IOException) {
            throw BridgeError.network(error.message ?: "网络连接失败，请稍后重试")
        } catch (error: JSONException) {
            throw BridgeError.unknown("更新信息格式异常，请稍后重试")
        }
        val newer = release.isNewerThan(BuildConfig.VERSION_NAME)
        val result = UpdateCheckResult(
            status = if (newer) "发现新版本 v${release.version}" else "已是最新正式版",
            message = if (!newer) "当前已是最新正式版（v${BuildConfig.VERSION_NAME}）" else "",
            availableVersion = if (newer) release.version else "",
            notes = if (newer) release.notes else "",
            url = if (newer) release.url else ""
        )
        UpdateStatusBus.emit(result)
        return result
    }
}
