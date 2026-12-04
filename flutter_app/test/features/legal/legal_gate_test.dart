// 启动门禁的 widget 测试：首次启动、已同意、版本升级后重新弹出、跳过登录、不同意退出，
// 并用 Fake repository + NetworkSpy 断言「同意前网络调用为零」。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/app/app.dart';
import 'package:dayu_zhishui/app/app_exit.dart';
import 'package:dayu_zhishui/app/channel_app_exit.dart';
import 'package:dayu_zhishui/app/native_entry_source.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_state_repository.dart';
import 'package:dayu_zhishui/data/repositories/login_repository.dart';
import 'package:dayu_zhishui/data/repositories/login_status_repository.dart';
import 'package:dayu_zhishui/data/repositories/scan_repository.dart';
import 'package:dayu_zhishui/data/repositories/score_repository.dart';
import 'package:dayu_zhishui/data/repositories/settings_repository.dart';
import 'package:dayu_zhishui/data/repositories/stats_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';
import 'package:dayu_zhishui/data/repositories/update_repository.dart';
import 'package:dayu_zhishui/data/repositories/wallet_repository.dart';
import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_legal.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/theme.dart';

import '../../support/fake_native_entry_source.dart';
import '../../support/network_spy.dart';

class _RecordingExit implements AppExit {
  int calls = 0;

  @override
  Future<void> exit() async {
    calls++;
  }
}

void main() {
  final agreedAt = DateTime(2026, 12, 3, 20, 30);

  /// 预置同意记录。键名规则见 consent_store_test.dart 的说明。
  Future<void> seedConsent({String? version}) async {
    if (version == null) {
      SharedPreferences.setMockInitialValues({});
    } else {
      SharedPreferences.setMockInitialValues({
        'legal.consent_version': version,
        'legal.consent_at': agreedAt.millisecondsSinceEpoch,
      });
    }
  }

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  testWidgets('首次启动：先显示使用须知，不构建应用外壳，网络调用为零', (tester) async {
    await seedConsent();
    final spy = NetworkSpy();
    final exit = _RecordingExit();
    await tester.pumpWidget(_app(await prefs(), spy, exit));
    await tester.pump();

    // 使用须知页：标题、摘要、两个完整文本入口、底部两个按钮。
    expect(find.text(LegalStrings.noticeTitle), findsWidgets);
    expect(find.text(LegalStrings.summaryNonOfficial), findsOneWidget);
    // 摘要区可滚动：两个完整文本入口与后面的条目需要滚动后才在视口中。
    final summaryScroll = find.byType(Scrollable).first;
    await tester.dragUntilVisible(
      find.text(LegalStrings.viewFullPrivacy),
      summaryScroll,
      const Offset(0, -200),
    );
    expect(find.text(LegalStrings.viewFullDisclaimer), findsOneWidget);
    expect(find.text(LegalStrings.viewFullPrivacy), findsOneWidget);
    await tester.dragUntilVisible(
      find.text(LegalStrings.summaryTasks),
      summaryScroll,
      const Offset(0, 200),
    );
    expect(find.text(LegalStrings.summaryTasks), findsOneWidget);
    expect(find.text(LegalStrings.agree), findsOneWidget);
    expect(find.text(LegalStrings.disagree), findsOneWidget);

    // 没有预先勾选的复选框。
    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(Switch), findsNothing);

    // 应用外壳（首页/任务/我的）未被构建。
    expect(find.text(AppStrings.homeTitle), findsNothing);
    expect(find.text(AppStrings.navHome), findsNothing);
    expect(find.text(mePageTitle), findsNothing);

    // 关键断言：同意之前没有任何网络调用（更新检查、设备同步等都未发生）。
    expect(spy.calls, isEmpty, reason: '同意前发生了网络调用：${spy.names}');
    expect(exit.calls, 0);
  });

  testWidgets('使用须知可滚动到结尾，完整条款页显示版本', (tester) async {
    await seedConsent();
    await tester.pumpWidget(
      _app(await prefs(), NetworkSpy(), _RecordingExit()),
    );
    await tester.pump();

    await tester.dragUntilVisible(
      find.text(LegalStrings.viewFullPrivacy),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await tester.tap(find.text(LegalStrings.viewFullPrivacy));
    await tester.pumpAndSettle();

    // 阅读页标题带版本号，正文来自 assets/legal/privacy.md。
    expect(
      find.text(
        LegalStrings.docTitle(LegalStrings.privacyTitle, kLegalVersion),
      ),
      findsWidgets,
    );
    expect(find.textContaining('本应用在本机保存哪些数据'), findsOneWidget);
  });

  testWidgets('同意后进入欢迎/登录引导页，此时仍不联网', (tester) async {
    await seedConsent();
    final spy = NetworkSpy();
    await tester.pumpWidget(_app(await prefs(), spy, _RecordingExit()));
    await tester.pump();

    await tester.tap(find.text(LegalStrings.agree));
    await tester.pumpAndSettle();

    expect(find.text(LegalStrings.welcomeTitle), findsOneWidget);
    expect(find.text(LoginStrings.phoneLabel), findsWidgets);
    // 「暂不登录，先看看」固定在底部，不随表单滚动。
    expect(find.text(LegalStrings.welcomeLater), findsOneWidget);
    expect(find.text(AppStrings.homeTitle), findsNothing);
    expect(spy.calls, isEmpty, reason: '欢迎页发生了网络调用：${spy.names}');

    // 同意记录已写入：版本 + 时间。
    final store = ConsentStore(await prefs());
    final record = store.read();
    expect(record?.version, kLegalVersion);
    expect(record?.agreedAt.millisecondsSinceEpoch, isNotNull);
  });

  testWidgets('跳过登录后进入未登录首页，之后不再弹出', (tester) async {
    await seedConsent();
    final spy = NetworkSpy();
    // 未登录账号状态：与原生 AccountStore 为空时的 dashboardSummary 一致。
    await tester.pumpWidget(
      _app(
        await prefs(),
        spy,
        _RecordingExit(),
        dashboard: DashboardSummary(
          accountTitle: '未登录',
          accountSubtitle: '',
          scoreTitle: '',
          scoreSubtitle: '',
          hasAccount: false,
          hasAppToken: false,
          hasDevices: false,
          accountCount: 0,
          devices: const <DeviceInfo>[],
          usage: UsageSummary(
            todayCostText: '¥0.00',
            monthCostText: '¥0.00',
            yearCostText: '¥0.00',
            todayWaterText: '',
            monthWaterText: '',
            yearWaterText: '',
            syncNote: '',
            showWaterEstimate: false,
          ),
          appLoginStatusText: '',
          alipayLoginStatusText: '',
          pointsKnown: false,
          pointsEnabled: false,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text(LegalStrings.agree));
    await tester.pumpAndSettle();

    await tester.tap(find.text(LegalStrings.welcomeLater));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.homeTitle), findsOneWidget);
    expect(find.text(AppStrings.notLoggedInTitle), findsOneWidget);
    expect(find.text(LegalStrings.noticeTitle), findsNothing);
    expect(find.text(LegalStrings.welcomeTitle), findsNothing);

    // 进入应用后才会开始正常的启动流程（这里只要求「同意前为零」，进入后允许联网）。
    expect(spy.calls, isNotEmpty, reason: '进入外壳后应恢复正常的启动请求');
  });

  testWidgets('已同意（版本一致）：直接进入应用，不再显示使用须知', (tester) async {
    await seedConsent(version: kLegalVersion);
    final spy = NetworkSpy();
    await tester.pumpWidget(_app(await prefs(), spy, _RecordingExit()));
    await tester.pumpAndSettle();

    expect(find.text(LegalStrings.noticeTitle), findsNothing);
    expect(find.text(LegalStrings.welcomeTitle), findsNothing);
    expect(find.text(AppStrings.homeTitle), findsOneWidget);
    // 直接进入应用：启动流程允许联网；R1 起更新检查暂停（kAppUpdateCheckEnabled = false），
    // 这里的调用来自账号/首页等启动请求。
    expect(spy.calls, isNotEmpty);
  });

  testWidgets('条款版本升级后重新展示使用须知', (tester) async {
    await seedConsent(version: '2020-01-01-1');
    final spy = NetworkSpy();
    await tester.pumpWidget(_app(await prefs(), spy, _RecordingExit()));
    await tester.pump();

    expect(find.text(LegalStrings.noticeTitle), findsWidgets);
    expect(find.text(AppStrings.homeTitle), findsNothing);
    expect(spy.calls, isEmpty, reason: '旧版本同意记录不应跳过须知：${spy.names}');
  });

  testWidgets('不同意并退出：确认后请求关闭应用，同意记录不写入', (tester) async {
    await seedConsent();
    final exit = _RecordingExit();
    await tester.pumpWidget(_app(await prefs(), NetworkSpy(), exit));
    await tester.pump();

    await tester.tap(find.text(LegalStrings.disagree));
    await tester.pumpAndSettle();
    // 先二次确认，避免误触导致直接退出。
    expect(find.text(LegalStrings.disagreeDialogTitle), findsOneWidget);
    await tester.tap(find.text(LegalStrings.disagreeDialogConfirm));
    await tester.pumpAndSettle();

    expect(exit.calls, 1);
    expect(ConsentStore(await prefs()).read(), isNull);
  });

  testWidgets('不同意确认框里点「返回阅读」不会退出', (tester) async {
    await seedConsent();
    final exit = _RecordingExit();
    await tester.pumpWidget(_app(await prefs(), NetworkSpy(), exit));
    await tester.pump();

    await tester.tap(find.text(LegalStrings.disagree));
    await tester.pumpAndSettle();
    await tester.tap(find.text(LegalStrings.disagreeDialogCancel));
    await tester.pumpAndSettle();

    expect(exit.calls, 0);
    expect(find.text(LegalStrings.noticeTitle), findsWidgets);
  });

  testWidgets('系统返回键视为不同意', (tester) async {
    await seedConsent();
    final exit = _RecordingExit();
    await tester.pumpWidget(_app(await prefs(), NetworkSpy(), exit));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text(LegalStrings.disagreeDialogTitle), findsOneWidget);
    await tester.tap(find.text(LegalStrings.disagreeDialogConfirm));
    await tester.pumpAndSettle();
    expect(exit.calls, 1);
  });

  testWidgets('字体 200% 下使用须知与欢迎页不溢出', (tester) async {
    await seedConsent();
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      _app(await prefs(), NetworkSpy(), _RecordingExit()),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text(LegalStrings.agree), findsOneWidget);

    await tester.tap(find.text(LegalStrings.agree));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(LegalStrings.welcomeTitle), findsOneWidget);
  });

  testWidgets('使用须知在深色主题下可读（不抛出溢出/对比异常）', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefsInstance = await prefs();
    // 通过主题控制器切到深色（与用户在外观页的操作一致）：使用须知不另设主题，
    // 应随应用主题一起变化。
    ThemeStore(
      prefsInstance,
    ).write(ThemeStore(prefsInstance).read().copyWith(mode: AppThemeMode.dark));
    await tester.pumpWidget(
      _app(prefsInstance, NetworkSpy(), _RecordingExit()),
    );
    await tester.pump();

    final titleContext = tester.element(
      find.text(LegalStrings.noticeTitle, skipOffstage: true).first,
    );
    expect(Theme.of(titleContext).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });
}

Widget _app(
  SharedPreferences prefs,
  NetworkSpy spy,
  AppExit exit, {
  DashboardSummary? dashboard,
}) {
  final scenario = FakeScenario.data;
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appExitProvider.overrideWithValue(exit),
      nativeEntrySourceProvider.overrideWithValue(FakeNativeEntrySource()),
      loginRepositoryProvider.overrideWithValue(
        SpyLoginRepository(FakeLoginRepository(scenario), spy),
      ),
      accountRepositoryProvider.overrideWithValue(
        SpyAccountRepository(
          FakeAccountRepository(scenario),
          spy,
          dashboardOverride: dashboard,
        ),
      ),
      deviceRepositoryProvider.overrideWithValue(
        SpyDeviceRepository(FakeDeviceRepository(scenario), spy),
      ),
      deviceStateRepositoryProvider.overrideWithValue(
        FakeDeviceStateRepository(),
      ),
      loginStatusRepositoryProvider.overrideWithValue(
        SpyLoginStatusRepository(FakeLoginStatusRepository()),
      ),
      scanRepositoryProvider.overrideWithValue(
        SpyScanRepository(FakeScanRepository(scenario)),
      ),
      walletRepositoryProvider.overrideWithValue(
        SpyWalletRepository(FakeWalletRepository(scenario), spy),
      ),
      scoreRepositoryProvider.overrideWithValue(
        SpyScoreRepository(FakeScoreRepository(scenario), spy),
      ),
      taskRepositoryProvider.overrideWithValue(
        SpyTaskRepository(FakeTaskRepository(scenario), spy),
      ),
      taskRunRepositoryProvider.overrideWithValue(
        SpyTaskRunRepository(FakeTaskRunRepository()),
      ),
      statsRepositoryProvider.overrideWithValue(
        SpyStatsRepository(FakeStatsRepository(scenario), spy),
      ),
      settingsRepositoryProvider.overrideWithValue(
        SpySettingsRepository(FakeSettingsRepository(scenario)),
      ),
      updateRepositoryProvider.overrideWithValue(
        SpyUpdateRepository(FakeUpdateRepository(scenario), spy),
      ),
    ],
    child: const WaterWidgetApp(),
  );
}

/// 「我的」页标题（避免在测试里再 import 一个 l10n 文件造成名字冲突）。
const String mePageTitle = '我的';
