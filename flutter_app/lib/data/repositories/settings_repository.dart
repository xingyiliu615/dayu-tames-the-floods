import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 设置域 repository。
abstract class SettingsRepository {
  Future<Result<WaterUsageSettingsData>> readWaterUsageSettings();

  Future<Result<void>> saveWaterUsageSettings(
    String amountYuan,
    String volumeMl,
    bool visible,
  );

  Future<Result<AppearanceSettings>> readAppearanceSettings();

  Future<Result<void>> setThemeMode(AppThemeModeEnum mode);

  Future<Result<void>> setDynamicColor(bool enabled);

  Future<Result<AutoTaskSettingsData>> readAutoTaskSettings();

  Future<Result<void>> setAutoTaskEnabled(bool enabled);

  Future<Result<void>> setAutoTaskTime(int hour, int minute);

  /// 打开系统「闹钟与提醒」授权页（精确闹钟）。
  Future<Result<void>> openExactAlarmSettings();

  /// 打开系统「电池优化」设置页。
  Future<Result<void>> openBatteryOptimizationSettings();

  /// 应用打开时请求 Android 13+ 通知运行时权限；已授权/请求中时为空操作。
  Future<Result<void>> requestNotificationPermission();

  /// 打开本应用通知系统设置页（动态岛/实时更新开关由系统控制）。
  Future<Result<void>> openNotificationSettings();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonSettingsRepository implements SettingsRepository {
  PigeonSettingsRepository({SettingsApi? api}) : _api = api ?? SettingsApi();

  final SettingsApi _api;

  @override
  Future<Result<WaterUsageSettingsData>> readWaterUsageSettings() =>
      guard(() => _api.readWaterUsageSettings());

  @override
  Future<Result<void>> saveWaterUsageSettings(
    String amountYuan,
    String volumeMl,
    bool visible,
  ) => guardUnit(
    () => _api.saveWaterUsageSettings(amountYuan, volumeMl, visible),
  );

  @override
  Future<Result<AppearanceSettings>> readAppearanceSettings() =>
      guard(() => _api.readAppearanceSettings());

  @override
  Future<Result<void>> setThemeMode(AppThemeModeEnum mode) =>
      guardUnit(() => _api.setThemeMode(mode));

  @override
  Future<Result<void>> setDynamicColor(bool enabled) =>
      guardUnit(() => _api.setDynamicColor(enabled));

  @override
  Future<Result<AutoTaskSettingsData>> readAutoTaskSettings() =>
      guard(() => _api.readAutoTaskSettings());

  @override
  Future<Result<void>> setAutoTaskEnabled(bool enabled) =>
      guardUnit(() => _api.setAutoTaskEnabled(enabled));

  @override
  Future<Result<void>> setAutoTaskTime(int hour, int minute) =>
      guardUnit(() => _api.setAutoTaskTime(hour, minute));

  @override
  Future<Result<void>> openExactAlarmSettings() =>
      guardUnit(() => _api.openExactAlarmSettings());

  @override
  Future<Result<void>> openBatteryOptimizationSettings() =>
      guardUnit(() => _api.openBatteryOptimizationSettings());

  @override
  Future<Result<void>> requestNotificationPermission() =>
      guardUnit(() => _api.requestNotificationPermission());

  @override
  Future<Result<void>> openNotificationSettings() =>
      guardUnit(() => _api.openNotificationSettings());
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository(
    this.scenario, {
    this.waterUsageSettings,
    this.appearanceSettings,
    this.autoTaskSettings,
  });

  final FakeScenario scenario;
  final WaterUsageSettingsData? waterUsageSettings;
  final AppearanceSettings? appearanceSettings;
  final AutoTaskSettingsData? autoTaskSettings;

  /// 保存后的内存值：让 debug 模式保存水量设置后摘要立即更新。
  WaterUsageSettingsData? _savedWaterUsage;

  /// 自动任务设置的内存值：开启/改时间后页面与摘要立即反映（仅 fake）。
  AutoTaskSettingsData? _savedAutoTask;

  @override
  Future<Result<WaterUsageSettingsData>> readWaterUsageSettings() => guard(
    () => resolveFake(
      scenario,
      data: () =>
          _savedWaterUsage ?? waterUsageSettings ?? fakeWaterUsageSettings(),
      empty: () =>
          _savedWaterUsage ?? waterUsageSettings ?? fakeWaterUsageSettings(),
    ),
  );

  @override
  Future<Result<void>> saveWaterUsageSettings(
    String amountYuan,
    String volumeMl,
    bool visible,
  ) => guardUnit(() async {
    await resolveFakeUnit(scenario);
    _savedWaterUsage = WaterUsageSettingsData(
      visible: visible,
      amountYuan: amountYuan,
      volumeMl: volumeMl,
    );
  });

  @override
  Future<Result<AppearanceSettings>> readAppearanceSettings() => guard(
    () => resolveFake(
      scenario,
      data: () => appearanceSettings ?? fakeAppearanceSettings(),
      empty: () => appearanceSettings ?? fakeAppearanceSettings(),
    ),
  );

  @override
  Future<Result<void>> setThemeMode(AppThemeModeEnum mode) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> setDynamicColor(bool enabled) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<AutoTaskSettingsData>> readAutoTaskSettings() => guard(
    () => resolveFake(
      scenario,
      data: () => _savedAutoTask ?? autoTaskSettings ?? fakeAutoTaskSettings(),
      empty: () => _savedAutoTask ?? autoTaskSettings ?? fakeAutoTaskSettings(),
    ),
  );

  @override
  Future<Result<void>> setAutoTaskEnabled(bool enabled) => guardUnit(() async {
    await resolveFakeUnit(scenario);
    final current =
        _savedAutoTask ?? autoTaskSettings ?? fakeAutoTaskSettings();
    _savedAutoTask = AutoTaskSettingsData(
      enabled: enabled,
      hour: current.hour,
      minute: current.minute,
      canScheduleExactAlarms: current.canScheduleExactAlarms,
      ignoringBatteryOptimizations: current.ignoringBatteryOptimizations,
    );
  });

  @override
  Future<Result<void>> setAutoTaskTime(int hour, int minute) =>
      guardUnit(() async {
        await resolveFakeUnit(scenario);
        final current =
            _savedAutoTask ?? autoTaskSettings ?? fakeAutoTaskSettings();
        _savedAutoTask = AutoTaskSettingsData(
          enabled: current.enabled,
          hour: hour,
          minute: minute,
          canScheduleExactAlarms: current.canScheduleExactAlarms,
          ignoringBatteryOptimizations: current.ignoringBatteryOptimizations,
        );
      });

  @override
  Future<Result<void>> openExactAlarmSettings() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> openBatteryOptimizationSettings() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> requestNotificationPermission() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> openNotificationSettings() =>
      guardUnit(() => resolveFakeUnit(scenario));
}
