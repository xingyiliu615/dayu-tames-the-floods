import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/widgets/common_card.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('CommonCard 选中态写入语义并绘制勾选标记', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        CommonCard(
          selected: true,
          semanticLabel: '已选卡片',
          onTap: () => taps++,
          child: const Text('内容'),
        ),
      ),
    );

    final data = tester.getSemantics(find.byType(CommonCard)).getSemanticsData();
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(data.label, contains('已选卡片'));
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.byType(CommonCard));
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('CommonCard 未选中时无选中标志', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        const CommonCard(
          semanticLabel: '普通卡片',
          child: Text('内容'),
        ),
      ),
    );

    final data = tester.getSemantics(find.byType(CommonCard)).getSemanticsData();
    expect(data.flagsCollection.isSelected, isNot(Tristate.isTrue));
    expect(data.flagsCollection.isButton, isFalse);
    expect(find.byIcon(Icons.check), findsNothing);
    handle.dispose();
  });

  testWidgets('CommonCard 长按生效', (tester) async {
    var longPresses = 0;
    await tester.pumpWidget(
      _wrap(
        CommonCard(
          onLongPress: () => longPresses++,
          child: const Text('长按'),
        ),
      ),
    );
    await tester.longPress(find.byType(CommonCard));
    expect(longPresses, 1);
  });
}
