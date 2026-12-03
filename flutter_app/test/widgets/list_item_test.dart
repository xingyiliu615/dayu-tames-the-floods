import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/widgets/list_item.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: child),
    );

void main() {
  testWidgets('ListItem 语义包含标题、副标题、按钮与点击动作', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        ListItem(
          title: '客厅饮水机',
          subtitle: '设备号 7980 1234',
          onTap: () => taps++,
        ),
      ),
    );

    final data = tester.getSemantics(find.byType(ListItem)).getSemanticsData();
    expect(data.label, contains('客厅饮水机'));
    expect(data.label, contains('设备号 7980 1234'));
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isEnabled, isNot(Tristate.isFalse));
    expect(data.hasAction(SemanticsAction.tap), isTrue);

    await tester.tap(find.byType(ListItem));
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('ListItem 选中态语义', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(const ListItem(title: '当前账号', selected: true)),
    );

    final data = tester.getSemantics(find.byType(ListItem)).getSemanticsData();
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    expect(data.flagsCollection.isButton, isFalse);
    handle.dispose();
  });

  testWidgets('ListItem 禁用时不可点击', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        ListItem(
          title: '不可用',
          enabled: false,
          onTap: () {},
        ),
      ),
    );

    final data = tester.getSemantics(find.byType(ListItem)).getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });
}
