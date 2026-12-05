package com.dayu.zhishui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * F9 表驱动单测：版本比较、域名白名单、SHA-256、APK 身份校验（全部纯函数/fake）。
 */
class UpdateSecurityTest {

    @Test
    fun versionComparisonTable() {
        data class Case(val left: String, val right: String, val expected: Int)

        val cases = listOf(
            Case("1.2.3", "1.2.3", 0),
            Case("v1.2.4", "1.2.3", 1),
            Case("1.10.0", "1.9.9", 1),
            Case("1.0.0", "1.0.1", -1),
            Case("2.0.0-beta.1", "2.0.0", -1),
            Case("2.0.0", "2.0.0-beta.1", 1),
            Case("2.0.0-beta.2", "2.0.0-beta.1", 1),
        )
        for (case in cases) {
            val actual = compareVersions(case.left, case.right)
            assertEquals("${case.left} vs ${case.right}", case.expected, actual)
        }
    }

    @Test
    fun updateHostAllowlistTable() {
        val allowed = listOf(
            "https://github.com/xingyiliu615/dayu-tames-the-floods/releases/download/v1.0.0/a.apk",
            "https://api.github.com/repos/xingyiliu615/dayu-tames-the-floods/releases/latest",
            "https://objects.githubusercontent.com/x",
            "https://release-assets.githubusercontent.com/x",
            "https://gitee.com/liu-xingyi-starrr/dayu-tames-the-floods/releases/download/v1.0.0/a.apk",
            "https://foruda.gitee.com/attach_file/1/a.apk",
        )
        val rejected = listOf(
            "http://github.com/x",
            "https://evil.example/x",
            "https://github.com.evil.example/x",
            "https://github.com:8443/x",
            "https://user:pass@github.com/x",
            "ftp://github.com/x",
            "not a url",
        )
        for (url in allowed) assertTrue(url, isAllowedUpdateHost(url))
        for (url in rejected) assertFalse(url, isAllowedUpdateHost(url))
    }

    @Test
    fun sha256VerificationTable() {
        val hash = "a".repeat(64)
        val cases = listOf(
            Triple(hash, hash, true),
            Triple(hash.uppercase(), hash, true),
            Triple(hash, "b".repeat(64), false),
            Triple(hash, "not-a-hash", false),
            Triple("", hash, false),
        )
        for ((expected, actual, result) in cases) {
            assertEquals("$expected / $actual", result, verifySha256(expected, actual))
        }
        assertEquals(hash, parseSha256File("$hash  DayuZhishui-1.0.0-arm64-v8a.apk", "DayuZhishui-1.0.0-arm64-v8a.apk"))
        assertNull(parseSha256File("$hash  other.apk", "DayuZhishui-1.0.0-arm64-v8a.apk"))
        assertNull(parseSha256File("bad", "x.apk"))
    }

    @Test
    fun apkIdentityTable() {
        val signer = "c".repeat(64)
        val current = 10L
        val expected = setOf(signer)

        assertNull(
            verifyApkIdentity(
                ApkIdentity("com.dayu.zhishui", 11L, setOf(signer)),
                "com.dayu.zhishui",
                current,
                expected,
            )
        )
        assertEquals(
            "安装包包名与当前应用不一致",
            verifyApkIdentity(
                ApkIdentity("com.example.other", 11L, setOf(signer)),
                "com.dayu.zhishui",
                current,
                expected,
            ),
        )
        assertEquals(
            "安装包版本号不高于当前版本",
            verifyApkIdentity(
                ApkIdentity("com.dayu.zhishui", current, setOf(signer)),
                "com.dayu.zhishui",
                current,
                expected,
            ),
        )
        assertEquals(
            "安装包签名与当前应用不一致",
            verifyApkIdentity(
                ApkIdentity("com.dayu.zhishui", 11L, setOf("d".repeat(64))),
                "com.dayu.zhishui",
                current,
                expected,
            ),
        )
        assertEquals(
            "无法读取安装包信息",
            verifyApkIdentity(null, "com.dayu.zhishui", current, expected),
        )
    }
}
