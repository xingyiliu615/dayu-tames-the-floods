package com.dayu.zhishui.bridge

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color as AndroidColor
import android.net.Uri
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import com.dayu.zhishui.DeviceIdParser
import com.dayu.zhishui.R
import com.dayu.zhishui.bridge.pigeon.ScanApi
import com.dayu.zhishui.bridge.pigeon.ScanResult
import io.github.g00fy2.quickie.QRResult
import io.github.g00fy2.quickie.ScanCustomCode
import io.github.g00fy2.quickie.config.BarcodeFormat
import io.github.g00fy2.quickie.config.ScannerConfig
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume

/** B-014：扫码添加设备（Quickie 扫码在 Kotlin 侧完成，Dart 只拿归一化后的设备编号）。 */
class ScanApiImpl(private val activity: ComponentActivity) : ScanApi {
    private var pending: CancellableContinuation<ScanResult>? = null

    private val scannerLauncher = activity.registerForActivityResult(ScanCustomCode()) { result ->
        // moved from DeviceAddActivity.kt:119-145（扫码结果经 DeviceIdParser 映射与失败文案）
        val scan = when (result) {
            is QRResult.QRSuccess -> {
                val rawValue = result.content.rawValue.orEmpty()
                val normalized = DeviceIdParser.normalize(rawValue)
                if (normalized.isNotBlank()) {
                    ScanResult(deviceId = normalized, error = "", cancelled = false, permissionDenied = false)
                } else {
                    ScanResult(
                        deviceId = "",
                        error = "二维码中未找到有效设备编号",
                        cancelled = false,
                        permissionDenied = false
                    )
                }
            }
            is QRResult.QRError -> ScanResult(
                deviceId = "",
                error = "扫码失败：${result.exception.localizedMessage ?: "请调整距离和屏幕亮度后重试"}",
                cancelled = false,
                permissionDenied = false
            )
            QRResult.QRMissingPermission -> ScanResult(
                deviceId = "",
                error = "需要相机权限才能扫码，可改为手动输入设备编号",
                cancelled = false,
                permissionDenied = true
            )
            QRResult.QRUserCanceled -> ScanResult(
                deviceId = "",
                error = "",
                cancelled = true,
                permissionDenied = false
            )
        }
        finish(scan)
    }

    private val permissionLauncher = activity.registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        // moved from DeviceAddActivity.kt:146-152（相机权限）
        if (granted) {
            scannerLauncher.launch(scannerConfig())
        } else {
            finish(
                ScanResult(
                    deviceId = "",
                    error = "需要相机权限才能扫码，可改为手动输入设备编号",
                    cancelled = false,
                    permissionDenied = true
                )
            )
        }
    }

    override suspend fun scanDevice(): ScanResult = suspendCancellableCoroutine { cont ->
        pending = cont
        cont.invokeOnCancellation { if (pending === cont) pending = null }
        activity.runOnUiThread {
            if (ContextCompat.checkSelfPermission(activity, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
                scannerLauncher.launch(scannerConfig())
            } else {
                permissionLauncher.launch(Manifest.permission.CAMERA)
            }
        }
    }

    override suspend fun openAppSettings() = withContext(Dispatchers.Main) {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", activity.packageName, null)
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        activity.startActivity(intent)
    }

    private fun finish(scan: ScanResult) {
        val cont = pending ?: return
        pending = null
        if (cont.isActive) cont.resume(scan)
    }

    // moved from DeviceAddActivity.kt:93-110（scannerConfig；ic_scan_device 为 UI 资源未迁移，省略 overlay drawable）
    private fun scannerConfig(): ScannerConfig = ScannerConfig.build {
        // 仅启用 QR Code，减少无关格式分析，提升低对比度设备屏幕的识别速度。
        setBarcodeFormats(listOf(BarcodeFormat.QR_CODE))
        setOverlayStringRes(R.string.scan_device_qr_hint)
        setHapticSuccessFeedback(true)
        setShowTorchToggle(true)
        setShowCloseButton(true)
        setKeepScreenOn(true)
        setColors(
            buttonTint = AndroidColor.WHITE,
            buttonBackground = AndroidColor.rgb(23, 83, 104),
            frameHighlighted = AndroidColor.rgb(255, 195, 106),
            frame = AndroidColor.rgb(118, 216, 255),
            topIcon = AndroidColor.WHITE,
            topText = AndroidColor.WHITE
        )
    }
}
