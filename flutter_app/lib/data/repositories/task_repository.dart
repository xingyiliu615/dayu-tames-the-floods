import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

/// 任务域 repository。
abstract class TaskRepository {
  Future<Result<bool>> isRiskConfirmed();

  Future<Result<void>> confirmRisk();

  Future<Result<TaskStartResult>> startTasks();

  Future<Result<TaskRunSnapshot>> currentTaskRun();
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonTaskRepository implements TaskRepository {
  PigeonTaskRepository({TaskApi? api}) : _api = api ?? TaskApi();

  final TaskApi _api;

  @override
  Future<Result<bool>> isRiskConfirmed() =>
      guard(() => _api.isRiskConfirmed());

  @override
  Future<Result<void>> confirmRisk() => guardUnit(() => _api.confirmRisk());

  @override
  Future<Result<TaskStartResult>> startTasks() => guard(() => _api.startTasks());

  @override
  Future<Result<TaskRunSnapshot>> currentTaskRun() =>
      guard(() => _api.currentTaskRun());
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(
    this.scenario, {
    this.riskConfirmed,
    this.startResult,
    this.taskRun,
  });

  final FakeScenario scenario;
  final bool? riskConfirmed;
  final TaskStartResult? startResult;
  final TaskRunSnapshot? taskRun;

  @override
  Future<Result<bool>> isRiskConfirmed() => guard(
        () => resolveFake(
          scenario,
          data: () => riskConfirmed ?? fakeRiskConfirmed(),
          empty: () => riskConfirmed ?? fakeRiskConfirmed(),
        ),
      );

  @override
  Future<Result<void>> confirmRisk() => guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<TaskStartResult>> startTasks() => guard(
        () => resolveFake(
          scenario,
          data: () => startResult ?? fakeTaskStartResult(),
          empty: () => startResult ?? fakeTaskStartResult(),
        ),
      );

  @override
  Future<Result<TaskRunSnapshot>> currentTaskRun() => guard(
        () => resolveFake(
          scenario,
          data: () => taskRun ?? fakeTaskRun(),
          empty: fakeTaskRunEmpty,
        ),
      );
}
