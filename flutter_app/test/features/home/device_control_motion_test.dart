import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/account_repository.dart';
import 'package:water_widget/data/repositories/device_repository.dart';
import 'package:water_widget/data/repositories/device_state_repository.dart';
import 'package:water_widget/data/repositories/score_repository.dart';
import 'package:water_widget/data/repositories/stats_repository.dart';
import 'package:water_widget/data/repositories/wallet_repository.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/home/home_page.dart';
import 'package:water_widget/features/home/widgets/home_device_tile.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

void main() {
  testWidgets('idle → running → idle：形状 1000→16→1000，文案与波浪进度同步', (
    tester,
  ) async {
    _setPhoneSize(tester);
    final state = FakeDeviceStateRepository();
    await tester.pumpWidget(_app(state: state));
    await tester.pumpAndSettle();

    expect(_radius(tester), AppCorner.full);
    expect(find.byType(WavyProgressIndicator), findsNothing);
    expect(find.text(AppStrings.deviceStart), findsNWidgets(2));

    state.emit(_control(active: true));
    await tester.pump();
    // 事件经过 broadcast 流异步投递，第二帧才按 running 重建并开始形变。
    await tester.pump();
    await tester.pump(AppMotion.morph ~/ 2);
    final mid = _radius(tester);
    expect(mid, greaterThan(AppCorner.md));
    expect(mid, lessThan(AppCorner.full));

    await tester.pump(AppMotion.morph);
    expect(_radius(tester), AppCorner.md);
    expect(find.text(AppStrings.deviceStop), findsOneWidget);
    expect(find.byType(WavyProgressIndicator), findsOneWidget);

    state.emit(_control(active: false));
    await tester.pumpAndSettle();
    expect(_radius(tester), AppCorner.full);
    expect(find.byType(WavyProgressIndicator), findsNothing);
    expect(find.text(AppStrings.deviceStart), findsNWidgets(2));
  });

  testWidgets('形变前后按钮尺寸/位置不变，第二台设备不被挤动', (tester) async {
    _setPhoneSize(tester);
    final state = FakeDeviceStateRepository();
    await tester.pumpWidget(_app(state: state));
    await tester.pumpAndSettle();

    Finder buttonOf(int index) => find.descendant(
      of: find.byType(HomeDeviceTile).at(index),
      matching: find.byType(MorphActionButton),
    );

    final firstBefore = tester.getRect(buttonOf(0));
    final secondBefore = tester.getRect(buttonOf(1));

    state.emit(_control(active: true));
    await tester.pump();
    await tester.pump(AppMotion.morph);

    final firstAfter = tester.getRect(buttonOf(0));
    expect(firstAfter.left, closeTo(firstBefore.left, 0.01));
    expect(firstAfter.top, closeTo(firstBefore.top, 0.01));
    expect(firstAfter.width, closeTo(firstBefore.width, 0.01));
    expect(firstAfter.height, closeTo(firstBefore.height, 0.01));
    // 同一行、后续卡片都不因形变或进度出现而移动。
    expect(tester.getRect(buttonOf(1)), secondBefore);
  });

  testWidgets('启动失败：形状回弹为胶囊并提示，不进入运行态', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(devices: _FailingStartRepository()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(HomeDeviceTile).first,
        matching: find.widgetWithText(FilledButton, AppStrings.deviceStart),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('网络不可用'), findsWidgets);
    expect(_radius(tester), AppCorner.full);
    expect(find.byType(WavyProgressIndicator), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('形变动画期间按钮仍可点击，停止请求进行中防重复', (tester) async {
    _setPhoneSize(tester);
    final devices = _HangingStopRepository();
    final state = FakeDeviceStateRepository();
    await tester.pumpWidget(_app(devices: devices, state: state));
    await tester.pumpAndSettle();

    state.emit(_control(active: true));
    await tester.pump();
    // 形变进行到一半时点「停止」——动画不得阻塞输入。
    await tester.pump(AppMotion.morph ~/ 3);
    await tester.tap(
      find.descendant(
        of: find.byType(HomeDeviceTile).first,
        matching: find.text(AppStrings.deviceStop),
      ),
    );
    await tester.pump();
    expect(devices.stopCalls, 1);

    // 停止请求进行中：按钮禁用，重复点击不再发请求。
    await tester.tap(
      find.descendant(
        of: find.byType(HomeDeviceTile).first,
        matching: find.byType(FilledButton),
      ),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(devices.stopCalls, 1);

    devices.stopCompleter.complete(const Ok<String>(''));
    await tester.pump();
    // 运行中的波浪进度会持续播放，不能 pumpAndSettle；先结束接水再等形态回弹。
    state.emit(_control(active: false));
    await tester.pump();
    await tester.pump(AppMotion.morph);
  });

  testWidgets('按钮语义：进行中读作「启动中」，可点击时暴露点击动作', (tester) async {
    final handle = tester.ensureSemantics();
    _setPhoneSize(tester);
    final state = FakeDeviceStateRepository();
    await tester.pumpWidget(_app(state: state));
    await tester.pumpAndSettle();

    var data = tester
        .getSemantics(
          find.descendant(
            of: find.byType(HomeDeviceTile).first,
            matching: find.byType(MorphActionButton),
          ),
        )
        .getSemanticsData();
    expect(data.label, AppStrings.deviceStart);
    expect(data.hasAction(SemanticsAction.tap), isTrue);

    state.emit(_control(active: true));
    await tester.pump();
    await tester.pump();
    data = tester
        .getSemantics(
          find.descendant(
            of: find.byType(HomeDeviceTile).first,
            matching: find.byType(MorphActionButton),
          ),
        )
        .getSemanticsData();
    expect(data.label, AppStrings.deviceStop);
    handle.dispose();
  });

  testWidgets('启动成功发出一次轻触觉', (tester) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add('${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(HomeDeviceTile).first,
        matching: find.widgetWithText(FilledButton, AppStrings.deviceStart),
      ),
    );
    await tester.pumpAndSettle();

    expect(haptics, contains('HapticFeedbackType.lightImpact'));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('系统移除动画：形状立即到位，波浪进度不产生持续帧', (tester) async {
    _setPhoneSize(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final state = FakeDeviceStateRepository();
    await tester.pumpWidget(_app(state: state));
    await tester.pumpAndSettle();

    state.emit(_control(active: true));
    await tester.pump();
    await tester.pump();
    // 一次状态切换的收尾帧（零时长动画）走完后不应再有 Ticker。
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      MediaQuery.disableAnimationsOf(tester.element(find.byType(HomePage))),
      isTrue,
    );
    expect(_radius(tester), AppCorner.md);
    expect(find.byType(WavyProgressIndicator), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
  });
}

Widget _app({DeviceRepository? devices, FakeDeviceStateRepository? state}) {
  return ProviderScope(
    overrides: [
      accountRepositoryProvider.overrideWithValue(
        FakeAccountRepository(FakeScenario.data),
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
        FakeScoreRepository(FakeScenario.data),
      ),
      statsRepositoryProvider.overrideWithValue(
        FakeStatsRepository(FakeScenario.data),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: HomePage(onOpenMe: () {}),
    ),
  );
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

DeviceControlState _control({required bool active}) => DeviceControlState(
  active: active,
  deviceId: active ? 'dev-1' : '',
  starting: false,
);

double _radius(WidgetTester tester) {
  final button = tester.widget<FilledButton>(
    find.descendant(
      of: find.byType(HomeDeviceTile).first,
      matching: find.byType(FilledButton),
    ),
  );
  final shape = button.style!.shape!.resolve(
    <WidgetState>{},
  ) as RoundedSuperellipseBorder;
  return shape.borderRadius.resolve(TextDirection.ltr).topLeft.x;
}

class _FailingStartRepository extends FakeDeviceRepository {
  _FailingStartRepository() : super(FakeScenario.data, stateful: true);

  @override
  Future<Result<DeviceStartResult>> startDevice(String deviceId) async =>
      const Err<DeviceStartResult>(
        AppError(AppErrorCode.network, '网络不可用', 'NETWORK'),
      );
}

class _HangingStopRepository extends FakeDeviceRepository {
  _HangingStopRepository() : super(FakeScenario.data, stateful: true);

  final Completer<Result<String>> stopCompleter = Completer<Result<String>>();
  int stopCalls = 0;

  @override
  Future<Result<String>> stopDevice(String deviceId) {
    stopCalls++;
    return stopCompleter.future;
  }
}
