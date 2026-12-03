import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/repositories/task_repository.dart';
import 'package:water_widget/data/result.dart';

/// 任务 repository 的可控测试替身：按需返回账号统计、运行快照、启动/确认结果。
class ScriptedTaskRepository implements TaskRepository {
  ScriptedTaskRepository({
    TaskOverview? overview,
    TaskRunSnapshot? snapshot,
    this.riskConfirmed = true,
    Result<TaskStartResult>? startResult,
    Result<void>? confirmResult,
  })  : overview = overview ?? fakeTaskOverview(),
        snapshot = snapshot ?? fakeTaskRunEmpty(),
        startResult = startResult ?? Ok<TaskStartResult>(fakeTaskStartResult()),
        confirmResult = confirmResult ?? const Ok<void>(null);

  TaskOverview overview;
  TaskRunSnapshot snapshot;
  bool riskConfirmed;
  Result<TaskStartResult> startResult;
  Result<void> confirmResult;

  /// 下一次 `taskOverview` 返回该值后清空（用于账号切换/运行结束后的刷新）。
  TaskOverview? nextOverview;

  /// 非空时 `taskOverview` 返回该错误。
  AppError? overviewError;

  int startCalls = 0;
  int confirmCalls = 0;

  @override
  Future<Result<bool>> isRiskConfirmed() async => Ok<bool>(riskConfirmed);

  @override
  Future<Result<void>> confirmRisk() async {
    confirmCalls++;
    if (confirmResult is Ok<void>) riskConfirmed = true;
    return confirmResult;
  }

  @override
  Future<Result<TaskStartResult>> startTasks() async {
    startCalls++;
    return startResult;
  }

  @override
  Future<Result<TaskRunSnapshot>> currentTaskRun() async => Ok(snapshot);

  @override
  Future<Result<TaskOverview>> taskOverview() async {
    final error = overviewError;
    if (error != null) return Err<TaskOverview>(error);
    final next = nextOverview;
    if (next != null) {
      nextOverview = null;
      overview = next;
    }
    return Ok(overview);
  }
}
