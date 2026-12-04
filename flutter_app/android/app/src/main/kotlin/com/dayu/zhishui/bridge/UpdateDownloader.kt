package com.dayu.zhishui.bridge

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import androidx.core.content.FileProvider
import com.dayu.zhishui.ApkIdentity
import com.dayu.zhishui.BuildConfig
import com.dayu.zhishui.UPDATE_APK_SLUG
import com.dayu.zhishui.UPDATE_APK_SUFFIX
import com.dayu.zhishui.UPDATE_TIMEOUT_MS
import com.dayu.zhishui.isAllowedUpdateHost
import com.dayu.zhishui.parseSha256File
import com.dayu.zhishui.sha256Hex
import com.dayu.zhishui.verifyApkIdentity
import com.dayu.zhishui.verifySha256
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/**
 * F9：应用内下载与安装。只下载 Release 中固定命名的 APK + 同 Release 的 .sha256；
 * 每次重定向都检查主机白名单；下载后校验 SHA-256 与 APK 包名/版本/签名。
 */
internal object UpdateDownloader {
    private const val MAX_REDIRECTS = 5
    private const val BUFFER_SIZE = 8 * 1024
    private const val MAX_SHA_BYTES = 8 * 1024
    private const val CACHE_MAX_AGE_MS = 7L * 24 * 60 * 60 * 1000

    @Volatile
    private var cancelled = false

    fun cancel() {
        cancelled = true
    }

    fun cleanup(context: Context) {
        val dir = File(context.cacheDir, "updates")
        if (!dir.isDirectory) return
        val now = System.currentTimeMillis()
        dir.listFiles()?.forEach { file ->
            if (now - file.lastModified() > CACHE_MAX_AGE_MS) file.delete()
        }
    }

    fun download(
        context: Context,
        apkUrl: String,
        sha256Url: String,
        version: String,
        onProgress: (Int) -> Unit,
    ): File {
        cancelled = false
        if (!isAllowedUpdateHost(apkUrl) || !isAllowedUpdateHost(sha256Url)) {
            throw IOException("更新地址不在允许的主机范围内")
        }
        val apkName = "$UPDATE_APK_SLUG-$version$UPDATE_APK_SUFFIX"
        val requestedName = apkUrl.substringBefore('?').substringAfterLast('/')
        if (requestedName != apkName) throw IOException("安装包文件名不符合命名规则")

        val dir = File(context.cacheDir, "updates").apply { mkdirs() }
        val target = File(dir, apkName)
        if (target.exists() && !target.delete()) throw IOException("无法清理旧的安装包")

        try {
            downloadFile(apkUrl, target, onProgress)
            val shaText = readText(sha256Url, MAX_SHA_BYTES)
            val expected = parseSha256File(shaText, apkName)
                ?: throw IOException("校验文件格式不正确")
            val actual = sha256Hex(target.readBytes())
            if (!verifySha256(expected, actual)) {
                throw IOException("安装包 SHA-256 校验失败，已删除文件")
            }
            val error = verifyApkIdentity(
                identity = apkIdentity(context, target),
                expectedPackage = context.packageName,
                currentVersionCode = installedVersionCode(context),
                expectedSignerSha256 = installedSignerHashes(context),
            )
            if (error != null) throw IOException(error)
            return target
        } catch (error: Throwable) {
            target.delete()
            throw error
        }
    }

    fun install(context: Context, file: File) {
        if (!file.isFile) throw IOException("安装包不存在，请重新下载")
        if (!context.packageManager.canRequestPackageInstalls()) {
            openInstallPermissionSettings(context)
            throw IOException("请先允许本应用安装未知应用")
        }
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, "application/vnd.android.package-archive")
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            throw IOException("没有可用的系统安装器")
        }
    }

    fun deleteInstalled(file: File?) {
        file?.delete()
    }

    fun openInstallPermissionSettings(context: Context) {
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:${context.packageName}"),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            // 极少数系统没有该设置页：让调用方保留错误提示即可。
        }
    }

    private fun downloadFile(url: String, target: File, onProgress: (Int) -> Unit) {
        val connection = openFollowingRedirects(url)
        try {
            val total = connection.contentLengthLong
            var read = 0L
            var lastPercent = -1
            connection.inputStream.use { input ->
                target.outputStream().use { output ->
                    val buffer = ByteArray(BUFFER_SIZE)
                    while (true) {
                        if (cancelled) throw IOException("已取消下载")
                        val count = input.read(buffer)
                        if (count < 0) break
                        output.write(buffer, 0, count)
                        read += count
                        if (total > 0) {
                            val percent = ((read * 100) / total).toInt().coerceIn(0, 100)
                            if (percent != lastPercent) {
                                lastPercent = percent
                                onProgress(percent)
                            }
                        }
                    }
                }
            }
            onProgress(100)
        } finally {
            connection.disconnect()
        }
    }

    private fun readText(url: String, maxBytes: Int): String {
        val connection = openFollowingRedirects(url)
        try {
            val bytes = connection.inputStream.use { it.readNBytes(maxBytes) }
            return bytes.toString(Charsets.UTF_8)
        } finally {
            connection.disconnect()
        }
    }

    private fun openFollowingRedirects(raw: String): HttpURLConnection {
        var current = raw
        repeat(MAX_REDIRECTS) {
            if (!isAllowedUpdateHost(current)) throw IOException("更新地址不在允许的主机范围内")
            val connection = (URL(current).openConnection() as HttpURLConnection).apply {
                connectTimeout = UPDATE_TIMEOUT_MS
                readTimeout = 30_000
                instanceFollowRedirects = false
                setRequestProperty("User-Agent", "DayuZhishui/${BuildConfig.VERSION_NAME}")
            }
            when (val status = connection.responseCode) {
                HttpURLConnection.HTTP_OK -> return connection
                301, 302, 303, 307, 308 -> {
                    val location = connection.getHeaderField("Location")
                    connection.disconnect()
                    if (location.isNullOrBlank()) throw IOException("下载重定向缺少目标地址")
                    current = URL(URL(current), location).toString()
                }
                else -> {
                    connection.disconnect()
                    throw IOException("下载失败（HTTP $status）")
                }
            }
        }
        throw IOException("下载重定向次数过多")
    }

    private fun apkIdentity(context: Context, file: File): ApkIdentity? {
        val info = context.packageManager.getPackageArchiveInfo(
            file.absolutePath,
            PackageManager.GET_SIGNING_CERTIFICATES,
        ) ?: return null
        return ApkIdentity(info.packageName, info.longVersionCode, signerHashes(info))
    }

    private fun installedVersionCode(context: Context): Long =
        context.packageManager.getPackageInfo(context.packageName, 0).longVersionCode

    private fun installedSignerHashes(context: Context): Set<String> =
        signerHashes(context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_SIGNING_CERTIFICATES))

    private fun signerHashes(info: PackageInfo): Set<String> {
        val signatures = info.signingInfo?.apkContentsSigners ?: return emptySet()
        return signatures.mapTo(mutableSetOf()) { sha256Hex(it.toByteArray()) }
    }
}
