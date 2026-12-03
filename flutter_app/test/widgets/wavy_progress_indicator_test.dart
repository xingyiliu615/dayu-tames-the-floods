import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/widgets/widgets.dart';

/// 所有用例复用同一个 ThemeData：MaterialApp 内部的 AnimatedTheme 会因
/// 主题对象变化播放 200ms 过渡，从而污染 transientCallbackCount 断言。
final ThemeData _theme = AppTheme.light();

void main() {
  testWidgets('确定模式：静态绘制，语义值带百分比', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        const WavyProgressIndicator(
          value: 0.4,
          semanticsLabel: '额度恢复进度',
          semanticsValue: '40%',
        ),
      ),
    );
    await tester.pump();

    // 确定进度不自己播放动画。
    expect(tester.binding.transientCallbackCount, 0);
    final data = tester
        .getSemantics(find.byType(WavyProgressIndicator))
        .getSemanticsData();
    expect(data.label, '额度恢复进度');
    expect(data.value, '40%');
    handle.dispose();
  });

  testWidgets('不确定模式：可见时播放，TickerMode 关闭时停止并恢复', (tester) async {
    await tester.pumpWidget(_wrap(const WavyProgressIndicator()));
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    await tester.pumpWidget(
      _wrap(const TickerMode(enabled: false, child: WavyProgressIndicator())),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(_wrap(const WavyProgressIndicator()));
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
  });

  testWidgets('系统移除动画：不启动 Ticker，保持静态波形', (tester) async {
    await tester.pumpWidget(
      _wrap(const WavyProgressIndicator(), disableAnimations: true),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('所在路由被覆盖后停止动画，返回后恢复', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: _theme,
        navigatorKey: navigatorKey,
        home: const Scaffold(body: Center(child: WavyProgressIndicator())),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('第二页')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('第二页'), findsOneWidget);
    // 被二级页覆盖：进度波纹停止，不再有常驻 Ticker。
    expect(tester.binding.transientCallbackCount, 0);

    navigatorKey.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('第二页'), findsNothing);
    expect(tester.binding.transientCallbackCount, greaterThan(0));
  });
}

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: _theme,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(
        body: Center(child: SizedBox(width: 200, child: child)),
      ),
    ),
  );
}
