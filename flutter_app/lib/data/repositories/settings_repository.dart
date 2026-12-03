import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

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
  ) =>
      guardUnit(() => _api.saveWaterUsageSettings(amountYuan, volumeMl, visible));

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
  ) =>
      guardUnit(() async {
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
          data: () => autoTaskSettings ?? fakeAutoTaskSettings(),
          empty: () => autoTaskSettings ?? fakeAutoTaskSettings(),
        ),
      );

  @override
  Future<Result<void>> setAutoTaskEnabled(bool enabled) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> setAutoTaskTime(int hour, int minute) =>
      guardUnit(() => resolveFakeUnit(scenario));
}
