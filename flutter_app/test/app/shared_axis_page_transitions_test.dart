import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/shared_axis_page_transitions.dart';
import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/theme/app_tokens.dart';

void main() {
  test('二级页转场使用官方 SharedAxis，时长不超过 300ms', () {
    const builder = AppSharedAxisPageTransitionsBuilder();
    expect(builder.transitionDuration, lessThanOrEqualTo(AppMotion.page));
    expect(builder.transitionType, SharedAxisTransitionType.horizontal);

    final theme = AppTheme.light();
    final android = theme.pageTransitionsTheme.builders[TargetPlatform.android];
    expect(android, isA<AppSharedAxisPageTransitionsBuilder>());
  });

  testWidgets('进入二级页使用 SharedAxisTransition', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('打开二级页'));
    await tester.pump();
    await tester.pump(AppMotion.page ~/ 2);

    expect(find.byType(SharedAxisTransition), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.text('二级页'), findsOneWidget);
  });

  testWidgets('预测性返回手势跟手预览，取消后停留在原页面', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('打开二级页'));
    await tester.pumpAndSettle();
    expect(find.text('二级页'), findsOneWidget);

    final startOffset = tester.getTopLeft(find.text('二级页'));

    await _sendBackGesture(tester, 'startBackGesture', {
      'touchOffset': <double>[5.0, 300.0],
      'progress': 0.0,
      'swipeEdge': 0,
    });
    await tester.pump();

    await _sendBackGesture(tester, 'updateBackGestureProgress', {
      'x': 100.0,
      'y': 300.0,
      'progress': 0.35,
      'swipeEdge': 0,
    });
    await tester.pump();

    // 跟手：SharedAxis 由 route.animation 驱动，页面随手势移动。
    final draggedOffset = tester.getTopLeft(find.text('二级页'));
    expect(draggedOffset.dx, greaterThan(startOffset.dx));

    await _sendBackGesture(
      tester,
      'cancelBackGesture',
      const <String, dynamic>{},
    );
    await tester.pumpAndSettle();
    expect(find.text('二级页'), findsOneWidget);
    expect(tester.getTopLeft(find.text('二级页')).dx, startOffset.dx);

    // 正常提交：返回上一页。
    await _sendBackGesture(tester, 'startBackGesture', {
      'touchOffset': <double>[5.0, 300.0],
      'progress': 0.0,
      'swipeEdge': 0,
    });
    await tester.pump();
    await _sendBackGesture(
      tester,
      'commitBackGesture',
      const <String, dynamic>{},
    );
    await tester.pumpAndSettle();
    expect(find.text('二级页'), findsNothing);
    expect(find.text('打开二级页'), findsOneWidget);
  });
}

Widget _app() {
  return MaterialApp(
    theme: AppTheme.light().copyWith(platform: TargetPlatform.android),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const Scaffold(body: Center(child: Text('二级页'))),
              ),
            ),
            child: const Text('打开二级页'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _sendBackGesture(
  WidgetTester tester,
  String method,
  Map<String, dynamic> arguments,
) async {
  final message = const StandardMethodCodec().encodeMethodCall(
    MethodCall(method, arguments),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    message,
    (_) {},
  );
}
