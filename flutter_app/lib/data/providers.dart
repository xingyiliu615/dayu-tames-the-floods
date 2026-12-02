import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/repositories/account_repository.dart';
import 'package:water_widget/data/repositories/device_repository.dart';
import 'package:water_widget/data/repositories/login_repository.dart';
import 'package:water_widget/data/repositories/scan_repository.dart';
import 'package:water_widget/data/repositories/settings_repository.dart';
import 'package:water_widget/data/repositories/stats_repository.dart';
import 'package:water_widget/data/repositories/task_repository.dart';
import 'package:water_widget/data/repositories/update_repository.dart';
import 'package:water_widget/data/repositories/wallet_repository.dart';

/// 是否启用内存假数据：`--dart-define=USE_FAKE_DATA=true` 时开启。
const bool useFakeData = bool.fromEnvironment('USE_FAKE_DATA');

final loginRepositoryProvider = Provider<LoginRepository>(
  (ref) => useFakeData
      ? FakeLoginRepository(FakeScenario.data)
      : PigeonLoginRepository(),
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => useFakeData
      ? FakeAccountRepository(FakeScenario.data)
      : PigeonAccountRepository(),
);

final deviceRepositoryProvider = Provider<DeviceRepository>(
  (ref) => useFakeData
      ? FakeDeviceRepository(FakeScenario.data)
      : PigeonDeviceRepository(),
);

final scanRepositoryProvider = Provider<ScanRepository>(
  (ref) =>
      useFakeData ? FakeScanRepository(FakeScenario.data) : PigeonScanRepository(),
);

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => useFakeData
      ? FakeWalletRepository(FakeScenario.data)
      : PigeonWalletRepository(),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) =>
      useFakeData ? FakeTaskRepository(FakeScenario.data) : PigeonTaskRepository(),
);

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => useFakeData
      ? FakeStatsRepository(FakeScenario.data)
      : PigeonStatsRepository(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => useFakeData
      ? FakeSettingsRepository(FakeScenario.data)
      : PigeonSettingsRepository(),
);

final updateRepositoryProvider = Provider<UpdateRepository>(
  (ref) => useFakeData
      ? FakeUpdateRepository(FakeScenario.data)
      : PigeonUpdateRepository(),
);
