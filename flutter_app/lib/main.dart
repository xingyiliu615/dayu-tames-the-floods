import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const WaterWidgetApp());
}

/// 会话 1 静态占位页：仅用于验证 Flutter 宿主能启动。
class WaterWidgetApp extends StatelessWidget {
  const WaterWidgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('WaterWidget'),
        ),
      ),
    );
  }
}
