import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:water_widget/features/me/appearance_page.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/theme.dart';

Future<void> _tapMode(WidgetTester tester, int index) async {
  final rect = tester.getRect(find.byType(M3EButtonGroup));
  await tester.tapAt(
    Offset(rect.left + rect.width * ((index + 0.5) / 3), rect.center.dy),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('动态取色不可用时禁用开关并说明原因', (tester) async {
    final harness = await _Harness.create();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.appearanceDynamicUnsupported), findsOneWidget);
    final toggle = tester.widget<Switch>(find.byType(Switch).first);
    expect(toggle.onChanged, isNull);
    expect(harness.current.dynamicColor, isFalse);
  });

  testWidgets('深色模式三档与纯黑开关写入 ThemeController', (tester) async {
    final harness = await _Harness.create();
    await tester.pumpWidget(harness.app());

    await _tapMode(tester, 2);
    await tester.pumpAndSettle();
    expect(harness.current.mode, AppThemeMode.dark);

    await tester.tap(find.text(MeStrings.appearanceBlack));
    await tester.pumpAndSettle();
    expect(harness.current.mode, AppThemeMode.black);

    await _tapMode(tester, 1);
    await tester.pumpAndSettle();
    expect(harness.current.mode, AppThemeMode.light);
  });

  testWidgets('种子色从底部弹窗选择后生效', (tester) async {
    final harness = await _Harness.create();
    await tester.pumpWidget(harness.app());

    await tester.tap(find.text(MeStrings.appearanceSeedColor));
    await tester.pumpAndSettle();
    expect(find.text(MeStrings.appearanceSeedSheetTitle), findsOneWidget);

    await tester.tap(find.text(MeStrings.appearanceSeedIndigo));
    await tester.pumpAndSettle();

    expect(harness.current.seedColor, AppColors.seeds[1]);
    expect(find.text(MeStrings.appearanceSeedSheetTitle), findsNothing);
  });
}

class _Harness {
  _Harness(this.container);

  final ProviderContainer container;

  ThemeSettings get current => container.read(themeControllerProvider);

  static Future<_Harness> create() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    return _Harness(container);
  }

  Widget app() {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(seedColor: current.seedColor),
        home: const AppearancePage(),
      ),
    );
  }
}
