import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/login_status_repository.dart';
import 'package:dayu_zhishui/data/repositories/settings_repository.dart';
import 'package:dayu_zhishui/data/repositories/update_repository.dart';
import 'package:dayu_zhishui/features/me/me_page.dart';
import 'package:dayu_zhishui/features/me/widgets/account_tile.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';
import 'package:dayu_zhishui/theme/app_theme.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

import '../../support/memory_account_repository.dart';

void main() {
  testWidgets('数据态显示当前账号、单一登录状态与设置分组', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('默认账户'), findsWidgets);
    expect(find.text('138****8000'), findsWidgets);
    // 当前账号卡 1 个 + 每个账号卡各 1 个登录状态 Chip（F1：不再有积分登录状态）。
    expect(find.text(MeStrings.accountLoginValid), findsNWidgets(2));
    expect(find.text(MeStrings.accountLoginNone), findsOneWidget);
    expect(find.text('用水登录'), findsNothing);
    expect(find.text('积分登录'), findsNothing);
    expect(find.text(MeStrings.accountAdd), findsOneWidget);
    expect(find.text(MeStrings.settingsAppearance), findsOneWidget);
    expect(find.text(MeStrings.settingsWater), findsOneWidget);
    expect(find.text(MeStrings.autoTaskTitle), findsOneWidget);
    expect(find.text('2 台设备'), findsWidgets);
    // F9：R1 隐藏的更新入口已恢复。
    expect(find.text(MeStrings.settingsUpdate), findsOneWidget);
  });

  testWidgets('每个账号只有一个登录状态 Chip', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final tiles = find.byType(AccountTile);
    expect(tiles, findsNWidgets(2));
    for (var index = 0; index < 2; index++) {
      expect(
        find.descendant(of: tiles.at(index), matching: find.byType(StatusChip)),
        findsOneWidget,
      );
    }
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

  testWidgets('重新登录只有一个入口，且进入统一登录页', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final tiles = find.byType(AccountTile);
    for (var index = 0; index < 2; index++) {
      expect(
        find.descendant(
          of: tiles.at(index),
          matching: find.widgetWithText(TextButton, MeStrings.accountRelogin),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.widgetWithText(TextButton, MeStrings.accountRelogin),
      findsNWidgets(2),
    );

    await tester.tap(find.text(MeStrings.accountRelogin).first);
    await tester.pumpAndSettle();

    // 统一登录页：没有通道选择，标题只有「重新登录」。
    expect(find.text(LoginStrings.reloginTitle), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('缺少积分凭据时提供「验证积分功能」并打开验证页', (tester) async {
    _setPhoneSize(tester);
    final repository = MemoryAccountRepository([
      AccountSummary(
        accountId: 'acct-1',
        maskedPhone: '138****8000',
        title: '默认账户',
        isCurrent: true,
        appLoginStatus: '有效',
        alipayLoginStatus: '随用水登录可用',
        deviceSummary: '2 台设备',
        hasAppToken: true,
        hasPointsToken: false,
      ),
    ]);
    await tester.pumpWidget(_app(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.accountVerifyPoints), findsOneWidget);
    await tester.tap(find.text(MeStrings.accountVerifyPoints));
    await tester.pumpAndSettle();

    expect(find.text(LoginStrings.verifyTitle), findsOneWidget);
    expect(find.text(LoginStrings.verifySubtitle), findsOneWidget);
  });

  testWidgets('没有账号时显示空态与添加入口，设置仍可用', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(
      _app(repository: MemoryAccountRepository(const [])),
    );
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
      accountRepositoryProvider.overrideWithValue(
        repository ?? MemoryAccountRepository(fakeAccounts()),
      ),
      settingsRepositoryProvider.overrideWithValue(
        FakeSettingsRepository(FakeScenario.data),
      ),
      loginStatusRepositoryProvider.overrideWithValue(
        FakeLoginStatusRepository(),
      ),
      updateRepositoryProvider.overrideWithValue(
        FakeUpdateRepository(FakeScenario.data),
      ),
    ],
    child: MaterialApp(theme: AppTheme.light(), home: const MePage()),
  );
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
