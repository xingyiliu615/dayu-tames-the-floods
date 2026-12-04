import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_state_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/home/home_controller.dart';
import 'package:dayu_zhishui/features/home/home_state.dart';
import 'package:dayu_zhishui/l10n/strings.dart';

void main() {
  group('HomeController 加载', () {
    test('成功加载聚合额度、统计、脱敏账号与设备', () async {
      final container = _container();
      final controller = container.read(homeControllerProvider.notifier);

      await controller.load();
      final state = container.read(homeControllerProvider);

      expect(state.status, HomeStatus.data);
      expect(state.dashboard?.usage.todayCostText, '¥0.35');
      expect(state.dashboard?.usage.todayWaterText, '100 L');
      expect(state.maskedAccount, '138****8000');
      expect(state.devices.map((device) => device.id), ['dev-1', 'dev-2']);
      expect(state.hasRefreshError, isFalse);
      expect(state.deviceError, isNull);
    });

    test('未登录时进入空状态且不请求设备', () async {
      final devices = _CountingDeviceRepository();
      final container = _container(
        account: FakeAccountRepository(
          FakeScenario.data,
          dashboard: _loggedOutDashboard(),
        ),
        devices: devices,
      );
      final controller = container.read(homeControllerProvider.notifier);

      await controller.load();
      final state = container.read(homeControllerProvider);

      expect(state.status, HomeStatus.empty);
      expect(state.devices, isEmpty);
      expect(devices.syncCalls, 0);
    });

    test('加载失败（无数据）进入错误状态', () async {
      final container = _container(
        account: FakeAccountRepository(FakeScenario.error),
      );
      final controller = container.read(homeControllerProvider.notifier);

      await controller.load();
      final state = container.read(homeControllerProvider);

      expect(state.status, HomeStatus.error);
      expect(state.error?.code, AppErrorCode.network);
      expect(state.dashboard, isNull);
    });

    test('设备同步失败回退到本地设备并保留额度/统计', () async {
      final container = _container(
        devices: FakeDeviceRepository(FakeScenario.error, stateful: true),
      );
      final controller = container.read(homeControllerProvider.notifier);

      await controller.load();
      final state = container.read(homeControllerProvider);

      expect(state.status, HomeStatus.data);
      expect(state.devices.map((device) => device.id), ['dev-1', 'dev-2']);
      expect(state.deviceError?.code, AppErrorCode.network);
    });

    test('设备同步返回登录失效时进入 authExpired', () async {
      final container = _container(devices: _AuthExpiredDeviceRepository());
      final controller = container.read(homeControllerProvider.notifier);

      await controller.load();
      final state = container.read(homeControllerProvider);

      expect(state.status, HomeStatus.authExpired);
      expect(state.error?.code, AppErrorCode.authExpired);
    });

    test('刷新失败保留上一次数据并给出可重试错误', () async {
      final account = _ScriptedAccountRepository([
        Ok<DashboardSummary>(fakeDashboard()),
        const Err<DashboardSummary>(
          AppError(AppErrorCode.network, '网络不可用', 'NETWORK'),
        ),
      ]);
      final container = _container(account: account);
      final controller = container.read(homeControllerProvider.notifier);

      await controller.load();
      expect(container.read(homeControllerProvider).status, HomeStatus.data);

      await controller.refresh();
      final state = container.read(homeControllerProvider);

      expect(state.status, HomeStatus.data);
      expect(state.dashboard, isNotNull);
      expect(state.hasRefreshError, isTrue);
      expect(state.error?.code, AppErrorCode.network);
    });

    test('并发 load / refresh 只发起一次请求', () async {
      final account = _CountingAccountRepository();
      final container = _container(account: account);
      final controller = container.read(homeControllerProvider.notifier);

      await Future.wait([controller.load(), controller.refresh()]);

      expect(account.dashboardCalls, 1);
    });

    test('账号切换信号触发首页重新拉取当前账号数据', () async {
      final account = _CountingAccountRepository();
      final container = _container(account: account);
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();
      expect(account.dashboardCalls, 1);

      container.read(accountRevisionProvider.notifier).bump();
      await pumpEventQueue();

      expect(account.dashboardCalls, 2);
    });
  });

  group('HomeController 设备操作', () {
    test('启动进行中禁用重复点击，完成后解除', () async {
      final devices = _HangingStartRepository();
      final container = _container(devices: devices);
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      final first = controller.startDevice('dev-1');
      expect(
        container.read(homeControllerProvider).isStarting('dev-1'),
        isTrue,
      );

      final second = await controller.startDevice('dev-1');
      expect(second.message, isEmpty);
      expect(devices.startCalls, 1);

      devices.completer.complete(
        Ok<DeviceStartResult>(
          DeviceStartResult(result: WaterStartResultEnum.started, message: ''),
        ),
      );
      final result = await first;

      expect(result.isError, isFalse);
      expect(result.message, AppStrings.deviceStarted);
      expect(
        container.read(homeControllerProvider).isStarting('dev-1'),
        isFalse,
      );
    });

    test('启动失败返回原生文案', () async {
      final container = _container(
        devices: FakeDeviceRepository(
          FakeScenario.data,
          stateful: true,
          startResult: DeviceStartResult(
            result: WaterStartResultEnum.failed,
            message: '设备启动失败，请稍后重试',
          ),
        ),
      );
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      final result = await controller.startDevice('dev-1');

      expect(result.isError, isTrue);
      expect(result.message, '设备启动失败，请稍后重试');
    });

    test('停止成功后刷新数据一次', () async {
      final devices = _CountingDeviceRepository();
      final container = _container(devices: devices);
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();
      expect(devices.syncCalls, 1);

      final result = await controller.stopDevice('dev-1');
      expect(result.isError, isFalse);
      expect(result.message, AppStrings.deviceStopped);

      await pumpEventQueue();
      expect(devices.syncCalls, 2);
    });

    test('停止失败返回原生文案', () async {
      final container = _container(
        devices: FakeDeviceRepository(
          FakeScenario.data,
          stateful: true,
          stopResult: DeviceStopResult(
            outcome: DeviceStopOutcomeEnum.serverRejected,
            message: '停止请求失败',
          ),
        ),
      );
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      final result = await controller.stopDevice('dev-1');

      expect(result.isError, isTrue);
      expect(result.message, '停止请求失败');
      expect(result.canForceEnd, isTrue);
    });

    test('删除默认设备后可撤销并恢复默认', () async {
      final container = _container(devices: _CountingDeviceRepository());
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      final device = container
          .read(homeControllerProvider)
          .devices
          .firstWhere((item) => item.id == 'dev-1');
      final result = await controller.deleteDevice(device);

      expect(result.canUndo, isTrue);
      expect(
        container
            .read(homeControllerProvider)
            .devices
            .any((item) => item.id == 'dev-1'),
        isFalse,
      );

      await pumpEventQueue();

      final undo = await controller.undoDelete();
      expect(undo.message, AppStrings.deviceUndoHint);
      final restored = container
          .read(homeControllerProvider)
          .devices
          .firstWhere((item) => item.id == 'dev-1');
      expect(restored.isControlCenterDevice, isTrue);
      expect(restored.name, '客厅水表');
    });

    test('删除非默认设备后撤销恢复原默认设备', () async {
      final container = _container(devices: _CountingDeviceRepository());
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      final device = container
          .read(homeControllerProvider)
          .devices
          .firstWhere((item) => item.id == 'dev-2');
      await controller.deleteDevice(device);
      await pumpEventQueue();
      await controller.undoDelete();

      final state = container.read(homeControllerProvider);
      expect(state.devices.any((item) => item.id == 'dev-2'), isTrue);
      expect(
        state.devices
            .firstWhere((item) => item.id == 'dev-1')
            .isControlCenterDevice,
        isTrue,
      );
      expect(
        state.devices
            .firstWhere((item) => item.id == 'dev-2')
            .isControlCenterDevice,
        isFalse,
      );
    });

    test('接水中删除被拒绝', () async {
      final stateRepository = FakeDeviceStateRepository();
      final container = _container(state: stateRepository);
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      stateRepository.emit(
        DeviceControlState(
          active: true,
          deviceId: 'dev-1',
          starting: false,
          accountId: 'acct-1',
        ),
      );
      await pumpEventQueue();

      final device = container
          .read(homeControllerProvider)
          .devices
          .firstWhere((item) => item.id == 'dev-1');
      final result = await controller.deleteDevice(device);

      expect(result.isError, isTrue);
      expect(result.message, AppStrings.deviceDeleteWhileRunning);
      expect(
        container
            .read(homeControllerProvider)
            .devices
            .any((item) => item.id == 'dev-1'),
        isTrue,
      );
    });

    test('设为默认后本地状态立即更新', () async {
      final container = _container(devices: _CountingDeviceRepository());
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      final device = container
          .read(homeControllerProvider)
          .devices
          .firstWhere((item) => item.id == 'dev-2');
      final result = await controller.setDefaultDevice(device);
      final state = container.read(homeControllerProvider);

      expect(result.isError, isFalse);
      expect(
        state.devices
            .firstWhere((item) => item.id == 'dev-2')
            .isControlCenterDevice,
        isTrue,
      );
      expect(
        state.devices
            .firstWhere((item) => item.id == 'dev-1')
            .isControlCenterDevice,
        isFalse,
      );
    });

    test('改别名保存后更新名称', () async {
      final container = _container(devices: _CountingDeviceRepository());
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      final device = container
          .read(homeControllerProvider)
          .devices
          .firstWhere((item) => item.id == 'dev-1');
      final result = await controller.renameDevice(device, '阳台水表');

      expect(result.isError, isFalse);
      expect(result.message, AppStrings.deviceRenameSaved);
      expect(
        container
            .read(homeControllerProvider)
            .devices
            .firstWhere((item) => item.id == 'dev-1')
            .name,
        '阳台水表',
      );
    });

    test('设备状态事件更新运行态，结束事件触发刷新', () async {
      final stateRepository = FakeDeviceStateRepository();
      final devices = _CountingDeviceRepository();
      final container = _container(devices: devices, state: stateRepository);
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();
      expect(devices.syncCalls, 1);

      stateRepository.emit(
        DeviceControlState(
          active: true,
          deviceId: 'dev-1',
          starting: true,
          accountId: 'acct-1',
        ),
      );
      await pumpEventQueue();
      var state = container.read(homeControllerProvider);
      expect(state.isStarting('dev-1'), isTrue);
      expect(state.isRunning('dev-1'), isFalse);

      stateRepository.emit(
        DeviceControlState(
          active: true,
          deviceId: 'dev-1',
          starting: false,
          accountId: 'acct-1',
        ),
      );
      await pumpEventQueue();
      state = container.read(homeControllerProvider);
      expect(state.isRunning('dev-1'), isTrue);
      expect(state.isStarting('dev-1'), isFalse);

      stateRepository.emit(
        DeviceControlState(
          active: false,
          deviceId: '',
          starting: false,
          accountId: 'acct-1',
        ),
      );
      await pumpEventQueue();
      expect(devices.syncCalls, 2);
      expect(
        container.read(homeControllerProvider).isRunning('dev-1'),
        isFalse,
      );
    });

    test('其他账号的运行事件不显示在当前账号', () async {
      final stateRepository = FakeDeviceStateRepository();
      final container = _container(state: stateRepository);
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      stateRepository.emit(
        DeviceControlState(
          active: true,
          deviceId: 'dev-1',
          starting: false,
          accountId: 'acct-2',
        ),
      );
      await pumpEventQueue();

      final state = container.read(homeControllerProvider);
      expect(state.isRunning('dev-1'), isFalse);
      expect(state.otherAccountRunning, isTrue);
    });

    test('强制结束监测清除运行态', () async {
      final stateRepository = FakeDeviceStateRepository();
      final container = _container(state: stateRepository);
      final controller = container.read(homeControllerProvider.notifier);
      await controller.load();

      stateRepository.emit(
        DeviceControlState(
          active: true,
          deviceId: 'dev-1',
          starting: false,
          accountId: 'acct-1',
        ),
      );
      await pumpEventQueue();
      expect(
        container.read(homeControllerProvider).isRunning('dev-1'),
        isTrue,
      );

      final result = await controller.forceEndMonitoring();
      await pumpEventQueue();
      expect(result.isError, isFalse);
      expect(
        container.read(homeControllerProvider).isRunning('dev-1'),
        isFalse,
      );
    });
  });
}

ProviderContainer _container({
  AccountRepository? account,
  DeviceRepository? devices,
  FakeDeviceStateRepository? state,
}) {
  return ProviderContainer.test(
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
    ],
  );
}

DashboardSummary _loggedOutDashboard() => DashboardSummary(
  accountTitle: '未登录',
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

class _AuthExpiredDeviceRepository extends FakeDeviceRepository {
  _AuthExpiredDeviceRepository() : super(FakeScenario.data, stateful: true);

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() async =>
      const Err<List<DeviceInfo>>(
        AppError(AppErrorCode.authExpired, '登录状态已失效', 'AUTH_EXPIRED'),
      );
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

class _CountingDeviceRepository extends FakeDeviceRepository {
  _CountingDeviceRepository() : super(FakeScenario.data, stateful: true);

  int syncCalls = 0;

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() {
    syncCalls++;
    return super.syncFavoriteDevices();
  }
}

class _CountingAccountRepository extends FakeAccountRepository {
  _CountingAccountRepository() : super(FakeScenario.data);

  int dashboardCalls = 0;

  @override
  Future<Result<DashboardSummary>> dashboardSummary() {
    dashboardCalls++;
    return super.dashboardSummary();
  }
}

class _ScriptedAccountRepository implements AccountRepository {
  _ScriptedAccountRepository(this._results);

  final List<Result<DashboardSummary>> _results;
  int _index = 0;

  @override
  Future<Result<DashboardSummary>> dashboardSummary() async {
    final index = _index < _results.length - 1 ? _index : _results.length - 1;
    _index++;
    return _results[index];
  }

  @override
  Future<Result<List<AccountSummary>>> listAccounts() async =>
      Ok(fakeAccounts());

  @override
  Future<Result<void>> setCurrentAccount(String accountId) async =>
      const Ok<void>(null);

  @override
  Future<Result<void>> checkLoginStatus(String accountId) async =>
      const Ok<void>(null);

  @override
  Future<Result<void>> deleteAccount(String accountId) async =>
      const Ok<void>(null);

  @override
  Future<Result<void>> copyTokenToClipboard(String accountId, bool app) async =>
      const Ok<void>(null);

  @override
  Future<Result<void>> clearLegacyPointsToken(String accountId) async =>
      const Ok<void>(null);
}
