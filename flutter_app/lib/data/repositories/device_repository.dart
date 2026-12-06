import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 设备域 repository。
abstract class DeviceRepository {
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices();

  /// 只读检查：原生 DeviceIdParser 解析 + 本地重复判断（Dart 不复制解析规则）。
  Future<Result<DeviceInspection>> inspectDevice(String rawDeviceId);

  Future<Result<DeviceAddResult>> addDevice(String rawDeviceId);

  Future<Result<void>> editDeviceAlias(String deviceId, String alias);

  Future<Result<String>> removeDevice(String deviceId);

  Future<Result<void>> selectControlCenterDevice(String deviceId);

  Future<Result<DeviceStartResult>> startDevice(String deviceId);

  Future<Result<DeviceStopResult>> stopDevice(String deviceId);

  /// 仅结束本机监测（不向设备发 /dev/end）；用于设备已物理停止后的兜底。
  Future<Result<void>> forceEndMonitoring();

  /// 回前台只读核对；服务端已有完成账单时自动结束本机监测，返回是否已清理。
  Future<Result<bool>> reconcileWaterSession();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonDeviceRepository implements DeviceRepository {
  PigeonDeviceRepository({DeviceApi? api}) : _api = api ?? DeviceApi();

  final DeviceApi _api;

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() =>
      guard(() => _api.syncFavoriteDevices());

  @override
  Future<Result<DeviceInspection>> inspectDevice(String rawDeviceId) =>
      guard(() => _api.inspectDevice(rawDeviceId));

  @override
  Future<Result<DeviceAddResult>> addDevice(String rawDeviceId) =>
      guard(() => _api.addDevice(rawDeviceId));

  @override
  Future<Result<void>> editDeviceAlias(String deviceId, String alias) =>
      guardUnit(() => _api.editDeviceAlias(deviceId, alias));

  @override
  Future<Result<String>> removeDevice(String deviceId) =>
      guard(() => _api.removeDevice(deviceId));

  @override
  Future<Result<void>> selectControlCenterDevice(String deviceId) =>
      guardUnit(() => _api.selectControlCenterDevice(deviceId));

  @override
  Future<Result<DeviceStartResult>> startDevice(String deviceId) =>
      guard(() => _api.startDevice(deviceId));

  @override
  Future<Result<DeviceStopResult>> stopDevice(String deviceId) =>
      guard(() => _api.stopDevice(deviceId));

  @override
  Future<Result<void>> forceEndMonitoring() =>
      guardUnit(() => _api.forceEndMonitoring());

  @override
  Future<Result<bool>> reconcileWaterSession() =>
      guard(() => _api.reconcileWaterSession());
}

/// 内存假数据实现，用于契约测试与 debug。
///
/// [stateful] 为 true 时增删改会更新内存列表（与真实原生行为对齐）：
/// `addDevice` 会把新设备设为默认，删除默认设备后自动把第一台设为默认；
/// 启停通过 [onControlState] 通知假事件流。契约测试默认无状态，各方法互不影响。
class FakeDeviceRepository implements DeviceRepository {
  FakeDeviceRepository(
    this.scenario, {
    List<DeviceInfo>? devices,
    this.removeResult,
    this.startResult,
    this.stopResult,
    this.onControlState,
    this.stateful = false,
    this.inspection,
    this.accountId = '',
    this.reconcileResult = false,
  }) : _devices = List<DeviceInfo>.of(devices ?? fakeDevices()) {
    for (final device in _devices) {
      _knownNames[device.id] = device.name;
    }
  }

  final FakeScenario scenario;
  final String? removeResult;
  final DeviceStartResult? startResult;
  final DeviceStopResult? stopResult;
  final void Function(DeviceControlState state)? onControlState;
  final bool stateful;
  final DeviceInspection? inspection;

  /// 假事件流使用的账号 ID；测试跨账号过滤时传入。
  final String accountId;

  /// 回前台核对是否发现完成账单（测试用）。
  final bool reconcileResult;

  final List<DeviceInfo> _devices;

  /// 记住设备显示名，模拟原生“重新添加后从收藏/账单同步官方名”的行为；
  /// 撤销删除时不会再把回退名写成别名。
  final Map<String, String> _knownNames = {};

  List<DeviceInfo> get devices =>
      _devices.map((device) => _copy(device)).toList(growable: false);

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() => guard(
    () => resolveFake(
      scenario,
      data: () => devices,
      empty: () => const <DeviceInfo>[],
    ),
  );

  @override
  Future<Result<DeviceInspection>> inspectDevice(String rawDeviceId) => guard(
    () => resolveFake(
      scenario,
      data: () =>
          inspection ??
          fakeDeviceInspection(
            valid: rawDeviceId.trim().isNotEmpty,
            duplicate: _devices.any(
              (device) => device.id == rawDeviceId.trim(),
            ),
          ),
      empty: () => inspection ?? fakeDeviceInspection(),
    ),
  );

  @override
  Future<Result<DeviceAddResult>> addDevice(String rawDeviceId) async {
    final result = await guard(
      () => resolveFake(
        scenario,
        data: () => DeviceAddResult(favorited: true, message: ''),
        empty: () => DeviceAddResult(favorited: true, message: ''),
      ),
    );
    if (result.isErr || !stateful) return result;
    final id = rawDeviceId.trim();
    if (id.isEmpty) return result;
    _devices.removeWhere((device) => device.id == id);
    _devices.add(
      DeviceInfo(
        id: id,
        name: _knownNames[id] ?? id,
        alias: '',
        isControlCenterDevice: false,
      ),
    );
    // 原生 `addDevice` 会 `account.selectDevice(normalized)`。
    _select(id);
    return result;
  }

  @override
  Future<Result<void>> editDeviceAlias(String deviceId, String alias) async {
    final result = await guardUnit(() => resolveFakeUnit(scenario));
    if (result.isErr || !stateful) return result;
    final index = _devices.indexWhere((device) => device.id == deviceId);
    if (index < 0) return const Ok<void>(null);
    final trimmed = alias.trim();
    if (trimmed.isNotEmpty) _knownNames[deviceId] = trimmed;
    final current = _devices[index];
    _devices[index] = DeviceInfo(
      id: current.id,
      name: trimmed.isEmpty
          ? (_knownNames[current.id] ?? current.id)
          : trimmed,
      alias: trimmed,
      isControlCenterDevice: current.isControlCenterDevice,
    );
    return const Ok<void>(null);
  }

  @override
  Future<Result<String>> removeDevice(String deviceId) async {
    final result = await guard(
      () => resolveFake(
        scenario,
        data: () => removeResult ?? fakeRemoveDeviceResult(),
        empty: () => removeResult ?? fakeRemoveDeviceResult(),
      ),
    );
    if (result case Err<String>()) return result;
    final value = (result as Ok<String>).value;
    if (!stateful) return Ok<String>(value);
    final wasDefault = _devices.any(
      (device) => device.id == deviceId && device.isControlCenterDevice,
    );
    _devices.removeWhere((device) => device.id == deviceId);
    if (wasDefault && _devices.isNotEmpty) _select(_devices.first.id);
    return Ok<String>(value);
  }

  @override
  Future<Result<void>> selectControlCenterDevice(String deviceId) async {
    final result = await guardUnit(() => resolveFakeUnit(scenario));
    if (result.isErr || !stateful) return result;
    _select(deviceId);
    return const Ok<void>(null);
  }

  @override
  Future<Result<DeviceStartResult>> startDevice(String deviceId) async {
    final result = await guard(
      () => resolveFake(
        scenario,
        data: () => startResult ?? fakeDeviceStartResult(),
        empty: () => startResult ?? fakeDeviceStartResult(),
      ),
    );
    if (result case Err<DeviceStartResult>()) return result;
    final value = (result as Ok<DeviceStartResult>).value;
    if (value.result != WaterStartResultEnum.failed) {
      onControlState?.call(
        DeviceControlState(
          active: true,
          deviceId: deviceId,
          starting: false,
          accountId: accountId,
        ),
      );
    }
    return Ok<DeviceStartResult>(value);
  }

  @override
  Future<Result<DeviceStopResult>> stopDevice(String deviceId) async {
    final result = await guard(
      () => resolveFake(
        scenario,
        data: () =>
            stopResult ??
            DeviceStopResult(
              outcome: DeviceStopOutcomeEnum.stopped,
              message: '',
            ),
        empty: () =>
            stopResult ??
            DeviceStopResult(
              outcome: DeviceStopOutcomeEnum.stopped,
              message: '',
            ),
      ),
    );
    if (result.isErr) return result;
    onControlState?.call(
      DeviceControlState(
        active: false,
        deviceId: '',
        starting: false,
        accountId: accountId,
      ),
    );
    return result;
  }

  @override
  Future<Result<void>> forceEndMonitoring() async {
    final result = await guardUnit(() => resolveFakeUnit(scenario));
    if (result.isErr) return result;
    onControlState?.call(
      DeviceControlState(
        active: false,
        deviceId: '',
        starting: false,
        accountId: accountId,
      ),
    );
    return result;
  }

  @override
  Future<Result<bool>> reconcileWaterSession() async {
    if (!reconcileResult) return const Ok<bool>(false);
    onControlState?.call(
      DeviceControlState(
        active: false,
        deviceId: '',
        starting: false,
        accountId: accountId,
      ),
    );
    return const Ok<bool>(true);
  }

  void _select(String deviceId) {
    for (var index = 0; index < _devices.length; index++) {
      final device = _devices[index];
      _devices[index] = DeviceInfo(
        id: device.id,
        name: device.name,
        alias: device.alias,
        isControlCenterDevice: device.id == deviceId,
      );
    }
  }

  static DeviceInfo _copy(DeviceInfo device) => DeviceInfo(
    id: device.id,
    name: device.name,
    alias: device.alias,
    isControlCenterDevice: device.isControlCenterDevice,
  );
}
