import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 任务域 repository。
abstract class TaskRepository {
  Future<Result<bool>> isRiskConfirmed();

  Future<Result<void>> confirmRisk();

  Future<Result<TaskStartResult>> startTasks();

  Future<Result<TaskRunSnapshot>> currentTaskRun();

  /// 可运行账号统计（核心 TaskUiStateFactory，不在 Dart 侧判断登录状态）。
  Future<Result<TaskOverview>> taskOverview();

  /// 清空本机保存的运行记录（原生在任务运行中会拒绝）。
  Future<Result<void>> clearRunHistory();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonTaskRepository implements TaskRepository {
  PigeonTaskRepository({TaskApi? api}) : _api = api ?? TaskApi();

  final TaskApi _api;

  @override
  Future<Result<bool>> isRiskConfirmed() => guard(() => _api.isRiskConfirmed());

  @override
  Future<Result<void>> confirmRisk() => guardUnit(() => _api.confirmRisk());

  @override
  Future<Result<TaskStartResult>> startTasks() =>
      guard(() => _api.startTasks());

  @override
  Future<Result<TaskRunSnapshot>> currentTaskRun() =>
      guard(() => _api.currentTaskRun());

  @override
  Future<Result<TaskOverview>> taskOverview() =>
      guard(() => _api.taskOverview());

  @override
  Future<Result<void>> clearRunHistory() =>
      guardUnit(() => _api.clearTaskRunHistory());
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(
    this.scenario, {
    this.riskConfirmed,
    this.startResult,
    this.taskRun,
    this.overview,
    this.run,
  });

  final FakeScenario scenario;
  final bool? riskConfirmed;
  final TaskStartResult? startResult;
  final TaskRunSnapshot? taskRun;
  final TaskOverview? overview;

  /// debug 手动验证用：启动成功后推进假的运行进度。
  final FakeTaskRunRepository? run;

  @override
  Future<Result<bool>> isRiskConfirmed() => guard(
    () => resolveFake(
      scenario,
      data: () => riskConfirmed ?? fakeRiskConfirmed(),
      empty: () => riskConfirmed ?? fakeRiskConfirmed(),
    ),
  );

  @override
  Future<Result<void>> confirmRisk() =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<TaskStartResult>> startTasks() => guard(() async {
    final value = await resolveFake(
      scenario,
      data: () => startResult ?? fakeTaskStartResult(),
      empty: () => startResult ?? fakeTaskStartResult(),
    );
    if (value.result == TaskStartResultEnum.started) run?.simulateRun();
    return value;
  });

  @override
  Future<Result<TaskRunSnapshot>> currentTaskRun() => guard(
    () => resolveFake(
      scenario,
      // fake 运行过程由事件流推进；拉取时同样返回最新快照，模拟后台恢复。
      data: () => run?.current ?? taskRun ?? fakeTaskRun(),
      empty: fakeTaskRunEmpty,
    ),
  );

  @override
  Future<Result<TaskOverview>> taskOverview() => guard(
    () => resolveFake(
      scenario,
      data: () => overview ?? fakeTaskOverview(),
      empty: () => overview ?? fakeTaskOverviewEmpty(),
    ),
  );

  @override
  Future<Result<void>> clearRunHistory() =>
      guardUnit(() => resolveFakeUnit(scenario));
}
