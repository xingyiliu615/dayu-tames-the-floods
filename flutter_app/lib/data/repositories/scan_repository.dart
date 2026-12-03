import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 扫码域 repository。
abstract class ScanRepository {
  Future<Result<ScanResult>> scanDevice();

  /// 相机权限永久拒绝时打开本应用系统设置页。
  Future<Result<void>> openAppSettings();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonScanRepository implements ScanRepository {
  PigeonScanRepository({ScanApi? api}) : _api = api ?? ScanApi();

  final ScanApi _api;

  @override
  Future<Result<ScanResult>> scanDevice() => guard(() => _api.scanDevice());

  @override
  Future<Result<void>> openAppSettings() =>
      guardUnit(() => _api.openAppSettings());
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeScanRepository implements ScanRepository {
  FakeScanRepository(this.scenario, {this.scanResult});

  final FakeScenario scenario;
  final ScanResult? scanResult;

  @override
  Future<Result<ScanResult>> scanDevice() => guard(
    () => resolveFake(
      scenario,
      data: () => scanResult ?? fakeScanResult(),
      empty: () => scanResult ?? fakeScanResult(),
    ),
  );

  @override
  Future<Result<void>> openAppSettings() =>
      guardUnit(() => resolveFakeUnit(scenario));
}
