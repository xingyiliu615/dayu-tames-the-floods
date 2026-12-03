package com.water.widget.bridge

import androidx.activity.ComponentActivity
import com.water.widget.bridge.pigeon.AccountApi
import com.water.widget.bridge.pigeon.DeviceApi
import com.water.widget.bridge.pigeon.LoginApi
import com.water.widget.bridge.pigeon.ScanApi
import com.water.widget.bridge.pigeon.ScoreApi
import com.water.widget.bridge.pigeon.SettingsApi
import com.water.widget.bridge.pigeon.StatsApi
import com.water.widget.bridge.pigeon.TaskApi
import com.water.widget.bridge.pigeon.UpdateApi
import com.water.widget.bridge.pigeon.WalletApi
import io.flutter.plugin.common.BinaryMessenger

/** 在 FlutterEngine 上注册全部 Pigeon HostApi 与事件流。 */
object BridgeRegistrar {
    fun register(activity: ComponentActivity, messenger: BinaryMessenger) {
        val appContext = activity.applicationContext
        // 会话 6：从应用启动就观察任务日志，回前台/切页后运行记录的时间仍准确。
        TaskRunTimeline.start()
        LoginApi.setUp(messenger, LoginApiImpl(appContext))
        AccountApi.setUp(messenger, AccountApiImpl(appContext))
        DeviceApi.setUp(messenger, DeviceApiImpl(appContext))
        ScanApi.setUp(messenger, ScanApiImpl(activity))
        WalletApi.setUp(messenger, WalletApiImpl(activity))
        ScoreApi.setUp(messenger, ScoreApiImpl(appContext))
        TaskApi.setUp(messenger, TaskApiImpl(appContext))
        StatsApi.setUp(messenger, StatsApiImpl(appContext))
        SettingsApi.setUp(messenger, SettingsApiImpl(appContext))
        UpdateApi.setUp(messenger, UpdateApiImpl(appContext))
        registerEventStreams(messenger, appContext)
    }
}
