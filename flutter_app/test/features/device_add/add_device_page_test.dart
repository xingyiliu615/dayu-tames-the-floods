import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/scan_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/device_add/add_device_page.dart';
import 'package:dayu_zhishui/features/device_add/add_device_state.dart';
import 'package:dayu_zhishui/l10n/strings_device_add.dart';
import 'package:dayu_zhishui/theme/app_theme.dart';

void main() {
  testWidgets('扫码结果自动填入原生解析后的设备编号', (tester) async {
    final scan = _Scan(
      ScanResult(
        deviceId: '79801234',
        error: '',
        cancelled: false,
        permissionDenied: false,
      ),
    );
    await _pump(tester, scan: scan);
    await tester.tap(find.text(DeviceAddStrings.scan));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, '79801234');
    expect(find.textContaining(DeviceAddStrings.scanned), findsOneWidget);
  });

  testWidgets('无效二维码显示原生错误文案', (tester) async {
    final scan = _Scan(
      ScanResult(
        deviceId: '',
        error: '二维码中未找到有效设备编号',
        cancelled: false,
        permissionDenied: false,
      ),
    );
    await _pump(tester, scan: scan);
    await tester.tap(find.text(DeviceAddStrings.scan));
    await tester.pumpAndSettle();
    expect(find.textContaining('二维码中未找到有效设备编号'), findsOneWidget);
  });

  testWidgets('相机权限被拒给出去设置 / 重试 / 手动输入引导', (tester) async {
    final scan = _Scan(fakeScanPermissionDenied());
    await _pump(tester, scan: scan);
    await tester.tap(find.text(DeviceAddStrings.scan));
    await tester.pumpAndSettle();
    expect(find.text(DeviceAddStrings.permissionTitle), findsOneWidget);
    expect(find.text(DeviceAddStrings.permissionSettings), findsOneWidget);
    expect(find.text(DeviceAddStrings.permissionRetry), findsOneWidget);
    await tester.tap(find.text(DeviceAddStrings.permissionManual));
    await tester.pumpAndSettle();
    expect(find.text(DeviceAddStrings.permissionTitle), findsNothing);
  });

  testWidgets('重复设备保存后带结果返回并提示已存在', (tester) async {
    final device = _Device(
      inspectionResult: fakeDeviceInspection(valid: true, duplicate: true),
    );
    AddDeviceOutcome? outcome;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceRepositoryProvider.overrideWithValue(device),
          scanRepositoryProvider.overrideWithValue(_Scan(fakeScanResult())),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    outcome = await Navigator.of(context)
                        .push<AddDeviceOutcome>(
                          MaterialPageRoute<AddDeviceOutcome>(
                            builder: (_) => const AddDevicePage(),
                          ),
                        );
                  },
                  child: const Text('打开添加设备'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开添加设备'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'dev-1');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(DeviceAddStrings.save));
    await tester.pumpAndSettle();
    expect(find.byType(AddDevicePage), findsNothing);
    expect(outcome?.added, isTrue);
    expect(outcome?.message, DeviceAddStrings.duplicateSaved);
    expect(device.addCalls, 1);
  });

  testWidgets('字体 200% 不溢出', (tester) async {
    await _pump(tester, scan: _Scan(fakeScanResult()), textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('设备列表同步失败显示可重试提示', (tester) async {
    final device = _Device(syncFails: true);
    await _pump(tester, scan: _Scan(fakeScanResult()), device: device);
    expect(find.text(DeviceAddStrings.syncFailed), findsOneWidget);
    device.syncFails = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text(DeviceAddStrings.syncFailed), findsNothing);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required ScanRepository scan,
  DeviceRepository? device,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deviceRepositoryProvider.overrideWithValue(device ?? _Device()),
        scanRepositoryProvider.overrideWithValue(scan),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: const AddDevicePage()),
    ),
  );
  await tester.pumpAndSettle();
}

class _Scan implements ScanRepository {
  _Scan(this.result);

  final ScanResult result;
  int scans = 0;
  int settings = 0;

  @override
  Future<Result<ScanResult>> scanDevice() async {
    scans++;
    return Ok<ScanResult>(result);
  }

  @override
  Future<Result<void>> openAppSettings() async {
    settings++;
    return const Ok<void>(null);
  }
}

class _Device extends FakeDeviceRepository {
  _Device({this.inspectionResult, this.syncFails = false})
    : super(FakeScenario.data, stateful: true);

  final DeviceInspection? inspectionResult;
  bool syncFails;
  int addCalls = 0;

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() async {
    if (syncFails) {
      return const Err<List<DeviceInfo>>(
        AppError(AppErrorCode.network, '网络不可用', 'NETWORK'),
      );
    }
    return Ok<List<DeviceInfo>>(fakeDevices());
  }

  @override
  Future<Result<DeviceInspection>> inspectDevice(String rawDeviceId) async =>
      Ok<DeviceInspection>(inspectionResult ?? fakeDeviceInspection());

  @override
  Future<Result<DeviceAddResult>> addDevice(String rawDeviceId) async {
    addCalls++;
    return Ok<DeviceAddResult>(
      DeviceAddResult(favorited: true, message: ''),
    );
  }
}
