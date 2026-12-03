import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/login_status_repository.dart';
import 'package:water_widget/data/repositories/settings_repository.dart';
import 'package:water_widget/data/repositories/update_repository.dart';
import 'package:water_widget/features/me/me_page.dart';
import 'package:water_widget/features/me/widgets/account_tile.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_login.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_theme.dart';

import '../../support/memory_account_repository.dart';

void main() {
  testWidgets('数据态显示当前账号、两个登录状态与设置分组', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('默认账户'), findsWidgets);
    expect(find.text('138****8000'), findsWidgets);
    expect(find.text('用水登录：有效'), findsOneWidget);
    expect(find.text('积分登录：随用水登录可用'), findsOneWidget);
    expect(find.text(MeStrings.accountAdd), findsOneWidget);
    expect(find.text(MeStrings.settingsAppearance), findsOneWidget);
    expect(find.text(MeStrings.settingsWater), findsOneWidget);
    expect(find.text(MeStrings.autoTaskTitle), findsOneWidget);
    expect(find.text('2 台设备'), findsWidgets);
    expect(find.text(MeStrings.settingsUpdate), findsOneWidget);
  });

  testWidgets('账号列表单选切换：点第二个账号后成为当前账号', (tester) async {
    _setPhoneSize(tester);
    final repository = MemoryAccountRepository(fakeAccounts());
    await tester.pumpWidget(_app(repository: repository));
    await tester.pumpAndSettle();
    expect(
      repository.accountsForTest.firstWhere((a) => a.isCurrent).accountId,
      'acct-1',
    );

    final secondTile = find.byType(AccountTile).at(1);
    await tester.tap(
      find.descendant(of: secondTile, matching: find.text('139****9000')),
    );
    await tester.pumpAndSettle();

    expect(
      repository.accountsForTest.firstWhere((a) => a.isCurrent).accountId,
      'acct-2',
    );
    expect(find.text(MeStrings.accountSwitched), findsOneWidget);
  });

  testWidgets('删除账号必须二次确认，取消后账号保留', (tester) async {
    _setPhoneSize(tester);
    final repository = MemoryAccountRepository(fakeAccounts());
    await tester.pumpWidget(_app(repository: repository));
    await tester.pumpAndSettle();

    await _openDeleteMenu(tester);
    expect(find.text(MeStrings.accountDeleteTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.accountDeleteTitle), findsNothing);
    expect(repository.accountsForTest.length, 2);
  });

  testWidgets('删除账号确认后账号移除并回退到剩余账号', (tester) async {
    _setPhoneSize(tester);
    final repository = MemoryAccountRepository(fakeAccounts());
    await tester.pumpWidget(_app(repository: repository));
    await tester.pumpAndSettle();

    await _openDeleteMenu(tester);
    await tester.tap(
      find.widgetWithText(FilledButton, MeStrings.accountDelete),
    );
    await tester.pumpAndSettle();

    expect(repository.accountsForTest.length, 1);
    expect(find.text(MeStrings.accountDeleted), findsOneWidget);
    expect(find.byType(AccountTile), findsOneWidget);
  });

  testWidgets('每个账号的重新登录入口区分用水与积分通道', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text(MeStrings.accountRelogin).at(1));
    await tester.pumpAndSettle();
    expect(find.text(LoginStrings.reloginPointsTitle), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text(MeStrings.accountRelogin).first);
    await tester.pumpAndSettle();
    expect(find.text(LoginStrings.reloginWaterTitle), findsOneWidget);
  });

  testWidgets('没有账号时显示空态与添加入口，设置仍可用', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(repository: MemoryAccountRepository(const [])));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.accountEmptyTitle), findsOneWidget);
    expect(find.text(MeStrings.settingsAppearance), findsOneWidget);
  });

  testWidgets('字体放大 200% 时我的页不溢出', (tester) async {
    _setPhoneSize(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('默认账户'), findsWidgets);
  });
}

Future<void> _openDeleteMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip(MeStrings.accountMenu).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(MeStrings.accountDelete).last);
  await tester.pumpAndSettle();
}

Widget _app({MemoryAccountRepository? repository}) {
  return ProviderScope(
    overrides: [
      accountRepositoryProvider
          .overrideWithValue(repository ?? MemoryAccountRepository(fakeAccounts())),
      settingsRepositoryProvider
          .overrideWithValue(FakeSettingsRepository(FakeScenario.data)),
      loginStatusRepositoryProvider.overrideWithValue(
        FakeLoginStatusRepository(),
      ),
      updateRepositoryProvider
          .overrideWithValue(FakeUpdateRepository(FakeScenario.data)),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: const MePage(),
    ),
  );
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
