import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 积分域 repository（多账号概览）。
abstract class ScoreRepository {
  Future<Result<List<ScoreAccountOverview>>> loadScoreOverview();

  /// 打开官方客户端（未安装时尝试商店搜索）；false 表示两者都不可用。
  Future<Result<bool>> openOfficialApp();

  /// 一键完成一次官方签到，用于创建/激活积分档案。
  Future<Result<PointsActivationResult>> activatePoints();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonScoreRepository implements ScoreRepository {
  PigeonScoreRepository({ScoreApi? api}) : _api = api ?? ScoreApi();

  final ScoreApi _api;

  @override
  Future<Result<List<ScoreAccountOverview>>> loadScoreOverview() =>
      guard(() => _api.loadScoreOverview());

  @override
  Future<Result<bool>> openOfficialApp() => guard(() => _api.openOfficialApp());

  @override
  Future<Result<PointsActivationResult>> activatePoints() =>
      guard(() => _api.activatePoints());
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeScoreRepository implements ScoreRepository {
  FakeScoreRepository(this.scenario, {this.overview});

  final FakeScenario scenario;
  final List<ScoreAccountOverview>? overview;
  int activationCalls = 0;

  @override
  Future<Result<List<ScoreAccountOverview>>> loadScoreOverview() => guard(
    () => resolveFake(
      scenario,
      data: () => overview ?? fakeScoreOverview(),
      empty: () => const <ScoreAccountOverview>[],
    ),
  );

  @override
  Future<Result<bool>> openOfficialApp() => guard(
    () => resolveFake(
      scenario,
      data: () => true,
      empty: () => true,
    ),
  );

  @override
  Future<Result<PointsActivationResult>> activatePoints() => guard(
    () {
      activationCalls++;
      return resolveFake(
        scenario,
        data: () => PointsActivationResult(success: true, message: ''),
        empty: () => PointsActivationResult(success: true, message: ''),
      );
    },
  );
}
