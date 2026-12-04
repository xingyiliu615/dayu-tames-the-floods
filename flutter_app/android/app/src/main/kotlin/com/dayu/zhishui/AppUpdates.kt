package com.dayu.zhishui

import org.json.JSONArray
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.Locale

// F9：更新源与资产命名集中在这里。仓库地址由 Gradle 的 BuildConfig 注入（AGENTS 参数表）。
internal val UPDATE_GITHUB_REPO = BuildConfig.UPDATE_GITHUB_REPO
internal val UPDATE_GITEE_REPO = BuildConfig.UPDATE_GITEE_REPO
internal val PROJECT_URL = "https://github.com/$UPDATE_GITHUB_REPO"
internal val LATEST_RELEASE_API = "https://api.github.com/repos/$UPDATE_GITHUB_REPO/releases/latest"
internal val GITEE_LATEST_RELEASE_API = "https://gitee.com/api/v5/repos/$UPDATE_GITEE_REPO/releases/latest"
internal val GITEE_PROJECT_URL = "https://gitee.com/$UPDATE_GITEE_REPO"

// F10 命名规则：APK = <slug>-<version>-arm64-v8a.apk，校验文件 = <APK>.sha256。
internal const val UPDATE_APK_SLUG = "DayuZhishui"
internal const val UPDATE_APK_SUFFIX = "-arm64-v8a.apk"
internal const val UPDATE_SHA_SUFFIX = ".sha256"

internal const val UPDATE_TIMEOUT_MS = 8_000
internal const val AUTO_CHECK_MIN_INTERVAL_MS = 24 * 60 * 60 * 1000L

/** 更新源。自动 = 依次尝试 GitHub、Gitee，两源都成功时取版本更高者。 */
enum class UpdateSource(val label: String) {
    AUTO("自动"),
    GITHUB("GitHub"),
    GITEE("Gitee");
}

enum class AutoUpdateCheck(val label: String, val intervalMillis: Long?) {
    OFF("关闭", null),
    ON_OPEN("每天一次（打开应用时）", 0L),
    DAILY("每天一次", 24 * 60 * 60 * 1000L),
    WEEKLY("每周一次", 7 * 24 * 60 * 60 * 1000L);

    /** 自动检查最多每 24 小时一次；ON_OPEN 也以 24 小时为下限。 */
    fun isDue(now: Long, lastAttempt: Long): Boolean {
        val interval = intervalMillis ?: return false
        val effective = maxOf(interval, AUTO_CHECK_MIN_INTERVAL_MS)
        return lastAttempt == 0L || now - lastAttempt >= effective
    }
}

internal data class Semver(
    val major: Int,
    val minor: Int,
    val patch: Int,
    val prerelease: String?,
)

/** 语义化版本比较：忽略前缀 v 与 build metadata；预发布版本低于同版本正式版。 */
internal fun compareVersions(left: String, right: String): Int {
    val a = parseSemver(left) ?: throw IOException("更新版本信息无法识别")
    val b = parseSemver(right) ?: throw IOException("更新版本信息无法识别")
    if (a.major != b.major) return a.major.compareTo(b.major)
    if (a.minor != b.minor) return a.minor.compareTo(b.minor)
    if (a.patch != b.patch) return a.patch.compareTo(b.patch)
    val ap = a.prerelease
    val bp = b.prerelease
    return when {
        ap == null && bp == null -> 0
        ap == null -> 1
        bp == null -> -1
        else -> comparePrerelease(ap, bp)
    }
}

internal fun parseSemver(raw: String): Semver? {
    val text = raw.trim().removePrefix("v").removePrefix("V").substringBefore('+')
    val match = Regex("^(\\d+)\\.(\\d+)\\.(\\d+)(?:-([0-9A-Za-z.-]+))?$").matchEntire(text) ?: return null
    return Semver(
        major = match.groupValues[1].toIntOrNull() ?: return null,
        minor = match.groupValues[2].toIntOrNull() ?: return null,
        patch = match.groupValues[3].toIntOrNull() ?: return null,
        prerelease = match.groupValues[4].ifBlank { null },
    )
}

private fun comparePrerelease(left: String, right: String): Int {
    val a = left.split('.')
    val b = right.split('.')
    for (index in 0 until minOf(a.size, b.size)) {
        val x = a[index]
        val y = b[index]
        val xn = x.toIntOrNull()
        val yn = y.toIntOrNull()
        val cmp = when {
            xn != null && yn != null -> xn.compareTo(yn)
            xn != null -> -1
            yn != null -> 1
            else -> x.compareTo(y)
        }
        if (cmp != 0) return cmp
    }
    return a.size.compareTo(b.size)
}

/** 发布资产：只接受固定命名的 APK 与同 Release 的 .sha256。 */
data class AppRelease(
    val version: String,
    val notes: String,
    val pageUrl: String,
    val apkUrl: String,
    val sha256Url: String,
    val source: UpdateSource,
    val tag: String,
    val prerelease: Boolean = false,
) {
    fun isNewerThan(current: String, includePrerelease: Boolean = false): Boolean {
        if (prerelease && !includePrerelease) return false
        return compareVersions(version, current) > 0
    }

    companion object {
        fun fromJson(json: JSONObject, source: UpdateSource): AppRelease {
            if (json.optBoolean("draft")) throw IOException("暂无可用的正式更新")
            if (json.optBoolean("prerelease")) throw IOException("暂无可用的正式更新")
            val tag = json.optString("tag_name").ifBlank { throw IOException("更新版本信息无法识别") }
            val version = tag.removePrefix("v")
            parseSemver(version) ?: throw IOException("更新版本信息无法识别")

            val apkName = "$UPDATE_APK_SLUG-$version$UPDATE_APK_SUFFIX"
            val shaName = "$apkName$UPDATE_SHA_SUFFIX"

            val assets = json.optJSONArray("assets") ?: json.optJSONArray("attach_files")
            val apkUrl: String
            val shaUrl: String
            if (assets != null && assets.length() > 0) {
                apkUrl = findAssetUrl(assets, apkName)
                    ?: throw IOException("新版本安装包尚未就绪，请稍后重试")
                shaUrl = findAssetUrl(assets, shaName)
                    ?: throw IOException("新版本校验文件尚未就绪，请稍后重试")
            } else if (source == UpdateSource.GITEE) {
                // Gitee 的 release 对象常常返回空 assets；按 Gitee 固定附件路径构造，
                // 下载前仍会校验主机白名单与固定文件名。
                val base = "$GITEE_PROJECT_URL/releases/download/$tag"
                apkUrl = "$base/$apkName"
                shaUrl = "$base/$shaName"
            } else {
                throw IOException("新版本安装包尚未就绪，请稍后重试")
            }
            if (!isAllowedUpdateHost(apkUrl) || !isAllowedUpdateHost(shaUrl)) {
                throw IOException("更新地址不在允许的主机范围内")
            }
            return AppRelease(
                version = version,
                notes = json.optString("body"),
                pageUrl = when (source) {
                    UpdateSource.GITEE -> "$GITEE_PROJECT_URL/releases/tag/$tag"
                    else -> "$PROJECT_URL/releases/tag/$tag"
                },
                apkUrl = apkUrl,
                sha256Url = shaUrl,
                source = source,
                tag = tag,
            )
        }

        private fun findAssetUrl(assets: JSONArray, name: String): String? {
            for (index in 0 until assets.length()) {
                val asset = assets.optJSONObject(index) ?: continue
                if (asset.optString("name") != name) continue
                if (asset.optLong("size", -1L) == 0L) continue
                val url = asset.optString("browser_download_url")
                    .ifBlank { asset.optString("browserDownloadUrl") }
                if (url.isNotBlank()) return url
            }
            return null
        }
    }
}

/**
 * 下载/更新允许的主机：GitHub 与 Gitee 的 API、Release 页与附件域。
 * 只允许 HTTPS、标准端口、无 userinfo；每次重定向都要重新调用。
 */
private val UPDATE_ALLOWED_HOSTS = setOf(
    "github.com",
    "api.github.com",
    "objects.githubusercontent.com",
    "release-assets.githubusercontent.com",
    "github-releases.githubusercontent.com",
    "gitee.com",
    "api.gitee.com",
    "foruda.gitee.com",
)

internal fun isAllowedUpdateHost(raw: String): Boolean {
    val url = runCatching { URL(raw) }.getOrNull() ?: return false
    if (!url.protocol.equals("https", ignoreCase = true)) return false
    if (url.userInfo != null) return false
    if (url.port != -1 && url.port != 443) return false
    val host = url.host.lowercase(Locale.US)
    return host in UPDATE_ALLOWED_HOSTS
}

internal fun sha256Hex(bytes: ByteArray): String =
    MessageDigest.getInstance("SHA-256").digest(bytes)
        .joinToString("") { "%02x".format(it.toInt() and 0xff) }

internal fun verifySha256(expected: String, actual: String): Boolean {
    val e = expected.trim().lowercase(Locale.US)
    val a = actual.trim().lowercase(Locale.US)
    return e.length == 64 && e.all { it in "0123456789abcdef" } && e == a
}

/** 解析 .sha256：首行 `hash` 或 `hash  filename`；文件名不一致时返回 null。 */
internal fun parseSha256File(text: String, expectedFileName: String): String? {
    val first = text.lineSequence().firstOrNull { it.isNotBlank() } ?: return null
    val parts = first.trim().split(Regex("\\s+"))
    if (parts.isEmpty()) return null
    val hash = parts.first().lowercase(Locale.US)
    if (hash.length != 64 || !hash.all { it in "0123456789abcdef" }) return null
    if (parts.size >= 2) {
        val fileName = parts.last().substringAfterLast('/').substringAfterLast('\\')
        if (fileName != expectedFileName) return null
    }
    return hash
}

/** 安装前解析出的 APK 身份（测试用 fake）。 */
internal data class ApkIdentity(
    val packageName: String,
    val versionCode: Long,
    val signerSha256: Set<String>,
)

/** 返回 null 表示通过；否则返回用户可读的失败原因。 */
internal fun verifyApkIdentity(
    identity: ApkIdentity?,
    expectedPackage: String,
    currentVersionCode: Long,
    expectedSignerSha256: Set<String>,
): String? {
    if (identity == null) return "无法读取安装包信息"
    if (identity.packageName != expectedPackage) return "安装包包名与当前应用不一致"
    if (identity.versionCode <= currentVersionCode) return "安装包版本号不高于当前版本"
    if (expectedSignerSha256.isEmpty() || identity.signerSha256.intersect(expectedSignerSha256).isEmpty()) {
        return "安装包签名与当前应用不一致"
    }
    return null
}

internal sealed class FetchResult {
    data class Fresh(val release: AppRelease, val etag: String?, val rawJson: String) : FetchResult()
    data object NotModified : FetchResult()
}

internal object AppUpdateClient {
    /** 单源检查；etag 非空时带 If-None-Match，304 返回 NotModified。 */
    fun fetch(
        source: UpdateSource,
        etag: String? = null,
        open: (String) -> HttpURLConnection = { URL(it).openConnection() as HttpURLConnection },
    ): FetchResult {
        require(source != UpdateSource.AUTO) { "fetch() needs a concrete source" }
        val api = when (source) {
            UpdateSource.GITHUB -> LATEST_RELEASE_API
            UpdateSource.GITEE -> GITEE_LATEST_RELEASE_API
            UpdateSource.AUTO -> error("unreachable")
        }
        val connection = open(api)
        try {
            connection.connectTimeout = UPDATE_TIMEOUT_MS
            connection.readTimeout = UPDATE_TIMEOUT_MS
            connection.instanceFollowRedirects = false
            connection.setRequestProperty(
                "Accept",
                if (source == UpdateSource.GITHUB) "application/vnd.github+json" else "application/json",
            )
            connection.setRequestProperty("User-Agent", "DayuZhishui/${BuildConfig.VERSION_NAME}")
            if (!etag.isNullOrBlank()) connection.setRequestProperty("If-None-Match", etag)
            val status = connection.responseCode
            if (status == HttpURLConnection.HTTP_NOT_MODIFIED) return FetchResult.NotModified
            if (status != HttpURLConnection.HTTP_OK) {
                val hint = if (status == 403 || status == 429) "（请求过于频繁）" else "（HTTP $status）"
                throw IOException("无法获取更新$hint，请稍后重试")
            }
            val text = connection.inputStream.bufferedReader().use { it.readText() }
            val release = AppRelease.fromJson(JSONObject(text), source)
            return FetchResult.Fresh(release, connection.getHeaderField("ETag"), text)
        } finally {
            connection.disconnect()
        }
    }

    /** 无缓存单源检查（测试/兼容入口）。 */
    fun latest(
        source: UpdateSource,
        open: (String) -> HttpURLConnection = { URL(it).openConnection() as HttpURLConnection },
    ): AppRelease {
        require(source != UpdateSource.AUTO) { "latest() needs a concrete source" }
        return when (val result = fetch(source, null, open)) {
            is FetchResult.Fresh -> result.release
            FetchResult.NotModified -> throw IOException("更新缓存状态异常，请稍后重试")
        }
    }
}
