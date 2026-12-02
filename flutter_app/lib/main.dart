import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/bridge_playground.dart';

void main() {
  runApp(const ProviderScope(child: WaterWidgetApp()));
}

/// 应用外壳：debug 构建进入 Bridge Playground，release 构建显示占位页。
class WaterWidgetApp extends StatelessWidget {
  const WaterWidgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: kDebugMode
          ? const BridgePlayground()
          : const Scaffold(
              body: Center(
                child: Text('WaterWidget'),
              ),
            ),
    );
  }
}
