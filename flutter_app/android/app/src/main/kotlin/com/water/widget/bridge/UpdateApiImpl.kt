package com.water.widget.bridge

import android.content.Context
import com.water.widget.AppUpdateClient
import com.water.widget.AutoUpdateCheck
import com.water.widget.BuildConfig
import com.water.widget.bridge.pigeon.AutoUpdateCheckEnum
import com.water.widget.bridge.pigeon.UpdateApi
import com.water.widget.bridge.pigeon.UpdateCheckResult
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONException
import java.io.IOException

/** B-027/B-028：检查更新、更新策略。 */
class UpdateApiImpl(private val context: Context) : UpdateApi {

    private val preferences get() = context.getSharedPreferences("app_updates", 0)

    override suspend fun checkUpdate(): UpdateCheckResult = withContext(Dispatchers.IO) {
        // moved from AppUpdateViewModel.kt:39-59（check）+ 61-63（showFailure）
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
        result
    }

    override suspend fun readUpdatePolicy(): AutoUpdateCheckEnum = withContext(Dispatchers.IO) {
        // moved from AppUpdateViewModel.kt:24-27（policy 读取）
        val policy = AutoUpdateCheck.entries.firstOrNull { it.name == preferences.getString("policy", null) }
            ?: AutoUpdateCheck.DAILY
        policy.toPigeon()
    }

    override suspend fun setUpdatePolicy(policy: AutoUpdateCheckEnum) = withContext(Dispatchers.IO) {
        // moved from AppUpdateViewModel.kt:30-33（setPolicy）
        preferences.edit().putString("policy", policy.toCore().name).apply()
    }
}
