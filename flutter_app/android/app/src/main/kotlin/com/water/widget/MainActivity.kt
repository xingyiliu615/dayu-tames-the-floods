package com.water.widget

import android.content.Intent
import com.water.widget.bridge.BridgeRegistrar
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter 宿主 Activity。
 *
 * 会话 2 起改为继承 [FlutterFragmentActivity]（= FragmentActivity = ComponentActivity），
 * 以便 ScanApi 用 Activity Result API（registerForActivityResult）调起 Quickie 扫码与相机权限。
 *
 * 会话 8：通知 / 快捷设置磁贴 / 桌面小部件的点击改为「带路由参数打开本 Activity」，
 * 冷启动经 [METHOD_TAKE_INITIAL_ENTRY] 由 Flutter 主动取走，热启动经
 * [METHOD_OPEN] 推送；页面映射、兜底首页与提示都在 Flutter 侧。
 */
class MainActivity : FlutterFragmentActivity() {
    private var entryChannel: MethodChannel? = null
    private var pendingEntry: Map<String, Any?>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        BridgeRegistrar.register(this, flutterEngine.dartExecutor.binaryMessenger)

        // 冷启动：PendingIntent 带来的路由参数先暂存，等 Flutter 侧就绪后主动取走。
        pendingEntry = NativeRoutes.entryFrom(intent)
        NativeRoutes.consume(intent)

        entryChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == METHOD_TAKE_INITIAL_ENTRY) {
                    result.success(pendingEntry)
                    pendingEntry = null
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    /**
     * 热启动：MainActivity 已在任务栈中（singleTop + CLEAR_TOP）时系统回调这里，
     * 对应原 ConfigActivity.onNewIntent（ConfigActivity.kt:126-130）。
     */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val entry = NativeRoutes.entryFrom(intent) ?: return
        NativeRoutes.consume(intent)
        // Flutter 尚未注册 handler（例如引擎正在重建）时留给下一次 takeInitialEntry。
        if (!deliver(entry)) pendingEntry = entry
    }

    private fun deliver(entry: Map<String, Any?>): Boolean {
        val channel = entryChannel ?: return false
        channel.invokeMethod(METHOD_OPEN, entry, object : MethodChannel.Result {
            override fun success(result: Any?) {
                pendingEntry = null
            }

            override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                pendingEntry = entry
            }

            override fun notImplemented() {
                pendingEntry = entry
            }
        })
        return true
    }

    private companion object {
        const val CHANNEL = "com.water.widget/native_entry"
        const val METHOD_TAKE_INITIAL_ENTRY = "takeInitialEntry"
        const val METHOD_OPEN = "open"
    }
}
