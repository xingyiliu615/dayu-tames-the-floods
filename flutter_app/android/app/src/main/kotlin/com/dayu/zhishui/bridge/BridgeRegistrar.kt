package com.dayu.zhishui.bridge

import androidx.activity.ComponentActivity
import com.dayu.zhishui.bridge.pigeon.AccountApi
import com.dayu.zhishui.bridge.pigeon.DeviceApi
import com.dayu.zhishui.bridge.pigeon.LoginApi
import com.dayu.zhishui.bridge.pigeon.ScanApi
import com.dayu.zhishui.bridge.pigeon.ScoreApi
import com.dayu.zhishui.bridge.pigeon.SettingsApi
import com.dayu.zhishui.bridge.pigeon.StatsApi
import com.dayu.zhishui.bridge.pigeon.TaskApi
import com.dayu.zhishui.bridge.pigeon.UpdateApi
import com.dayu.zhishui.bridge.pigeon.WalletApi
import io.flutter.plugin.common.BinaryMessenger

/** 在 FlutterEngine 上注册全部 Pigeon HostApi 与事件流。 */
object BridgeRegistrar {
    fun register(activity: ComponentActivity, messenger: BinaryMessenger) {
        val appContext = activity.applicationContext
        // 通知权限：启动设备/任务成功后申请（对应原 ConfigActivity.runWithNotificationPermission）。
        val permissions = BridgePermissions(activity)
        // 会话 6/P14：从应用启动就观察任务日志；运行记录持久化到本机，重启后仍可查看。
        TaskRunTimeline.start(appContext)
        LoginApi.setUp(messenger, LoginApiImpl(appContext))
        AccountApi.setUp(messenger, AccountApiImpl(appContext))
        DeviceApi.setUp(messenger, DeviceApiImpl(appContext, permissions))
        ScanApi.setUp(messenger, ScanApiImpl(activity))
        WalletApi.setUp(messenger, WalletApiImpl(activity))
        ScoreApi.setUp(messenger, ScoreApiImpl(appContext))
        TaskApi.setUp(messenger, TaskApiImpl(appContext, permissions))
        StatsApi.setUp(messenger, StatsApiImpl(appContext))
        SettingsApi.setUp(messenger, SettingsApiImpl(appContext, permissions))
        UpdateApi.setUp(messenger, UpdateApiImpl(appContext))
        registerEventStreams(messenger, appContext)
    }
}
