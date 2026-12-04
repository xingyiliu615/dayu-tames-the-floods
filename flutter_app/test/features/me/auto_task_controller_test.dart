import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/settings_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/me/auto_task_controller.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';

void main() {
  test('加载自动任务设置', () async {
    final repository = _ScriptedSettingsRepository();
    final container = _container(repository);
    await container.read(autoTaskControllerProvider.notifier).load();
    final state = container.read(autoTaskControllerProvider);

    expect(state.status, AutoTaskStatus.data);
    expect(state.enabled, isTrue);
    expect(state.hour, 8);
    expect(state.minute, 30);
    expect(state.timeText, '08:30');
    expect(state.needsExactAlarmPermission, isFalse);
  });

  test('已开启但未授权精确闹钟时显示待授权', () async {
    final repository = _ScriptedSettingsRepository(
      data: AutoTaskSettingsData(
        enabled: true,
        hour: 9,
        minute: 0,
        canScheduleExactAlarms: false,
        ignoringBatteryOptimizations: false,
      ),
    );
    final container = _container(repository);
    await container.read(autoTaskControllerProvider.notifier).load();

    expect(
      container.read(autoTaskControllerProvider).needsExactAlarmPermission,
      isTrue,
    );
  });

  test('开启自动任务写入 SettingsApi 并同步状态', () async {
    final repository = _ScriptedSettingsRepository(
      data: AutoTaskSettingsData(
        enabled: false,
        hour: 9,
        minute: 0,
        canScheduleExactAlarms: true,
        ignoringBatteryOptimizations: false,
      ),
    );
    final container = _container(repository);
    final controller = container.read(autoTaskControllerProvider.notifier);
    await controller.load();

    final result = await controller.setEnabled(true);

    expect(result.isError, isFalse);
    expect(repository.enabledWrites, [true]);
    expect(container.read(autoTaskControllerProvider).enabled, isTrue);
    expect(container.read(autoTaskControllerProvider).busy, isFalse);
  });

  test('保存失败时开关回滚并展示原生错误', () async {
    final repository = _ScriptedSettingsRepository()..failEnable = true;
    final container = _container(repository);
    final controller = container.read(autoTaskControllerProvider.notifier);
    await controller.load();

    final result = await controller.setEnabled(false);

    expect(result.isError, isTrue);
    expect(result.message, contains(MeStrings.autoTaskSaveFailed));
    final state = container.read(autoTaskControllerProvider);
    expect(state.enabled, isTrue);
    expect(state.error?.message, '保存失败');
  });

  test('修改执行时间后状态与提示更新', () async {
    final repository = _ScriptedSettingsRepository();
    final container = _container(repository);
    final controller = container.read(autoTaskControllerProvider.notifier);
    await controller.load();

    final result = await controller.setTime(21, 5);

    expect(result.message, MeStrings.autoTaskTimeSaved);
    expect(repository.timeWrites, [(21, 5)]);
    expect(container.read(autoTaskControllerProvider).timeText, '21:05');
  });

  test('修改时间失败时回滚到原时间', () async {
    final repository = _ScriptedSettingsRepository()..failTime = true;
    final container = _container(repository);
    final controller = container.read(autoTaskControllerProvider.notifier);
    await controller.load();

    final result = await controller.setTime(23, 59);

    expect(result.isError, isTrue);
    final state = container.read(autoTaskControllerProvider);
    expect(state.hour, 8);
    expect(state.minute, 30);
  });

  test('从系统设置返回后静默刷新授权状态', () async {
    final repository = _ScriptedSettingsRepository(
      data: AutoTaskSettingsData(
        enabled: true,
        hour: 9,
        minute: 0,
        canScheduleExactAlarms: false,
        ignoringBatteryOptimizations: false,
      ),
    );
    final container = _container(repository);
    final controller = container.read(autoTaskControllerProvider.notifier);
    await controller.load();

    repository.data = AutoTaskSettingsData(
      enabled: true,
      hour: 9,
      minute: 0,
      canScheduleExactAlarms: true,
      ignoringBatteryOptimizations: true,
    );
    await controller.reloadQuietly();

    final state = container.read(autoTaskControllerProvider);
    expect(state.canScheduleExactAlarms, isTrue);
    expect(state.ignoringBatteryOptimizations, isTrue);
  });

  test('打开系统设置失败时返回可展示错误', () async {
    final repository = _ScriptedSettingsRepository()..failIntents = true;
    final container = _container(repository);
    await container.read(autoTaskControllerProvider.notifier).load();

    final result = await container
        .read(autoTaskControllerProvider.notifier)
        .openExactAlarmSettings();

    expect(result.isError, isTrue);
    expect(result.message, contains(MeStrings.autoTaskOpenSettingsFailed));
  });
}

ProviderContainer _container(SettingsRepository settings) {
  return ProviderContainer.test(
    overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
  );
}

class _ScriptedSettingsRepository extends FakeSettingsRepository {
  _ScriptedSettingsRepository({AutoTaskSettingsData? data})
    : data =
          data ??
          AutoTaskSettingsData(
            enabled: true,
            hour: 8,
            minute: 30,
            canScheduleExactAlarms: true,
            ignoringBatteryOptimizations: false,
          ),
      super(FakeScenario.data);

  AutoTaskSettingsData data;
  bool failEnable = false;
  bool failTime = false;
  bool failIntents = false;
  final List<bool> enabledWrites = [];
  final List<(int, int)> timeWrites = [];

  @override
  Future<Result<AutoTaskSettingsData>> readAutoTaskSettings() async =>
      Ok<AutoTaskSettingsData>(data);

  @override
  Future<Result<void>> setAutoTaskEnabled(bool enabled) async {
    if (failEnable) {
      return const Err<void>(AppError(AppErrorCode.unknown, '保存失败', 'UNKNOWN'));
    }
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
  Future<Result<void>> setAutoTaskTime(int hour, int minute) async {
    if (failTime) {
      return const Err<void>(AppError(AppErrorCode.unknown, '保存失败', 'UNKNOWN'));
    }
    timeWrites.add((hour, minute));
    data = AutoTaskSettingsData(
      enabled: data.enabled,
      hour: hour,
      minute: minute,
      canScheduleExactAlarms: data.canScheduleExactAlarms,
      ignoringBatteryOptimizations: data.ignoringBatteryOptimizations,
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> openExactAlarmSettings() async => failIntents
      ? const Err<void>(AppError(AppErrorCode.unknown, '设置不可用', 'UNKNOWN'))
      : const Ok<void>(null);

  @override
  Future<Result<void>> openBatteryOptimizationSettings() async => failIntents
      ? const Err<void>(AppError(AppErrorCode.unknown, '设置不可用', 'UNKNOWN'))
      : const Ok<void>(null);
}
