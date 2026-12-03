import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/data/fake/fake_account_store.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/repositories/account_repository.dart';
import 'package:water_widget/data/repositories/device_repository.dart';
import 'package:water_widget/data/repositories/device_state_repository.dart';
import 'package:water_widget/data/repositories/login_repository.dart';
import 'package:water_widget/data/repositories/login_status_repository.dart';
import 'package:water_widget/data/repositories/scan_repository.dart';
import 'package:water_widget/data/repositories/score_repository.dart';
import 'package:water_widget/data/repositories/settings_repository.dart';
import 'package:water_widget/data/repositories/stats_repository.dart';
import 'package:water_widget/data/repositories/task_repository.dart';
import 'package:water_widget/data/repositories/task_run_repository.dart';
import 'package:water_widget/data/repositories/update_repository.dart';
import 'package:water_widget/data/repositories/wallet_repository.dart';

/// 是否启用内存假数据：`--dart-define=USE_FAKE_DATA=true` 时开启。
const bool useFakeData = bool.fromEnvironment('USE_FAKE_DATA');

/// Fake 数据场景：`--dart-define=FAKE_SCENARIO=empty|error|slow`（默认 data）。
///
/// 仅用于开发期手动验证首页的四种状态；正式构建不设置。
const String _fakeScenarioName = String.fromEnvironment(
  'FAKE_SCENARIO',
  defaultValue: 'data',
);

final FakeScenario fakeScenario = switch (_fakeScenarioName) {
  'empty' => FakeScenario.empty,
  'error' => FakeScenario.error,
  'slow' => FakeScenario.slow,
  _ => FakeScenario.data,
};

final loginRepositoryProvider = Provider<LoginRepository>(
  (ref) => useFakeData
      ? FakeLoginRepository(
          fakeScenario,
          store: ref.watch(fakeAccountStoreProvider),
        )
      : PigeonLoginRepository(),
);

/// fake 模式下账号列表与登录共享的内存状态（仅 debug/测试）。
final fakeAccountStoreProvider = Provider<FakeAccountStore>(
  (ref) => FakeAccountStore(),
);

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => useFakeData
      ? FakeAccountRepository(
          fakeScenario,
          store: ref.watch(fakeAccountStoreProvider),
        )
      : PigeonAccountRepository(),
);

/// fake 模式下由设备 repository 与事件流共享，保证启停会推送状态事件。
final fakeDeviceStateRepositoryProvider = Provider<FakeDeviceStateRepository>((
  ref,
) {
  final repository = FakeDeviceStateRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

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
  (ref) => useFakeData
      ? FakeWalletRepository(fakeScenario)
      : PigeonWalletRepository(),
);

final scoreRepositoryProvider = Provider<ScoreRepository>(
  (ref) =>
      useFakeData ? FakeScoreRepository(fakeScenario) : PigeonScoreRepository(),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => useFakeData
      ? FakeTaskRepository(
          fakeScenario,
          run: ref.watch(fakeTaskRunRepositoryProvider),
        )
      : PigeonTaskRepository(),
);

/// fake 模式下任务进度事件流，`startTasks` 会推进一段假的运行过程（仅 debug）。
final fakeTaskRunRepositoryProvider = Provider<FakeTaskRunRepository>((ref) {
  final repository = FakeTaskRunRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

final taskRunRepositoryProvider = Provider<TaskRunRepository>(
  (ref) => useFakeData
      ? ref.watch(fakeTaskRunRepositoryProvider)
      : PigeonTaskRunRepository(),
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

final updateRepositoryProvider = Provider<UpdateRepository>((ref) {
  if (useFakeData) {
    final repository = FakeUpdateRepository(fakeScenario);
    ref.onDispose(repository.dispose);
    return repository;
  }
  return PigeonUpdateRepository();
});

/// 登录状态事件流（用水 / 积分），账号页用来在原生检查后自动刷新。
final loginStatusRepositoryProvider = Provider<LoginStatusRepository>((ref) {
  if (useFakeData) {
    final repository = FakeLoginStatusRepository();
    ref.onDispose(repository.dispose);
    return repository;
  }
  return PigeonLoginStatusRepository();
});
