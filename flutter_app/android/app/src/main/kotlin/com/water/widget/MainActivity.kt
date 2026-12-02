package com.water.widget

import com.water.widget.bridge.BridgeRegistrar
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Flutter 宿主 Activity。
 *
 * 会话 2 起改为继承 [FlutterFragmentActivity]（= FragmentActivity = ComponentActivity），
 * 以便 ScanApi 用 Activity Result API（registerForActivityResult）调起 Quickie 扫码与相机权限。
 */
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        BridgeRegistrar.register(this, flutterEngine.dartExecutor.binaryMessenger)
    }
}
