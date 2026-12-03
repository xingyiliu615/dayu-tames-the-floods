import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

/// 设备域 repository。
abstract class DeviceRepository {
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices();

  /// 只读检查：原生 DeviceIdParser 解析 + 本地重复判断（Dart 不复制解析规则）。
  Future<Result<DeviceInspection>> inspectDevice(String rawDeviceId);

  Future<Result<void>> addDevice(String rawDeviceId);

  Future<Result<void>> editDeviceAlias(String deviceId, String alias);

  Future<Result<String>> removeDevice(String deviceId);

  Future<Result<void>> selectControlCenterDevice(String deviceId);

  Future<Result<DeviceStartResult>> startDevice(String deviceId);

  Future<Result<String>> stopDevice(String deviceId);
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
  Future<Result<void>> addDevice(String rawDeviceId) =>
      guardUnit(() => _api.addDevice(rawDeviceId));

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
  Future<Result<String>> stopDevice(String deviceId) =>
      guard(() => _api.stopDevice(deviceId));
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
  }) : _devices = List<DeviceInfo>.of(devices ?? fakeDevices());

  final FakeScenario scenario;
  final String? removeResult;
  final DeviceStartResult? startResult;
  final String? stopResult;
  final void Function(DeviceControlState state)? onControlState;
  final bool stateful;
  final DeviceInspection? inspection;

  final List<DeviceInfo> _devices;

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
  Future<Result<void>> addDevice(String rawDeviceId) async {
    final result = await guardUnit(() => resolveFakeUnit(scenario));
    if (result.isErr || !stateful) return result;
    final id = rawDeviceId.trim();
    if (id.isEmpty) return const Ok<void>(null);
    _devices.removeWhere((device) => device.id == id);
    _devices.add(DeviceInfo(id: id, name: id, isControlCenterDevice: false));
    // 原生 `addDevice` 会 `account.selectDevice(normalized)`。
    _select(id);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> editDeviceAlias(String deviceId, String alias) async {
    final result = await guardUnit(() => resolveFakeUnit(scenario));
    if (result.isErr || !stateful) return result;
    final index = _devices.indexWhere((device) => device.id == deviceId);
    if (index < 0) return const Ok<void>(null);
    final trimmed = alias.trim();
    final current = _devices[index];
    _devices[index] = DeviceInfo(
      id: current.id,
      name: trimmed.isEmpty ? current.id : trimmed,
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
        DeviceControlState(active: true, deviceId: deviceId, starting: false),
      );
    }
    return Ok<DeviceStartResult>(value);
  }

  @override
  Future<Result<String>> stopDevice(String deviceId) async {
    final result = await guard(
      () => resolveFake(
        scenario,
        data: () => stopResult ?? fakeStopDeviceResult(),
        empty: () => stopResult ?? fakeStopDeviceResult(),
      ),
    );
    if (result.isErr) return result;
    onControlState?.call(
      DeviceControlState(active: false, deviceId: '', starting: false),
    );
    return result;
  }

  void _select(String deviceId) {
    for (var index = 0; index < _devices.length; index++) {
      final device = _devices[index];
      _devices[index] = DeviceInfo(
        id: device.id,
        name: device.name,
        isControlCenterDevice: device.id == deviceId,
      );
    }
  }

  static DeviceInfo _copy(DeviceInfo device) => DeviceInfo(
    id: device.id,
    name: device.name,
    isControlCenterDevice: device.isControlCenterDevice,
  );
}
