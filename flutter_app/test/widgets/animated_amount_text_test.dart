import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

/// 复用同一个 ThemeData，避免 MaterialApp 的 AnimatedTheme 干扰 Ticker 计数。
final ThemeData _theme = AppTheme.light();

void main() {
  testWidgets('数值变化播放一次过渡，首次出现与相同值不播', (tester) async {
    await tester.pumpWidget(_wrap(const AmountText(amount: '12.34')));
    await tester.pump();
    // 首次出现：不播放。
    expect(tester.binding.transientCallbackCount, 0);
    expect(_plainText(tester), '¥12.34');

    // 相同值：不播放。
    await tester.pumpWidget(_wrap(const AmountText(amount: '12.34')));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);

    // 值变化：动画中途显示中间值，结束后落到新值。
    await tester.pumpWidget(_wrap(const AmountText(amount: '12.44')));
    await tester.pump();
    await tester.pump(AppMotion.number ~/ 10);
    expect(_plainText(tester), isNot('¥12.44'));
    expect(_plainText(tester), isNot('¥12.34'));
    await tester.pump(AppMotion.number);
    expect(_plainText(tester), '¥12.44');
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('非数值文案（--）直接替换，不做数字过渡', (tester) async {
    await tester.pumpWidget(_wrap(const AmountText(amount: '--')));
    await tester.pump();
    await tester.pumpWidget(_wrap(const AmountText(amount: '1.00')));
    await tester.pump();
    expect(_plainText(tester), '¥1.00');
    // 没有数字过渡：紧接的帧里文案已是终值。
    await tester.pump(const Duration(milliseconds: 50));
    expect(_plainText(tester), '¥1.00');
  });

  testWidgets('系统移除动画时立即显示新值', (tester) async {
    await tester.pumpWidget(
      _wrap(const AmountText(amount: '1.00'), disableAnimations: true),
    );
    await tester.pumpWidget(
      _wrap(const AmountText(amount: '9.99'), disableAnimations: true),
    );
    await tester.pump();
    expect(_plainText(tester), '¥9.99');
  });
}

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: _theme,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

String _plainText(WidgetTester tester) {
  final text = tester.widget<Text>(
    find.descendant(of: find.byType(AmountText), matching: find.byType(Text)),
  );
  return text.textSpan?.toPlainText() ?? text.data ?? '';
}
