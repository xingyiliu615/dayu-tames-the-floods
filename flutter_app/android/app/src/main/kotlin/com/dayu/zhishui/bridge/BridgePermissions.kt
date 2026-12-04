package com.dayu.zhishui.bridge

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat

/**
 * 通知权限适配：对应原 ConfigActivity.kt:190-204（runWithNotificationPermission）。
 *
 * Android 13+ 的 POST_NOTIFICATIONS 是运行时权限，只在 manifest 声明不会展示通知。
 * 原实现在「启动设备/启动任务成功后」与「开启自动任务时」申请；这里保持同样的时机与顺序：
 * 先执行动作，再申请权限，避免权限弹窗期间丢失任务。
 */
class BridgePermissions(private val activity: ComponentActivity) {
    private var requestInFlight = false

    private val launcher = activity.registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        requestInFlight = false
        // moved from ConfigActivity.kt:57-61（拒绝通知权限时的提示）
        if (!granted) {
            Toast.makeText(
                activity,
                "未开启通知权限，功能仍会运行，但通知栏不会显示进度",
                Toast.LENGTH_LONG
            ).show()
        }
    }

    /** 必须在主线程调用（ActivityResultLauncher.launch 的要求）。 */
    fun requestNotificationsIfNeeded() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (requestInFlight) return
        val granted = ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) return
        requestInFlight = true
        launcher.launch(Manifest.permission.POST_NOTIFICATIONS)
    }
}
