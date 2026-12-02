import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

/// 更新域 repository。
abstract class UpdateRepository {
  Future<Result<UpdateCheckResult>> checkUpdate();

  Future<Result<AutoUpdateCheckEnum>> readUpdatePolicy();

  Future<Result<void>> setUpdatePolicy(AutoUpdateCheckEnum policy);
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonUpdateRepository implements UpdateRepository {
  PigeonUpdateRepository({UpdateApi? api}) : _api = api ?? UpdateApi();

  final UpdateApi _api;

  @override
  Future<Result<UpdateCheckResult>> checkUpdate() =>
      guard(() => _api.checkUpdate());

  @override
  Future<Result<AutoUpdateCheckEnum>> readUpdatePolicy() =>
      guard(() => _api.readUpdatePolicy());

  @override
  Future<Result<void>> setUpdatePolicy(AutoUpdateCheckEnum policy) =>
      guardUnit(() => _api.setUpdatePolicy(policy));
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeUpdateRepository implements UpdateRepository {
  FakeUpdateRepository(this.scenario, {this.checkResult, this.policy});

  final FakeScenario scenario;
  final UpdateCheckResult? checkResult;
  final AutoUpdateCheckEnum? policy;

  @override
  Future<Result<UpdateCheckResult>> checkUpdate() => guard(
        () => resolveFake(
          scenario,
          data: () => checkResult ?? fakeUpdateCheckResult(),
          empty: () => checkResult ?? fakeUpdateCheckResult(),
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
}
