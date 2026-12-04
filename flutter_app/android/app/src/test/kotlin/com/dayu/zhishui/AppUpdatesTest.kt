package com.dayu.zhishui

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test
import java.io.IOException

class AppUpdatesTest {
    private fun release(tag: String): JSONObject {
        val version = tag.removePrefix("v")
        return JSONObject().put("tag_name", tag).put("body", "修复问题")
            .put(
                "assets",
                JSONArray()
                    .put(
                        JSONObject()
                            .put("name", "DayuZhishui-$version-arm64-v8a.apk")
                            .put("size", 123)
                            .put(
                                "browser_download_url",
                                "$PROJECT_URL/releases/download/$tag/DayuZhishui-$version-arm64-v8a.apk",
                            )
                    )
                    .put(
                        JSONObject()
                            .put("name", "DayuZhishui-$version-arm64-v8a.apk.sha256")
                            .put("size", 80)
                            .put(
                                "browser_download_url",
                                "$PROJECT_URL/releases/download/$tag/DayuZhishui-$version-arm64-v8a.apk.sha256",
                            )
                    ),
            )
    }

    @Test
    fun versionComparisonIsNumericAndNeverOffersDowngrade() {
        assertTrue(AppRelease.fromJson(release("v5.10.0"), UpdateSource.GITHUB).isNewerThan("5.9.9"))
        assertFalse(AppRelease.fromJson(release("v5.4.3"), UpdateSource.GITHUB).isNewerThan("5.4.3"))
        assertFalse(AppRelease.fromJson(release("v5.4.2"), UpdateSource.GITHUB).isNewerThan("5.4.3"))
        assertEquals(
            "$PROJECT_URL/releases/tag/v5.4.4",
            AppRelease.fromJson(release("v5.4.4"), UpdateSource.GITHUB).pageUrl,
        )
    }

    @Test
    fun onlyPublishedStableReleaseWithBothFixedAssetsCanBeOffered() {
        assertThrows(IOException::class.java) {
            AppRelease.fromJson(release("v5.4.4").put("draft", true), UpdateSource.GITHUB)
        }
        assertThrows(IOException::class.java) {
            AppRelease.fromJson(release("v5.4.4").put("prerelease", true), UpdateSource.GITHUB)
        }
        assertThrows(IOException::class.java) {
            AppRelease.fromJson(release("v5.4.4").put("assets", JSONArray()), UpdateSource.GITHUB)
        }
        assertThrows(IOException::class.java) {
            AppRelease.fromJson(release("https://other.example"), UpdateSource.GITHUB)
        }
    }

    @Test
    fun giteeReleaseWithoutAssetsUsesFixedDownloadPath() {
        val json = JSONObject().put("tag_name", "v1.2.3").put("body", "说明")
        val release = AppRelease.fromJson(json, UpdateSource.GITEE)
        assertEquals("1.2.3", release.version)
        assertEquals(
            "$GITEE_PROJECT_URL/releases/download/v1.2.3/DayuZhishui-1.2.3-arm64-v8a.apk",
            release.apkUrl,
        )
        assertEquals(
            "$GITEE_PROJECT_URL/releases/download/v1.2.3/DayuZhishui-1.2.3-arm64-v8a.apk.sha256",
            release.sha256Url,
        )
        assertEquals("$GITEE_PROJECT_URL/releases/tag/v1.2.3", release.pageUrl)
    }

    @Test
    fun automaticChecksAreNeverMoreFrequentThan24Hours() {
        val day = 86_400_000L
        assertFalse(AutoUpdateCheck.OFF.isDue(10 * day, 0))
        assertTrue(AutoUpdateCheck.DAILY.isDue(day, 0))
        assertFalse(AutoUpdateCheck.DAILY.isDue(2 * day - 1, day))
        assertTrue(AutoUpdateCheck.DAILY.isDue(2 * day, day))
        assertFalse(AutoUpdateCheck.WEEKLY.isDue(7 * day, day))
        assertTrue(AutoUpdateCheck.WEEKLY.isDue(8 * day, day))
        // ON_OPEN 仍受 24 小时下限约束。
        assertFalse(AutoUpdateCheck.ON_OPEN.isDue(day, 1))
        assertTrue(AutoUpdateCheck.ON_OPEN.isDue(day + 1, 1))
    }
}
