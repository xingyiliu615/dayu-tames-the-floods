import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

/// 设备域 repository。
abstract class DeviceRepository {
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices();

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
class FakeDeviceRepository implements DeviceRepository {
  FakeDeviceRepository(
    this.scenario, {
    this.devices,
    this.removeResult,
    this.startResult,
    this.stopResult,
  });

  final FakeScenario scenario;
  final List<DeviceInfo>? devices;
  final String? removeResult;
  final DeviceStartResult? startResult;
  final String? stopResult;

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() => guard(
        () => resolveFake(
          scenario,
          data: () => devices ?? fakeDevices(),
          empty: () => const <DeviceInfo>[],
        ),
      );

  @override
  Future<Result<void>> addDevice(String rawDeviceId) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> editDeviceAlias(String deviceId, String alias) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<String>> removeDevice(String deviceId) => guard(
        () => resolveFake(
          scenario,
          data: () => removeResult ?? fakeRemoveDeviceResult(),
          empty: () => removeResult ?? fakeRemoveDeviceResult(),
        ),
      );

  @override
  Future<Result<void>> selectControlCenterDevice(String deviceId) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<DeviceStartResult>> startDevice(String deviceId) => guard(
        () => resolveFake(
          scenario,
          data: () => startResult ?? fakeDeviceStartResult(),
          empty: () => startResult ?? fakeDeviceStartResult(),
        ),
      );

  @override
  Future<Result<String>> stopDevice(String deviceId) => guard(
        () => resolveFake(
          scenario,
          data: () => stopResult ?? fakeStopDeviceResult(),
          empty: () => stopResult ?? fakeStopDeviceResult(),
        ),
      );
}
