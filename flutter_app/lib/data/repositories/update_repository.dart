import 'dart:async';

import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

/// 更新域 repository。
abstract class UpdateRepository {
  Future<Result<UpdateCheckResult>> checkUpdate();

  /// 仅当自动检查策略到期时检查（到期判断在 Kotlin，沿用 AppUpdateViewModel）。
  Future<Result<AutoCheckResult>> checkUpdateIfDue();

  Future<Result<AutoUpdateCheckEnum>> readUpdatePolicy();

  Future<Result<void>> setUpdatePolicy(AutoUpdateCheckEnum policy);

  Future<Result<String>> appVersion();

  Future<Result<void>> openExternalUrl(String url);

  /// 更新检查结果事件流（手动检查与自动检查都会推送）。
  Stream<UpdateCheckResult> watchStatus();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonUpdateRepository implements UpdateRepository {
  PigeonUpdateRepository({UpdateApi? api}) : _api = api ?? UpdateApi();

  final UpdateApi _api;

  @override
  Future<Result<UpdateCheckResult>> checkUpdate() =>
      guard(() => _api.checkUpdate());

  @override
  Future<Result<AutoCheckResult>> checkUpdateIfDue() =>
      guard(() => _api.checkUpdateIfDue());

  @override
  Future<Result<AutoUpdateCheckEnum>> readUpdatePolicy() =>
      guard(() => _api.readUpdatePolicy());

  @override
  Future<Result<void>> setUpdatePolicy(AutoUpdateCheckEnum policy) =>
      guardUnit(() => _api.setUpdatePolicy(policy));

  @override
  Future<Result<String>> appVersion() => guard(() => _api.appVersion());

  @override
  Future<Result<void>> openExternalUrl(String url) =>
      guardUnit(() => _api.openExternalUrl(url));

  @override
  Stream<UpdateCheckResult> watchStatus() => watchUpdateStatus();
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeUpdateRepository implements UpdateRepository {
  FakeUpdateRepository(
    this.scenario, {
    this.checkResult,
    this.policy,
    this.autoCheckResult,
    this.version = '5.5.0',
  });

  final FakeScenario scenario;
  final UpdateCheckResult? checkResult;
  final AutoUpdateCheckEnum? policy;
  final AutoCheckResult? autoCheckResult;
  final String version;

  /// 最近一次要求打开的链接（测试用；不参与业务）。
  String? lastOpenedUrl;

  final StreamController<UpdateCheckResult> _status =
      StreamController<UpdateCheckResult>.broadcast();

  /// 测试/debug 用：模拟原生推送一次检查结果。
  void emitStatus(UpdateCheckResult result) {
    if (!_status.isClosed) _status.add(result);
  }

  Future<void> dispose() => _status.close();

  @override
  Stream<UpdateCheckResult> watchStatus() => _status.stream;

  @override
  Future<Result<UpdateCheckResult>> checkUpdate() => guard(
        () => resolveFake(
          scenario,
          data: () => checkResult ?? fakeUpdateCheckResult(),
          empty: () => checkResult ?? fakeUpdateCheckResult(),
        ),
      );

  @override
  Future<Result<AutoCheckResult>> checkUpdateIfDue() => guard(
        () => resolveFake(
          scenario,
          data: () =>
              autoCheckResult ??
              AutoCheckResult(checked: false, result: null),
          empty: () => AutoCheckResult(checked: false, result: null),
        ),
      );

  @override
  Future<Result<AutoUpdateCheckEnum>> readUpdatePolicy() => guard(
        () => resolveFake(
          scenario,
          data: () => policy ?? fakeUpdatePolicy(),
          empty: () => policy ?? fakeUpdatePolicy(),
        ),
      );

  @override
  Future<Result<void>> setUpdatePolicy(AutoUpdateCheckEnum policy) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<String>> appVersion() => guard(
        () => resolveFake(
          scenario,
          data: () => version,
          empty: () => version,
        ),
      );

  @override
  Future<Result<void>> openExternalUrl(String url) async {
    lastOpenedUrl = url;
    return guardUnit(() => resolveFakeUnit(scenario));
  }
}
