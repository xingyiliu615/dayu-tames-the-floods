import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/scan_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/device_add/add_device_controller.dart';
import 'package:dayu_zhishui/features/device_add/add_device_state.dart';

void main() {
  group('扫码结果处理', () {
    test('有效二维码返回归一化设备编号', () async {
      final env = _Env(scanResults: [fakeScanResult()]);
      addTearDown(env.dispose);
      final out = await env.controller.scan();
      expect(out.deviceId, 'dev-3');
      expect(out.cancelled, isFalse);
      expect(out.error, isEmpty);
    });

    test('无效二维码返回原生错误文案', () async {
      final env = _Env(
        scanResults: [
          ScanResult(
            deviceId: '',
            error: '二维码中未找到有效设备编号',
            cancelled: false,
            permissionDenied: false,
          ),
        ],
      );
      addTearDown(env.dispose);
      final out = await env.controller.scan();
      expect(out.error, '二维码中未找到有效设备编号');
      expect(out.deviceId, isEmpty);
    });

    test('相机权限被拒标记 permissionDenied 并打开系统设置', () async {
      final env = _Env(scanResults: [fakeScanPermissionDenied()]);
      addTearDown(env.dispose);
      final out = await env.controller.scan();
      expect(out.permissionDenied, isTrue);
      await env.controller.openAppSettings();
      expect(env.scan.settingsCalls, 1);
    });

    test('用户取消扫码不产生错误', () async {
      final env = _Env(
        scanResults: [
          ScanResult(
            deviceId: '',
            error: '',
            cancelled: true,
            permissionDenied: false,
          ),
        ],
      );
      addTearDown(env.dispose);
      final out = await env.controller.scan();
      expect(out.cancelled, isTrue);
      expect(out.error, isEmpty);
    });
  });

  group('保存设备', () {
    test('有效且不重复：保存成功并调用原生 addDevice', () async {
      final env = _Env();
      addTearDown(env.dispose);
      final out = await env.controller.save('dev-9');
      expect(out.status, AddDeviceSaveStatus.saved);
      expect(env.device.addCalls, 1);
      expect(env.device.inspectCalls, 1);
    });

    test('重复设备：提示已存在且仍设为默认设备', () async {
      final env = _Env(
        inspection: fakeDeviceInspection(valid: true, duplicate: true),
      );
      addTearDown(env.dispose);
      final out = await env.controller.save('dev-1');
      expect(out.status, AddDeviceSaveStatus.duplicate);
      expect(out.message, contains('已在设备列表'));
      expect(env.device.addCalls, 1);
    });

    test('无效编号：不调用 addDevice', () async {
      final env = _Env(inspection: fakeDeviceInspection(valid: false));
      addTearDown(env.dispose);
      final out = await env.controller.save('??');
      expect(out.status, AddDeviceSaveStatus.invalid);
      expect(env.device.addCalls, 0);
    });

    test('空输入直接判定无效', () async {
      final env = _Env();
      addTearDown(env.dispose);
      final out = await env.controller.save('   ');
      expect(out.status, AddDeviceSaveStatus.invalid);
      expect(env.device.inspectCalls, 0);
    });

    test('原生写入失败返回错误', () async {
      final env = _Env(
        addError: const AppError(AppErrorCode.network, '保存失败', 'NETWORK'),
      );
      addTearDown(env.dispose);
      final out = await env.controller.save('dev-9');
      expect(out.status, AddDeviceSaveStatus.error);
      expect(out.message, '保存失败');
    });
  });

  test('设备列表同步失败标记可重试状态', () async {
    final env = _Env(
      syncError: const AppError(AppErrorCode.network, '网络不可用', 'NETWORK'),
    );
    addTearDown(env.dispose);
    await env.controller.loadDevices();
    expect(env.controller.state.loadingDevices, isFalse);
    expect(env.controller.state.deviceLoadFailed, isTrue);
  });
}

class _Env {
  _Env({
    List<ScanResult>? scanResults,
    DeviceInspection? inspection,
    AppError? addError,
    AppError? syncError,
  }) : scan = _ScriptedScan(scanResults ?? [fakeScanResult()]),
       device = _ScriptedDevice(
         inspectionResult: inspection ?? fakeDeviceInspection(),
         addError: addError,
         syncError: syncError,
       ) {
    container = ProviderContainer(
      overrides: [
        scanRepositoryProvider.overrideWithValue(scan),
        deviceRepositoryProvider.overrideWithValue(device),
      ],
    );
    sub = container.listen(addDeviceControllerProvider, (_, _) {});
    controller = container.read(addDeviceControllerProvider.notifier);
  }

  final _ScriptedScan scan;
  final _ScriptedDevice device;
  late final ProviderContainer container;
  late final ProviderSubscription<AddDeviceState> sub;
  late final AddDeviceController controller;

  void dispose() {
    sub.close();
    container.dispose();
  }
}

class _ScriptedScan implements ScanRepository {
  _ScriptedScan(this._results);

  final List<ScanResult> _results;
  int _index = 0;
  int settingsCalls = 0;

  @override
  Future<Result<ScanResult>> scanDevice() async {
    final index = _index < _results.length ? _index : _results.length - 1;
    final result = _results[index];
    _index++;
    return Ok<ScanResult>(result);
  }

  @override
  Future<Result<void>> openAppSettings() async {
    settingsCalls++;
    return const Ok<void>(null);
  }
}

class _ScriptedDevice extends FakeDeviceRepository {
  _ScriptedDevice({
    required this.inspectionResult,
    this.addError,
    this.syncError,
  }) : super(FakeScenario.data);

  final DeviceInspection inspectionResult;
  final AppError? addError;
  final AppError? syncError;
  int inspectCalls = 0;
  int addCalls = 0;

  @override
  Future<Result<DeviceInspection>> inspectDevice(String rawDeviceId) async {
    inspectCalls++;
    return Ok<DeviceInspection>(inspectionResult);
  }

  @override
  Future<Result<DeviceAddResult>> addDevice(String rawDeviceId) async {
    addCalls++;
    if (addError != null) return Err<DeviceAddResult>(addError!);
    return Ok<DeviceAddResult>(
      DeviceAddResult(favorited: true, message: ''),
    );
  }

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() async {
    if (syncError != null) return Err<List<DeviceInfo>>(syncError!);
    return Ok<List<DeviceInfo>>(fakeDevices());
  }
}
