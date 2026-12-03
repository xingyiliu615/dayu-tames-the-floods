import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/settings_repository.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/me/water_usage_controller.dart';
import 'package:water_widget/l10n/strings_me.dart';

void main() {
  test('加载水量设置并填入表单', () async {
    final container = _container(_RecordingSettingsRepository());
    await container.read(waterUsageControllerProvider.notifier).load();
    final state = container.read(waterUsageControllerProvider);

    expect(state.status, WaterUsageStatus.data);
    expect(state.visible, isTrue);
    expect(state.amountYuan, '3.50');
    expect(state.volumeMl, '1000');
    expect(state.formRevision, 1);
  });

  test('开关、金额与水量修改写入状态', () async {
    final container = _container(_RecordingSettingsRepository());
    final controller = container.read(waterUsageControllerProvider.notifier);
    await controller.load();

    controller.setVisible(false);
    controller.setAmount('0.2');
    controller.setVolume('600');

    final state = container.read(waterUsageControllerProvider);
    expect(state.visible, isFalse);
    expect(state.amountYuan, '0.2');
    expect(state.volumeMl, '600');
  });

  test('恢复默认比例并重建表单', () async {
    final container = _container(_RecordingSettingsRepository());
    final controller = container.read(waterUsageControllerProvider.notifier);
    await controller.load();
    final revision = container.read(waterUsageControllerProvider).formRevision;

    controller.restoreDefaults();

    final state = container.read(waterUsageControllerProvider);
    expect(state.amountYuan, WaterUsageController.defaultAmountYuan);
    expect(state.volumeMl, WaterUsageController.defaultVolumeMl);
    expect(state.formRevision, revision + 1);
  });

  test('保存时把开关与输入值交给 SettingsApi', () async {
    final repository = _RecordingSettingsRepository();
    final container = _container(repository);
    final controller = container.read(waterUsageControllerProvider.notifier);
    await controller.load();
    controller.setVisible(false);
    controller.setAmount(' 0.16 ');
    controller.setVolume(' 500 ');

    final result = await controller.save();

    expect(result.isError, isFalse);
    expect(result.message, MeStrings.waterSaved);
    expect(repository.savedAmount, '0.16');
    expect(repository.savedVolume, '500');
    expect(repository.savedVisible, isFalse);
    expect(container.read(waterUsageControllerProvider).saving, isFalse);
  });

  test('校验错误来自 SettingsApi 并原样展示', () async {
    final repository = _RecordingSettingsRepository()..failSave = true;
    final container = _container(repository);
    final controller = container.read(waterUsageControllerProvider.notifier);
    await controller.load();
    controller.setAmount('0');

    final result = await controller.save();
    final state = container.read(waterUsageControllerProvider);

    expect(result.isError, isTrue);
    expect(state.saveError, '请输入大于 0 的有效金额');
    expect(state.saving, isFalse);
  });
}

ProviderContainer _container(SettingsRepository settings) {
  return ProviderContainer.test(
    overrides: [settingsRepositoryProvider.overrideWithValue(settings)],
  );
}

class _RecordingSettingsRepository extends FakeSettingsRepository {
  _RecordingSettingsRepository()
      : super(FakeScenario.data);

  bool failSave = false;
  String? savedAmount;
  String? savedVolume;
  bool? savedVisible;

  @override
  Future<Result<WaterUsageSettingsData>> readWaterUsageSettings() async =>
      Ok<WaterUsageSettingsData>(
        WaterUsageSettingsData(
          visible: true,
          amountYuan: '3.50',
          volumeMl: '1000',
        ),
      );

  @override
  Future<Result<void>> saveWaterUsageSettings(
    String amountYuan,
    String volumeMl,
    bool visible,
  ) async {
    if (failSave) {
      return const Err<void>(
        AppError(
          AppErrorCode.invalidInput,
          '请输入大于 0 的有效金额',
          'INVALID_INPUT',
        ),
      );
    }
    savedAmount = amountYuan;
    savedVolume = volumeMl;
    savedVisible = visible;
    return const Ok<void>(null);
  }
}
