import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/repositories/account_repository.dart';
import 'package:water_widget/data/repositories/device_repository.dart';
import 'package:water_widget/data/repositories/device_state_repository.dart';
import 'package:water_widget/data/repositories/login_repository.dart';
import 'package:water_widget/data/repositories/scan_repository.dart';
import 'package:water_widget/data/repositories/settings_repository.dart';
import 'package:water_widget/data/repositories/stats_repository.dart';
import 'package:water_widget/data/repositories/task_repository.dart';
import 'package:water_widget/data/repositories/update_repository.dart';
import 'package:water_widget/data/repositories/wallet_repository.dart';

/// 是否启用内存假数据：`--dart-define=USE_FAKE_DATA=true` 时开启。
const bool useFakeData = bool.fromEnvironment('USE_FAKE_DATA');

/// Fake 数据场景：`--dart-define=FAKE_SCENARIO=empty|error|slow`（默认 data）。
///
/// 仅用于开发期手动验证首页的四种状态；正式构建不设置。
const String _fakeScenarioName =
    String.fromEnvironment('FAKE_SCENARIO', defaultValue: 'data');

final FakeScenario fakeScenario = switch (_fakeScenarioName) {
  'empty' => FakeScenario.empty,
  'error' => FakeScenario.error,
  'slow' => FakeScenario.slow,
  _ => FakeScenario.data,
};

final loginRepositoryProvider = Provider<LoginRepository>(
  (ref) => useFakeData
      ? FakeLoginRepository(fakeScenario)
      : PigeonLoginRepository(),
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => useFakeData
      ? FakeAccountRepository(fakeScenario)
      : PigeonAccountRepository(),
);

/// fake 模式下由设备 repository 与事件流共享，保证启停会推送状态事件。
final fakeDeviceStateRepositoryProvider = Provider<FakeDeviceStateRepository>(
  (ref) {
    final repository = FakeDeviceStateRepository();
    ref.onDispose(repository.dispose);
    return repository;
  },
);

final deviceStateRepositoryProvider = Provider<DeviceStateRepository>(
  (ref) => useFakeData
      ? ref.watch(fakeDeviceStateRepositoryProvider)
      : PigeonDeviceStateRepository(),
);

final deviceRepositoryProvider = Provider<DeviceRepository>(
  (ref) => useFakeData
      ? FakeDeviceRepository(
          fakeScenario,
          stateful: true,
          onControlState: ref.watch(fakeDeviceStateRepositoryProvider).emit,
        )
      : PigeonDeviceRepository(),
);

final scanRepositoryProvider = Provider<ScanRepository>(
  (ref) =>
      useFakeData ? FakeScanRepository(fakeScenario) : PigeonScanRepository(),
);

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) =>
      useFakeData ? FakeWalletRepository(fakeScenario) : PigeonWalletRepository(),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) =>
      useFakeData ? FakeTaskRepository(fakeScenario) : PigeonTaskRepository(),
);

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) =>
      useFakeData ? FakeStatsRepository(fakeScenario) : PigeonStatsRepository(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => useFakeData
      ? FakeSettingsRepository(fakeScenario)
      : PigeonSettingsRepository(),
);

final updateRepositoryProvider = Provider<UpdateRepository>(
  (ref) =>
      useFakeData ? FakeUpdateRepository(fakeScenario) : PigeonUpdateRepository(),
);
