import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

/// 积分域 repository（多账号概览）。
abstract class ScoreRepository {
  Future<Result<List<ScoreAccountOverview>>> loadScoreOverview();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonScoreRepository implements ScoreRepository {
  PigeonScoreRepository({ScoreApi? api}) : _api = api ?? ScoreApi();

  final ScoreApi _api;

  @override
  Future<Result<List<ScoreAccountOverview>>> loadScoreOverview() =>
      guard(() => _api.loadScoreOverview());
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeScoreRepository implements ScoreRepository {
  FakeScoreRepository(this.scenario, {this.overview});

  final FakeScenario scenario;
  final List<ScoreAccountOverview>? overview;

  @override
  Future<Result<List<ScoreAccountOverview>>> loadScoreOverview() => guard(
    () => resolveFake(
      scenario,
      data: () => overview ?? fakeScoreOverview(),
      empty: () => const <ScoreAccountOverview>[],
    ),
  );
}
