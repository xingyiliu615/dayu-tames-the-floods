package com.dayu.zhishui.bridge

import android.content.Context
import android.content.Intent
import android.content.ActivityNotFoundException
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import com.dayu.zhishui.AppRelease
import com.dayu.zhishui.AppUpdateClient
import com.dayu.zhishui.AutoUpdateCheck
import com.dayu.zhishui.BuildConfig
import com.dayu.zhishui.FetchResult
import com.dayu.zhishui.UpdateSource
import com.dayu.zhishui.bridge.pigeon.AutoCheckResult
import com.dayu.zhishui.bridge.pigeon.AutoUpdateCheckEnum
import com.dayu.zhishui.bridge.pigeon.FlutterError
import com.dayu.zhishui.bridge.pigeon.UpdateApi
import com.dayu.zhishui.bridge.pigeon.UpdateCheckResult
import com.dayu.zhishui.bridge.pigeon.UpdateDownloadState
import com.dayu.zhishui.bridge.pigeon.UpdateSourceEnum
import com.dayu.zhishui.compareVersions
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.IOException

/** B-027/B-028：双源检查更新、更新策略/来源、应用内下载与系统安装。 */
class UpdateApiImpl(private val context: Context) : UpdateApi {

    private val preferences get() = context.getSharedPreferences("app_updates", 0)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    /**
     * 本次进程启动时刻。“每次打开应用时”以冷启动为一次：
     * 只要上次检查发生在上一次进程里，就重新检查；同一次启动内回前台不重复请求。
     */
    private val processStartedAt = System.currentTimeMillis()

    @Volatile
    private var downloadJob: Job? = null

    @Volatile
    private var downloadedFile: File? = null

    @Volatile
    private var downloadedVersion: String = ""

    override suspend fun checkUpdate(): UpdateCheckResult = withContext(Dispatchers.IO) {
        preferences.edit().putLong("last_attempt", System.currentTimeMillis()).apply()
        performCheck(readSource())
    }

    override suspend fun checkUpdateIfDue(): AutoCheckResult = withContext(Dispatchers.IO) {
        if (!hasNetwork()) return@withContext AutoCheckResult(checked = false, result = null)
        val policy = readPolicy()
        val lastAttempt = preferences.getLong("last_attempt", 0L)
        // ON_OPEN 每次冷启动检查一次；DAILY/WEEKLY 仍按 24 小时/7 天下限。
        val due = if (policy == AutoUpdateCheck.ON_OPEN) {
            lastAttempt < processStartedAt
        } else {
            policy.isDue(System.currentTimeMillis(), lastAttempt)
        }
        if (!due) {
            return@withContext AutoCheckResult(checked = false, result = null)
        }
        preferences.edit().putLong("last_attempt", System.currentTimeMillis()).apply()
        // 自动检查失败保持静默：原实现 manual=false 时不弹 message，只把状态改成“检查失败，可点击重试”。
        val result = try {
            performCheck(readSource())
        } catch (_: FlutterError) {
            null
        }
        AutoCheckResult(checked = true, result = result)
    }

    override suspend fun readUpdatePolicy(): AutoUpdateCheckEnum = withContext(Dispatchers.IO) {
        readPolicy().toPigeon()
    }

    override suspend fun setUpdatePolicy(policy: AutoUpdateCheckEnum) = withContext(Dispatchers.IO) {
        preferences.edit().putString("policy", policy.toCore().name).apply()
    }

    override suspend fun readUpdateSource(): UpdateSourceEnum = withContext(Dispatchers.IO) {
        readSource().toPigeon()
    }

    override suspend fun setUpdateSource(source: UpdateSourceEnum) = withContext(Dispatchers.IO) {
        preferences.edit().putString("source", source.toCore().name).apply()
    }

    override suspend fun startUpdateDownload(apkUrl: String, sha256Url: String, version: String) =
        withContext(Dispatchers.IO) {
            downloadJob?.cancel()
            downloadedFile?.delete()
            downloadedFile = null
            downloadedVersion = version
            emitDownload(active = true, phase = "downloading", progress = 0, message = "", version = version)
            downloadJob = scope.launch {
                try {
                    val file = UpdateDownloader.download(context, apkUrl, sha256Url, version) { progress ->
                        emitDownload(
                            active = true,
                            phase = "downloading",
                            progress = progress,
                            message = "",
                            version = version,
                        )
                    }
                    downloadedFile = file
                    emitDownload(active = false, phase = "ready", progress = 100, message = "", version = version)
                } catch (cancelled: CancellationException) {
                    emitDownload(active = false, phase = "cancelled", progress = 0, message = "已取消下载", version = version)
                    throw cancelled
                } catch (error: Throwable) {
                    emitDownload(
                        active = false,
                        phase = "failed",
                        progress = 0,
                        message = error.message ?: "下载失败，请重试",
                        version = version,
                    )
                }
            }
            Unit
        }

    override suspend fun cancelUpdateDownload() = withContext(Dispatchers.IO) {
        UpdateDownloader.cancel()
        downloadJob?.cancel()
        downloadJob = null
        emitDownload(
            active = false,
            phase = "cancelled",
            progress = 0,
            message = "已取消下载",
            version = downloadedVersion,
        )
    }

    override suspend fun installUpdate() = withContext(Dispatchers.Main) {
        val file = downloadedFile
        if (file == null || !file.isFile) {
            throw BridgeError.invalid("没有可安装的更新，请重新下载")
        }
        try {
            UpdateDownloader.install(context, file)
        } catch (error: IOException) {
            throw BridgeError.invalid(error.message ?: "无法打开系统安装器")
        }
        emitDownload(active = false, phase = "installed", progress = 100, message = "已打开系统安装器", version = downloadedVersion)
        // 系统安装器读取文件需要时间；10 分钟后清理，若进程结束则由下次启动的 cleanup 处理。
        scope.launch {
            delay(10 * 60 * 1000L)
            file.delete()
        }
        Unit
    }

    override suspend fun clearUpdateCache() = withContext(Dispatchers.IO) {
        downloadedFile?.delete()
        downloadedFile = null
        downloadedVersion = ""
        File(context.cacheDir, "updates").deleteRecursively()
        Unit
    }

    override suspend fun openInstallPermissionSettings() = withContext(Dispatchers.Main) {
        UpdateDownloader.openInstallPermissionSettings(context)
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
        AutoUpdateCheck.entries.firstOrNull { it.name == preferences.getString("policy", null) }
            ?: AutoUpdateCheck.ON_OPEN

    private fun readSource(): UpdateSource =
        UpdateSource.entries.firstOrNull { it.name == preferences.getString("source", null) }
            ?: UpdateSource.GITEE

    private fun performCheck(source: UpdateSource): UpdateCheckResult {
        val release = try {
            fetchBest(source)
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
            url = if (newer) release.pageUrl else "",
            downloadUrl = if (newer) release.apkUrl else "",
            sha256Url = if (newer) release.sha256Url else "",
            source = release.source.name.lowercase(),
        )
        UpdateStatusBus.emit(result)
        return result
    }

    private fun fetchBest(source: UpdateSource): AppRelease {
        if (source != UpdateSource.AUTO) return fetchWithCache(source)
        val releases = mutableListOf<AppRelease>()
        for (candidate in listOf(UpdateSource.GITHUB, UpdateSource.GITEE)) {
            try {
                releases += fetchWithCache(candidate)
            } catch (_: IOException) {
                // 单源失败不阻断另一源；两源都失败时统一报错。
            } catch (_: JSONException) {
                // 单源响应格式异常同样不阻断另一源。
            }
        }
        if (releases.isEmpty()) {
            throw IOException("无法获取更新，请检查网络或稍后重试")
        }
        return releases.maxWithOrNull { left, right -> compareVersions(left.version, right.version) }!!
    }

    private fun fetchWithCache(source: UpdateSource): AppRelease {
        val etagKey = "etag_${source.name.lowercase()}"
        val jsonKey = "json_${source.name.lowercase()}"
        return when (val result = AppUpdateClient.fetch(source, preferences.getString(etagKey, null))) {
            is FetchResult.Fresh -> {
                preferences.edit()
                    .putString(etagKey, result.etag)
                    .putString(jsonKey, result.rawJson)
                    .apply()
                result.release
            }
            FetchResult.NotModified -> {
                val raw = preferences.getString(jsonKey, null)
                    ?: throw IOException("更新缓存已失效，请重试")
                AppRelease.fromJson(JSONObject(raw), source)
            }
        }
    }

    private fun hasNetwork(): Boolean {
        val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return true
        val network = manager.activeNetwork ?: return false
        val capabilities = manager.getNetworkCapabilities(network) ?: return false
        return capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    private fun emitDownload(
        active: Boolean,
        phase: String,
        progress: Int,
        message: String,
        version: String,
    ) {
        UpdateDownloadBus.emit(
            UpdateDownloadState(
                active = active,
                phase = phase,
                progress = progress.toLong(),
                message = message,
                version = version,
            )
        )
    }

    private fun UpdateSource.toPigeon(): UpdateSourceEnum = when (this) {
        UpdateSource.AUTO -> UpdateSourceEnum.AUTO
        UpdateSource.GITHUB -> UpdateSourceEnum.GITHUB
        UpdateSource.GITEE -> UpdateSourceEnum.GITEE
    }

    private fun UpdateSourceEnum.toCore(): UpdateSource = when (this) {
        UpdateSourceEnum.AUTO -> UpdateSource.AUTO
        UpdateSourceEnum.GITHUB -> UpdateSource.GITHUB
        UpdateSourceEnum.GITEE -> UpdateSource.GITEE
    }

    private fun AutoUpdateCheck.toPigeon(): AutoUpdateCheckEnum = when (this) {
        AutoUpdateCheck.OFF -> AutoUpdateCheckEnum.OFF
        AutoUpdateCheck.ON_OPEN -> AutoUpdateCheckEnum.ON_OPEN
        AutoUpdateCheck.DAILY -> AutoUpdateCheckEnum.DAILY
        AutoUpdateCheck.WEEKLY -> AutoUpdateCheckEnum.WEEKLY
    }

    private fun AutoUpdateCheckEnum.toCore(): AutoUpdateCheck = when (this) {
        AutoUpdateCheckEnum.OFF -> AutoUpdateCheck.OFF
        AutoUpdateCheckEnum.ON_OPEN -> AutoUpdateCheck.ON_OPEN
        AutoUpdateCheckEnum.DAILY -> AutoUpdateCheck.DAILY
        AutoUpdateCheckEnum.WEEKLY -> AutoUpdateCheck.WEEKLY
    }
}
