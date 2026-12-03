import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

void main() {
  testWidgets('插入与移除按 id 差分播放，内容变化就地更新', (tester) async {
    var items = <String>['a', 'b'];
    late StateSetter setListState;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setListState = setState;
              return Column(
                children: [
                  AnimatedItemList<String>(
                    items: items,
                    idOf: (item) => item,
                    itemBuilder: (context, item, animation) => Text(item),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    expect(find.text('a'), findsOneWidget);
    expect(find.text('b'), findsOneWidget);

    setListState(() => items = <String>['a', 'b', 'c']);
    await tester.pump();
    expect(find.text('c'), findsOneWidget);
    await tester.pump(AppMotion.list);
    expect(find.text('c'), findsOneWidget);

    // 删除 a：移除动画期间仍在树上，结束后消失。
    setListState(() => items = <String>['b', 'c']);
    await tester.pump();
    expect(find.text('a'), findsOneWidget);
    await tester.pump(AppMotion.list);
    expect(find.text('a'), findsNothing);
    expect(find.text('b'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('系统移除动画时插入移除立即完成', (tester) async {
    var items = <String>['a'];
    late StateSetter setListState;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setListState = setState;
                return AnimatedItemList<String>(
                  items: items,
                  idOf: (item) => item,
                  itemBuilder: (context, item, animation) => Text(item),
                );
              },
            ),
          ),
        ),
      ),
    );

    setListState(() => items = <String>['a', 'b']);
    await tester.pump();
    expect(find.text('b'), findsOneWidget);

    setListState(() => items = <String>['b']);
    await tester.pump();
    expect(find.text('a'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
