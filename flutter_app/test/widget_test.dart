import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/main.dart';

void main() {
  testWidgets('debug 模式显示 Bridge Playground', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: WaterWidgetApp()));

    expect(find.text('会话 9 移除'), findsOneWidget);
  });
}
