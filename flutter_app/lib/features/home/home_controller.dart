// 首页 view-model：聚合额度/统计/设备，订阅原生设备状态事件，执行设备操作。
//
// 业务副作用全部经 `lib/data` 的 repository 调用原生通道；本类不含原生逻辑。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/home/home_state.dart';
import 'package:dayu_zhishui/l10n/strings.dart';

final homeControllerProvider = NotifierProvider<HomeController, HomeState>(
  HomeController.new,
);

class HomeController extends Notifier<HomeState> {
  StreamSubscription<DeviceControlState>? _subscription;
  Future<void>? _inFlight;
  bool _started = false;
  _RemovedDevice? _removed;

  /// 最近一次原生事件（未按账号过滤）；切换账号后要用它重新判断归属。
  DeviceControlState? _lastControl;

  @override
  HomeState build() {
    final repository = ref.watch(deviceStateRepositoryProvider);
    _subscription = repository.watch().listen(
      _onDeviceState,
      onError: (Object _) {},
    );
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });
    // 登录/切换/删除账号后重新拉取额度、统计与设备（账号数据仍以原生 AccountStore 为准）。
    ref.listen<int>(accountRevisionProvider, (previous, next) {
      if (next != previous) unawaited(refresh());
    });
    return const HomeState();
  }

  /// 首次进入首页时调用；重复调用不会重复加载。
  ///
  /// 延迟到下一个事件循环再改状态：`initState` 期间不允许修改 provider。
  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() {
      unawaited(load());
    });
  }

  /// 首次加载 / 错误页重试。
  Future<void> load() => _run(initial: true);

  /// 下拉刷新：同时刷新额度、统计与设备。
  Future<void> refresh() => _run(initial: false);

  Future<void> _run({required bool initial}) {
    final running = _inFlight;
    if (running != null) return running;
    final future = _execute(initial: initial).whenComplete(() {
      _inFlight = null;
    });
    _inFlight = future;
    return future;
  }

  Future<void> _execute({required bool initial}) async {
    if (initial && !state.hasData && state.status != HomeStatus.loading) {
      state = state.copyWith(status: HomeStatus.loading, clearError: true);
    }
    final result = await _fetch();
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        _applyData(value);
      case Err(:final error):
        _applyError(error);
    }
  }

  Future<Result<HomeData>> _fetch() async {
    final accountRepository = ref.read(accountRepositoryProvider);
    final dashboardResult = await accountRepository.dashboardSummary();
    if (dashboardResult case Err(:final error)) {
      return Err<HomeData>(error);
    }
    final dashboard = (dashboardResult as Ok<DashboardSummary>).value;
    if (!dashboard.hasAccount) {
      return Ok<HomeData>(
        HomeData(
          dashboard: dashboard,
          maskedAccount: '',
          currentAccountId: '',
          devices: const <DeviceInfo>[],
        ),
      );
    }

    var maskedAccount = '';
    var currentAccountId = '';
    final accountsResult = await accountRepository.listAccounts();
    if (accountsResult case Ok(:final value)) {
      for (final account in value) {
        if (account.isCurrent) {
          maskedAccount = account.maskedPhone;
          currentAccountId = account.accountId;
          break;
        }
      }
    }

    final devicesResult = await ref
        .read(deviceRepositoryProvider)
        .syncFavoriteDevices();
    switch (devicesResult) {
      case Ok(:final value):
        return Ok<HomeData>(
          HomeData(
            dashboard: dashboard,
            maskedAccount: maskedAccount,
            currentAccountId: currentAccountId,
            devices: value,
          ),
        );
      case Err(:final error):
        if (error.code == AppErrorCode.authExpired) {
          return Err<HomeData>(error);
        }
        // 设备同步失败不影响额度/统计：回退到本地已记住的设备。
        return Ok<HomeData>(
          HomeData(
            dashboard: dashboard,
            maskedAccount: maskedAccount,
            currentAccountId: currentAccountId,
            devices: dashboard.devices,
            deviceSyncError: error,
          ),
        );
    }
  }

  void _applyData(HomeData data) {
    final filtered = _filterControl(_lastControl, data.currentAccountId);
    state = HomeState(
      status: data.dashboard.hasAccount ? HomeStatus.data : HomeStatus.empty,
      dashboard: data.dashboard,
      maskedAccount: data.maskedAccount,
      currentAccountId: data.currentAccountId,
      devices: data.devices,
      deviceError: data.deviceSyncError,
      pendingStart: state.pendingStart,
      pendingStop: state.pendingStop,
      control: filtered.$1,
      otherAccountRunning: filtered.$2,
    );
  }

  /// 只让当前账号的会话进入运行态；另一个账号的会话只用于首页提示。
  (DeviceControlState?, bool) _filterControl(
    DeviceControlState? control,
    String currentAccountId,
  ) {
    if (control == null || !control.active) return (control, false);
    if (control.accountId.isEmpty || currentAccountId.isEmpty) {
      return (control, false);
    }
    if (control.accountId == currentAccountId) return (control, false);
    return (null, true);
  }

  void _applyError(AppError error) {
    if (error.code == AppErrorCode.authExpired) {
      state = state.copyWith(
        status: HomeStatus.authExpired,
        error: error,
        clearDeviceError: true,
      );
      return;
    }
    if (state.status == HomeStatus.data) {
      // 保留上一次数据，页面顶部提示可重试。
      state = state.copyWith(error: error);
      return;
    }
    state = HomeState(
      status: HomeStatus.error,
      error: error,
      dashboard: state.dashboard,
      maskedAccount: state.maskedAccount,
      currentAccountId: state.currentAccountId,
      devices: state.devices,
      control: state.control,
      otherAccountRunning: state.otherAccountRunning,
      pendingStart: state.pendingStart,
      pendingStop: state.pendingStop,
    );
  }

  // ============================ 设备事件 ============================

  void _onDeviceState(DeviceControlState next) {
    if (!ref.mounted) return;
    _lastControl = next;
    final wasActive = state.control?.active ?? false;
    final filtered = _filterControl(next, state.currentAccountId);
    var updated = filtered.$1 == null
        ? state.copyWith(
            clearControl: true,
            otherAccountRunning: filtered.$2,
          )
        : state.copyWith(control: filtered.$1, otherAccountRunning: filtered.$2);
    if (!next.active) {
      updated = updated.copyWith(pendingStop: const <String>{});
    } else if (!next.starting) {
      updated = updated.copyWith(
        pendingStart: _without(updated.pendingStart, next.deviceId),
      );
    }
    state = updated;
    if (wasActive && !next.active) {
      // 接水结束（手动停止或服务自行结束）：只刷新数据，消费提示由原生通知负责。
      unawaited(refresh());
    }
  }

  // ============================ 设备操作 ============================

  Future<HomeActionResult> startDevice(String deviceId) async {
    if (state.isBusy(deviceId)) return const HomeActionResult();
    state = state.copyWith(pendingStart: {...state.pendingStart, deviceId});
    final result = await ref
        .read(deviceRepositoryProvider)
        .startDevice(deviceId);
    if (!ref.mounted) return const HomeActionResult();
    state = state.copyWith(
      pendingStart: _without(state.pendingStart, deviceId),
    );
    switch (result) {
      case Ok(:final value):
        if (value.result == WaterStartResultEnum.started) {
          return const HomeActionResult(message: AppStrings.deviceStarted);
        }
        if (value.result == WaterStartResultEnum.alreadyRunning) {
          // 上一次接水监测还占着 reservation（常见于物理停止后未结算）。
          // 页面可让用户结束旧监测并重试；不自动结束，避免误关仍在出水的设备。
          return HomeActionResult(
            message: value.message,
            isError: true,
            canForceEnd: true,
            retryDeviceId: deviceId,
          );
        }
        return HomeActionResult(message: value.message, isError: true);
      case Err(:final error):
        _applyError(error);
        return HomeActionResult(message: error.message, isError: true);
    }
  }

  Future<HomeActionResult> stopDevice(String deviceId) async {
    if (state.isBusy(deviceId)) return const HomeActionResult();
    state = state.copyWith(pendingStop: {...state.pendingStop, deviceId});
    final result = await ref
        .read(deviceRepositoryProvider)
        .stopDevice(deviceId);
    if (!ref.mounted) return const HomeActionResult();
    state = state.copyWith(pendingStop: _without(state.pendingStop, deviceId));
    switch (result) {
      case Ok(:final value):
        if (value.outcome == DeviceStopOutcomeEnum.stopped) {
          unawaited(refresh());
          return HomeActionResult(
            message: value.message.isEmpty
                ? AppStrings.deviceStopped
                : value.message,
          );
        }
        // 服务端拒绝/网络失败/本机无会话：保留运行态，提供“结束本次监测”兜底。
        return HomeActionResult(
          message: value.message,
          isError: true,
          canForceEnd: true,
        );
      case Err(:final error):
        _applyError(error);
        return HomeActionResult(
          message: error.message,
          isError: true,
          canForceEnd: true,
        );
    }
  }

  /// 仅结束本机监测；不向设备发停止指令。页面必须先二次确认并说明风险。
  Future<HomeActionResult> forceEndMonitoring({String retryDeviceId = ''}) async {
    final result = await ref
        .read(deviceRepositoryProvider)
        .forceEndMonitoring();
    if (!ref.mounted) return const HomeActionResult();
    switch (result) {
      case Ok():
        state = state.copyWith(clearControl: true, otherAccountRunning: false);
        if (retryDeviceId.isNotEmpty) {
          return startDevice(retryDeviceId);
        }
        return const HomeActionResult(message: AppStrings.deviceMonitoringEnded);
      case Err(:final error):
        _applyError(error);
        return HomeActionResult(message: error.message, isError: true);
    }
  }

  /// 回前台只读核对：服务端已有完成账单时自动清掉本机“接水中”状态。
  ///
  /// 只处理 WaterControlState 仍认为在运行、但账单已完成的场景；没有会话/网络失败时
  /// 原生返回 false，页面保持原状，绝不误清仍在出水的会话。
  Future<void> reconcileWaterSession() async {
    final result = await ref
        .read(deviceRepositoryProvider)
        .reconcileWaterSession();
    if (!ref.mounted) return;
    if (result case Ok(value: true)) {
      state = state.copyWith(clearControl: true, otherAccountRunning: false);
      await refresh();
    }
  }

  Future<HomeActionResult> setDefaultDevice(DeviceInfo device) async {
    final result = await ref
        .read(deviceRepositoryProvider)
        .selectControlCenterDevice(device.id);
    if (!ref.mounted) return const HomeActionResult();
    switch (result) {
      case Ok():
        state = state.copyWith(
          devices: [
            for (final item in state.devices)
              DeviceInfo(
                id: item.id,
                name: item.name,
                alias: item.alias,
                isControlCenterDevice: item.id == device.id,
              ),
          ],
        );
        return const HomeActionResult(message: AppStrings.deviceSetDefault);
      case Err(:final error):
        _applyError(error);
        return HomeActionResult(message: error.message, isError: true);
    }
  }

  Future<HomeActionResult> renameDevice(DeviceInfo device, String alias) async {
    final trimmed = alias.trim();
    final result = await ref
        .read(deviceRepositoryProvider)
        .editDeviceAlias(device.id, trimmed);
    if (!ref.mounted) return const HomeActionResult();
    switch (result) {
      case Ok():
        if (trimmed.isEmpty) {
          // 清空别名后显示名回退到原生默认名，需要重新同步。
          unawaited(refresh());
          return const HomeActionResult(message: AppStrings.deviceRenameReset);
        }
        state = state.copyWith(
          devices: [
            for (final item in state.devices)
              DeviceInfo(
                id: item.id,
                name: item.id == device.id ? trimmed : item.name,
                alias: item.id == device.id ? trimmed : item.alias,
                isControlCenterDevice: item.isControlCenterDevice,
              ),
          ],
        );
        return const HomeActionResult(message: AppStrings.deviceRenameSaved);
      case Err(:final error):
        _applyError(error);
        return HomeActionResult(message: error.message, isError: true);
    }
  }

  Future<HomeActionResult> deleteDevice(DeviceInfo device) async {
    if (state.isRunning(device.id) || state.isBusy(device.id)) {
      return const HomeActionResult(
        message: AppStrings.deviceDeleteWhileRunning,
        isError: true,
      );
    }
    final previousDefault = state.devices
        .where((item) => item.isControlCenterDevice)
        .firstOrNull;
    final result = await ref
        .read(deviceRepositoryProvider)
        .removeDevice(device.id);
    if (!ref.mounted) return const HomeActionResult();
    switch (result) {
      case Ok(:final value):
        final wasDefault = previousDefault?.id == device.id;
        _removed = _RemovedDevice(
          device: device,
          wasDefault: wasDefault,
          previousDefaultId: wasDefault ? null : previousDefault?.id,
        );
        state = state.copyWith(
          devices: state.devices
              .where((item) => item.id != device.id)
              .toList(growable: false),
        );
        // 默认设备可能已由原生改为其它设备，重新同步一次。
        unawaited(refresh());
        return HomeActionResult(
          message: value.isEmpty ? AppStrings.deviceRemoved : value,
          canUndo: true,
        );
      case Err(:final error):
        _applyError(error);
        return HomeActionResult(message: error.message, isError: true);
    }
  }

  /// 撤销删除：重新加入本地记录、恢复别名与默认设备。
  ///
  /// 原生 `removeDevice` 同时取消了服务器收藏，撤销只能恢复本地记录。
  Future<HomeActionResult> undoDelete() async {
    final removed = _removed;
    _removed = null;
    if (removed == null) return const HomeActionResult();
    final repository = ref.read(deviceRepositoryProvider);
    final addResult = await repository.addDevice(removed.device.id);
    if (!ref.mounted) return const HomeActionResult();
    if (addResult case Err(:final error)) {
      return HomeActionResult(message: error.message, isError: true);
    }
    if (removed.device.alias.isNotEmpty) {
      await repository.editDeviceAlias(removed.device.id, removed.device.alias);
    }
    final previousDefaultId = removed.previousDefaultId;
    if (previousDefaultId != null && !removed.wasDefault) {
      // addDevice 会把新设备设为默认；把它改回原来的默认设备。
      await repository.selectControlCenterDevice(previousDefaultId);
    }
    if (!ref.mounted) return const HomeActionResult();
    await refresh();
    return const HomeActionResult(
      message: AppStrings.deviceUndoHint,
      canUndo: false,
    );
  }

  static Set<String> _without(Set<String> source, String value) {
    final next = Set<String>.of(source)..remove(value);
    return next;
  }
}

@immutable
class _RemovedDevice {
  const _RemovedDevice({
    required this.device,
    required this.wasDefault,
    required this.previousDefaultId,
  });

  final DeviceInfo device;
  final bool wasDefault;
  final String? previousDefaultId;
}
