import 'dart:async';

import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 更新域 repository。
abstract class UpdateRepository {
  Future<Result<UpdateCheckResult>> checkUpdate();

  /// 仅当自动检查策略到期时检查（到期判断在 Kotlin，沿用 AppUpdateViewModel）。
  Future<Result<AutoCheckResult>> checkUpdateIfDue();

  Future<Result<AutoUpdateCheckEnum>> readUpdatePolicy();

  Future<Result<void>> setUpdatePolicy(AutoUpdateCheckEnum policy);

  Future<Result<UpdateSourceEnum>> readUpdateSource();

  Future<Result<void>> setUpdateSource(UpdateSourceEnum source);

  Future<Result<void>> startUpdateDownload(
    String apkUrl,
    String sha256Url,
    String version,
  );

  Future<Result<void>> cancelUpdateDownload();

  Future<Result<void>> installUpdate();

  Future<Result<void>> clearUpdateCache();

  Future<Result<void>> openInstallPermissionSettings();

  Future<Result<String>> appVersion();

  Future<Result<void>> openExternalUrl(String url);

  /// 更新检查结果事件流（手动检查与自动检查都会推送）。
  Stream<UpdateCheckResult> watchStatus();

  /// 应用内下载/校验进度事件流。
  Stream<UpdateDownloadState> watchDownload();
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
  Future<Result<UpdateSourceEnum>> readUpdateSource() =>
      guard(() => _api.readUpdateSource());

  @override
  Future<Result<void>> setUpdateSource(UpdateSourceEnum source) =>
      guardUnit(() => _api.setUpdateSource(source));

  @override
  Future<Result<void>> startUpdateDownload(
    String apkUrl,
    String sha256Url,
    String version,
  ) => guardUnit(() => _api.startUpdateDownload(apkUrl, sha256Url, version));

  @override
  Future<Result<void>> cancelUpdateDownload() =>
      guardUnit(() => _api.cancelUpdateDownload());

  @override
  Future<Result<void>> installUpdate() => guardUnit(() => _api.installUpdate());

  @override
  Future<Result<void>> clearUpdateCache() =>
      guardUnit(() => _api.clearUpdateCache());

  @override
  Future<Result<void>> openInstallPermissionSettings() =>
      guardUnit(() => _api.openInstallPermissionSettings());

  @override
  Future<Result<String>> appVersion() => guard(() => _api.appVersion());

  @override
  Future<Result<void>> openExternalUrl(String url) =>
      guardUnit(() => _api.openExternalUrl(url));

  @override
  Stream<UpdateCheckResult> watchStatus() => watchUpdateStatus();

  @override
  Stream<UpdateDownloadState> watchDownload() => watchUpdateDownload();
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeUpdateRepository implements UpdateRepository {
  FakeUpdateRepository(
    this.scenario, {
    this.checkResult,
    this.policy,
    this.source = UpdateSourceEnum.gitee,
    this.autoCheckResult,
    this.version = '5.5.0',
  });

  final FakeScenario scenario;
  final UpdateCheckResult? checkResult;
  final AutoUpdateCheckEnum? policy;
  final UpdateSourceEnum source;
  final AutoCheckResult? autoCheckResult;
  final String version;

  /// 最近一次要求打开的链接（测试用；不参与业务）。
  String? lastOpenedUrl;

  final StreamController<UpdateCheckResult> _status =
      StreamController<UpdateCheckResult>.broadcast();
  final StreamController<UpdateDownloadState> _download =
      StreamController<UpdateDownloadState>.broadcast();

  /// 测试/debug 用：模拟原生推送一次检查结果。
  void emitStatus(UpdateCheckResult result) {
    if (!_status.isClosed) _status.add(result);
  }

  /// 测试/debug 用：模拟原生推送一次下载状态。
  void emitDownload(UpdateDownloadState state) {
    if (!_download.isClosed) _download.add(state);
  }

  Future<void> dispose() async {
    await _status.close();
    await _download.close();
  }

  @override
  Stream<UpdateCheckResult> watchStatus() => _status.stream;

  @override
  Stream<UpdateDownloadState> watchDownload() => _download.stream;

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
          autoCheckResult ?? AutoCheckResult(checked: false, result: null),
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
  Future<Result<UpdateSourceEnum>> readUpdateSource() => guard(
    () => resolveFake(scenario, data: () => source, empty: () => source),
  );

  @override
  Future<Result<void>> setUpdateSource(UpdateSourceEnum source) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> startUpdateDownload(
    String apkUrl,
    String sha256Url,
    String version,
  ) => guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> cancelUpdateDownload() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> installUpdate() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> clearUpdateCache() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> openInstallPermissionSettings() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<String>> appVersion() => guard(
    () => resolveFake(scenario, data: () => version, empty: () => version),
  );

  @override
  Future<Result<void>> openExternalUrl(String url) async {
    lastOpenedUrl = url;
    return guardUnit(() => resolveFakeUnit(scenario));
  }
}
