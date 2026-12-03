import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/settings_repository.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/me/auto_task_page.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_theme.dart';

void main() {
  testWidgets('数据态显示开关、执行时间与电池优化项', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(_PageSettingsRepository()));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.autoTaskDescription), findsOneWidget);
    expect(find.text(MeStrings.autoTaskEnable), findsOneWidget);
    expect(find.text(MeStrings.autoTaskEveryDay('08:30')), findsWidgets);
    expect(find.text(MeStrings.autoTaskBattery), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('关闭开关写入设置并显示已关闭', (tester) async {
    _setPhoneSize(tester);
    final repository = _PageSettingsRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(repository.enabledWrites, [false]);
    expect(find.text(MeStrings.autoTaskOff), findsOneWidget);
  });

  testWidgets('未授权精确闹钟时显示待授权与授权按钮', (tester) async {
    _setPhoneSize(tester);
    final repository = _PageSettingsRepository(
      data: AutoTaskSettingsData(
        enabled: true,
        hour: 9,
        minute: 0,
        canScheduleExactAlarms: false,
        ignoringBatteryOptimizations: false,
      ),
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.autoTaskPendingAuth), findsOneWidget);
    expect(find.text(MeStrings.autoTaskAllowExactAlarm), findsOneWidget);

    await tester.tap(find.text(MeStrings.autoTaskAllowExactAlarm));
    await tester.pumpAndSettle();

    expect(repository.exactAlarmOpened, isTrue);
  });

  testWidgets('已忽略电池优化时电池项不可再点', (tester) async {
    _setPhoneSize(tester);
    final repository = _PageSettingsRepository(
      data: AutoTaskSettingsData(
        enabled: true,
        hour: 8,
        minute: 30,
        canScheduleExactAlarms: true,
        ignoringBatteryOptimizations: true,
      ),
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.autoTaskBatteryDone), findsOneWidget);
    expect(find.text(MeStrings.autoTaskBattery), findsNothing);
  });

  testWidgets('加载失败显示可重试错误态', (tester) async {
    _setPhoneSize(tester);
    final repository = _PageSettingsRepository()..failRead = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.autoTaskLoadFailed), findsOneWidget);
    expect(find.text(AppStrings.retry), findsOneWidget);

    repository.failRead = false;
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();

    expect(find.text(MeStrings.autoTaskEnable), findsOneWidget);
  });

  testWidgets('字体 200% 不溢出', (tester) async {
    _setPhoneSize(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app(_PageSettingsRepository()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(MeStrings.autoTaskEnable), findsOneWidget);
  });
}

Widget _app(SettingsRepository repository) {
  return ProviderScope(
    overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: const AutoTaskPage(),
    ),
  );
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class _PageSettingsRepository extends FakeSettingsRepository {
  _PageSettingsRepository({AutoTaskSettingsData? data})
      : data = data ??
            AutoTaskSettingsData(
              enabled: true,
              hour: 8,
              minute: 30,
              canScheduleExactAlarms: true,
              ignoringBatteryOptimizations: false,
            ),
        super(FakeScenario.data);

  AutoTaskSettingsData data;
  bool failRead = false;
  bool exactAlarmOpened = false;
  final List<bool> enabledWrites = [];

  @override
  Future<Result<AutoTaskSettingsData>> readAutoTaskSettings() async => failRead
      ? const Err<AutoTaskSettingsData>(
          AppError(AppErrorCode.network, '读取失败', 'NETWORK'),
        )
      : Ok<AutoTaskSettingsData>(data);

  @override
  Future<Result<void>> setAutoTaskEnabled(bool enabled) async {
    enabledWrites.add(enabled);
    data = AutoTaskSettingsData(
      enabled: enabled,
      hour: data.hour,
      minute: data.minute,
      canScheduleExactAlarms: data.canScheduleExactAlarms,
      ignoringBatteryOptimizations: data.ignoringBatteryOptimizations,
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> openExactAlarmSettings() async {
    exactAlarmOpened = true;
    return const Ok<void>(null);
  }
}
