import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/app/app_routes.dart';
import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_state_repository.dart';
import 'package:dayu_zhishui/data/repositories/score_repository.dart';
import 'package:dayu_zhishui/data/repositories/stats_repository.dart';
import 'package:dayu_zhishui/data/repositories/wallet_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/home/home_page.dart';
import 'package:dayu_zhishui/features/home/widgets/home_device_tile.dart';
import 'package:dayu_zhishui/features/home/widgets/home_quota_card.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_consumption.dart';
import 'package:dayu_zhishui/l10n/strings_device_add.dart';
import 'package:dayu_zhishui/l10n/strings_quota.dart';
import 'package:dayu_zhishui/theme/app_theme.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

void main() {
  group('首页四种状态', () {
    testWidgets('加载态显示骨架屏', (tester) async {
      _setPhoneSize(tester);
      await tester.pumpWidget(_app(account: _HangingAccountRepository()));
      await tester.pump();

      expect(find.byType(LoadingSkeleton), findsWidgets);
      expect(find.text(AppStrings.homeTitle), findsOneWidget);
    });

    testWidgets('未登录显示空态并可前往我的页', (tester) async {
      _setPhoneSize(tester);
      var openMe = 0;
      await tester.pumpWidget(
        _app(
          account: FakeAccountRepository(
            FakeScenario.data,
            dashboard: _loggedOutDashboard(),
          ),
          onOpenMe: () => openMe++,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.notLoggedInTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.goToMe));
      expect(openMe, 1);
    });

    testWidgets('网络错误可重试，重试后显示数据', (tester) async {
      _setPhoneSize(tester);
      final account = _FlakyAccountRepository();
      await tester.pumpWidget(_app(account: account));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.loadFailedTitle), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);

      await tester.tap(find.text(AppStrings.retry));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.loadFailedTitle), findsNothing);
      expect(find.byType(HomeQuotaCard), findsOneWidget);
      expect(account.calls, 2);
    });

    testWidgets('加载超时后骨架屏停止并显示可重试错误', (tester) async {
      _setPhoneSize(tester);
      final account = _TimeoutAccountRepository();
      await tester.pumpWidget(_app(account: account));
      await tester.pump();

      expect(find.byType(LoadingSkeleton), findsWidgets);
      // 加载中骨架屏脉冲是唯一在跑的动画。
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      account.completer.complete(
        const Err<DashboardSummary>(
          AppError(AppErrorCode.network, '请求超时', 'NETWORK'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(LoadingSkeleton), findsNothing);
      expect(find.text(AppStrings.loadFailedTitle), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);
      // 超时后没有残留的无限循环动画。
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('下拉刷新是首页唯一刷新入口，并触发一次刷新', (tester) async {
      _setPhoneSize(tester);
      final account = _CountingAccountRepository();
      await tester.pumpWidget(_app(account: account));
      await tester.pumpAndSettle();
      expect(account.calls, 1);

      expect(find.byType(M3ERefreshIndicator), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsNothing);

      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 320),
        1200,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(account.calls, 2);
    });

    testWidgets('登录失效提示去我的页重新登录', (tester) async {
      _setPhoneSize(tester);
      var openMe = 0;
      await tester.pumpWidget(
        _app(
          account: _AuthExpiredAccountRepository(),
          onOpenMe: () => openMe++,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.loginExpiredTitle), findsOneWidget);
      expect(find.textContaining('重新登录'), findsWidgets);
      await tester.tap(find.text(AppStrings.goToMe));
      expect(openMe, 1);
    });

    testWidgets('数据态展示额度、统计、账号标签与设备', (tester) async {
      _setPhoneSize(tester);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      expect(find.textContaining('12.34'), findsWidgets);
      expect(find.text('¥0.35'), findsOneWidget);
      expect(find.text('100 L'), findsOneWidget);
      expect(find.text('138****8000'), findsOneWidget);
      expect(find.text('客厅水表'), findsOneWidget);
      expect(find.text('厨房水表'), findsOneWidget);
      // 没有任何刷新按钮。
      expect(find.byIcon(Icons.refresh), findsNothing);
    });

    testWidgets('设备为空时只保留分区标题右侧的添加入口', (tester) async {
      _setPhoneSize(tester);
      await tester.pumpWidget(
        _app(
          devices: FakeDeviceRepository(FakeScenario.data, devices: const []),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.devicesEmptyTitle), findsOneWidget);
      expect(find.byType(M3EFabMenu), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, AppStrings.addDevice),
        findsNothing,
      );
    });
  });

  group('首页设备交互', () {
    testWidgets('启动按钮进行中禁用，重复点击只调用一次', (tester) async {
      _setPhoneSize(tester);
      final devices = _HangingStartRepository();
      await tester.pumpWidget(_app(devices: devices));
      await tester.pumpAndSettle();

      final tile = find.byType(HomeDeviceTile).first;
      await tester.tap(
        find.descendant(
          of: tile,
          matching: find.widgetWithText(M3EButton, AppStrings.deviceStart),
        ),
      );
      await tester.pump();

      // F4：进行中按钮文字仍是「启动」（保持两字宽度不挤动布局），
      // 图标位置换成加载圈，无障碍标签是「启动中」。
      final busyButton = find.descendant(
        of: tile,
        matching: find.byType(M3EButton),
      );
      expect(tester.widget<M3EButton>(busyButton).onPressed, isNull);
      expect(
        find.descendant(of: tile, matching: find.byType(M3ELoadingIndicator)),
        findsOneWidget,
      );

      await tester.tap(busyButton, warnIfMissed: false);
      await tester.pump();
      expect(devices.startCalls, 1);

      devices.completer.complete(
        Ok<DeviceStartResult>(
          DeviceStartResult(result: WaterStartResultEnum.started, message: ''),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deviceStarted), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('删除需要二次确认，可撤销', (tester) async {
      _setPhoneSize(tester);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(AppStrings.deviceMenu).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.deviceMenuDelete));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.deviceDeleteTitle), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.deviceMenuDelete),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('设备已从本地移除'), findsOneWidget);
      expect(find.text(AppStrings.undo), findsOneWidget);

      await tester.tap(find.text(AppStrings.undo));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deviceUndoHint), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('取消删除不改变设备列表', (tester) async {
      _setPhoneSize(tester);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(AppStrings.deviceMenu).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.deviceMenuDelete));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.deviceDeleteTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(find.text('客厅水表'), findsOneWidget);
    });

    testWidgets('统计算信息图标弹出说明', (tester) async {
      _setPhoneSize(tester);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(AppStrings.statsInfoTitle));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.statsInfoTitle), findsOneWidget);
      expect(find.textContaining('水量按统一比例估算'), findsOneWidget);
    });
  });

  group('首页入口路由', () {
    testWidgets('额度卡、统计卡、添加设备分别进入二级页', (tester) async {
      _setPhoneSize(tester);
      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(HomeQuotaCard));
      await tester.pumpAndSettle();
      expect(find.text(QuotaStrings.title), findsWidgets);
      expect(find.text('家庭钱包'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.statsToday));
      await tester.pumpAndSettle();
      expect(find.text(ConsumptionStrings.title), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byType(M3EFabMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.addDeviceManual));
      await tester.pumpAndSettle();
      expect(find.text(DeviceAddStrings.title), findsWidgets);
    });
  });

  testWidgets('字体放大 200% 首页不溢出', (tester) async {
    _setPhoneSize(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // 字体放大后设备区在首屏之外，滚动到设备卡再检查布局。
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('客厅水表'), findsOneWidget);
    expect(find.byTooltip(AppStrings.deviceMenu), findsWidgets);
  });

  testWidgets('积分未开通自动弹出引导并保留常驻入口', (tester) async {
    SharedPreferences.setMockInitialValues({});
    _setPhoneSize(tester);
    await tester.pumpWidget(
      _app(
        account: FakeAccountRepository(
          FakeScenario.data,
          dashboard: _noPointsDashboard(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.pointsPromptTitle), findsOneWidget);
    expect(find.text(AppStrings.pointsOpenOfficial), findsOneWidget);

    await tester.tap(find.text(AppStrings.pointsLater));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.pointsPromptTitle), findsNothing);
    expect(find.text(AppStrings.pointsCardTitle), findsOneWidget);
  });

  testWidgets('一键开启积分会调用原生签到并提示成功', (tester) async {
    SharedPreferences.setMockInitialValues({});
    _setPhoneSize(tester);
    final score = FakeScoreRepository(FakeScenario.data);
    await tester.pumpWidget(
      _app(
        account: FakeAccountRepository(
          FakeScenario.data,
          dashboard: _noPointsDashboard(),
        ),
        score: score,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.pointsActivate));
    await tester.pumpAndSettle();

    expect(score.activationCalls, 1);
    expect(find.text(AppStrings.pointsEnabledToast), findsOneWidget);
  });
}

Widget _app({
  AccountRepository? account,
  DeviceRepository? devices,
  FakeDeviceStateRepository? state,
  ScoreRepository? score,
  VoidCallback? onOpenMe,
}) {
  return ProviderScope(
    overrides: [
      accountRepositoryProvider.overrideWithValue(
        account ?? FakeAccountRepository(FakeScenario.data),
      ),
      deviceRepositoryProvider.overrideWithValue(
        devices ?? FakeDeviceRepository(FakeScenario.data, stateful: true),
      ),
      deviceStateRepositoryProvider.overrideWithValue(
        state ?? FakeDeviceStateRepository(),
      ),
      walletRepositoryProvider.overrideWithValue(
        FakeWalletRepository(FakeScenario.data),
      ),
      scoreRepositoryProvider.overrideWithValue(
        score ?? FakeScoreRepository(FakeScenario.data),
      ),
      statsRepositoryProvider.overrideWithValue(
        FakeStatsRepository(FakeScenario.data),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      routes: AppRoutes.routes,
      onUnknownRoute: AppRoutes.onUnknownRoute,
      home: HomePage(onOpenMe: onOpenMe ?? () {}),
    ),
  );
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

DashboardSummary _noPointsDashboard() => DashboardSummary(
  accountTitle: '默认账户',
  accountSubtitle: '登录已完成',
  scoreTitle: '--',
  scoreSubtitle: '钱包 ¥0.00 + 积分未开通',
  hasAccount: true,
  hasAppToken: true,
  hasDevices: true,
  accountCount: 1,
  devices: fakeDevices(),
  usage: fakeUsageSummary(),
  appLoginStatusText: '已登录',
  alipayLoginStatusText: '已登录',
  pointsKnown: true,
  pointsEnabled: false,
);

DashboardSummary _loggedOutDashboard() => DashboardSummary(  accountTitle: '未登录',
  accountSubtitle: '完成用水登录后即可使用设备',
  scoreTitle: '--',
  scoreSubtitle: '登录后查看积分与钱包',
  hasAccount: false,
  hasAppToken: false,
  hasDevices: false,
  accountCount: 0,
  devices: const [],
  usage: fakeUsageSummary(),
  appLoginStatusText: '未完成',
  alipayLoginStatusText: '未完成',
  pointsKnown: false,
  pointsEnabled: false,
);

class _HangingAccountRepository extends FakeAccountRepository {
  _HangingAccountRepository() : super(FakeScenario.data);

  final Completer<Result<DashboardSummary>> _completer =
      Completer<Result<DashboardSummary>>();

  @override
  Future<Result<DashboardSummary>> dashboardSummary() => _completer.future;
}

class _FlakyAccountRepository extends FakeAccountRepository {
  _FlakyAccountRepository() : super(FakeScenario.data);

  int calls = 0;

  @override
  Future<Result<DashboardSummary>> dashboardSummary() async {
    calls++;
    if (calls == 1) {
      return const Err<DashboardSummary>(
        AppError(AppErrorCode.network, '网络不可用', 'NETWORK'),
      );
    }
    return Ok<DashboardSummary>(fakeDashboard());
  }
}

class _AuthExpiredAccountRepository extends FakeAccountRepository {
  _AuthExpiredAccountRepository() : super(FakeScenario.data);

  @override
  Future<Result<DashboardSummary>> dashboardSummary() async =>
      const Err<DashboardSummary>(
        AppError(AppErrorCode.authExpired, '登录状态已失效', 'AUTH_EXPIRED'),
      );
}

class _TimeoutAccountRepository extends FakeAccountRepository {
  _TimeoutAccountRepository() : super(FakeScenario.data);

  final Completer<Result<DashboardSummary>> completer =
      Completer<Result<DashboardSummary>>();

  @override
  Future<Result<DashboardSummary>> dashboardSummary() => completer.future;
}

class _CountingAccountRepository extends FakeAccountRepository {
  _CountingAccountRepository() : super(FakeScenario.data);

  int calls = 0;

  @override
  Future<Result<DashboardSummary>> dashboardSummary() async {
    calls++;
    return super.dashboardSummary();
  }
}

class _HangingStartRepository extends FakeDeviceRepository {
  _HangingStartRepository() : super(FakeScenario.data, stateful: true);

  final Completer<Result<DeviceStartResult>> completer =
      Completer<Result<DeviceStartResult>>();
  int startCalls = 0;

  @override
  Future<Result<DeviceStartResult>> startDevice(String deviceId) {
    startCalls++;
    return completer.future;
  }
}
