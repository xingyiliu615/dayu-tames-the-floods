// 任务页视图状态：加载 / 空（无可运行账号）/ 错误（可重试）/ 数据 + 运行中进度。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

enum TasksStatus {
  /// 首次加载，无数据。
  loading,

  /// 没有账号（可运行账号数为 0）。
  empty,

  /// 加载失败且无上一次数据。
  error,

  /// 有数据。
  data,
}

/// 一次操作（启动任务 / 确认风险）的结果，页面据此展示 Snackbar 或风险弹窗。
@immutable
class TasksActionResult {
  const TasksActionResult({
    this.message = '',
    this.isError = false,
    this.requiresRiskConsent = false,
  });

  final String message;
  final bool isError;

  /// 需要先确认风险（未确认 / 通道返回 RISK_CONSENT_REQUIRED）。
  final bool requiresRiskConsent;
}

@immutable
class TasksState {
  const TasksState({
    this.status = TasksStatus.loading,
    this.overview,
    this.run,
    this.riskConfirmed = false,
    this.starting = false,
    this.error,
  });

  final TasksStatus status;

  /// 可运行账号统计（核心 TaskUiStateFactory）。
  final TaskOverview? overview;

  /// 最近一次任务快照（进度 + 结构化运行记录）。
  final TaskRunSnapshot? run;

  /// 风险确认状态（未确认为 false 时不得运行）。
  final bool riskConfirmed;

  /// 启动请求进行中（前台服务尚未回推运行状态）。
  final bool starting;

  /// 页面级错误：`status == error` 时为失败原因；有数据时表示最近一次刷新失败。
  final AppError? error;

  bool get hasData => overview != null;

  bool get isRunning => run?.running ?? false;

  bool get isBusy => starting || isRunning;

  bool get canRun => overview?.canRun ?? false;

  /// 今日已领完时即使原生仍说 canRun，也不应再允许点“运行”。
  bool get canRunNow => canRun && !dailyComplete;

  bool get dailyKnown => overview?.dailyKnown ?? false;

  int get dailyTotalPoints => overview?.dailyTotalPoints ?? 0;

  int get dailyEarnedPoints => overview?.dailyEarnedPoints ?? 0;

  bool get dailyComplete => overview?.dailyComplete ?? false;

  int get dailyAccountCount => overview?.dailyAccountCount ?? 0;

  int get dailyCompleteAccounts => overview?.dailyCompleteAccounts ?? 0;

  int get runnableAccounts => overview?.runnableAccounts ?? 0;

  int get totalAccounts => overview?.totalAccounts ?? 0;

  int get pointsBlockedAccounts => overview?.pointsBlockedAccounts ?? 0;

  String get summary => overview?.summary ?? '';

  List<TaskRunRecord> get records => run?.records ?? const <TaskRunRecord>[];

  List<TaskLaneSnapshot> get lanes => run?.lanes ?? const <TaskLaneSnapshot>[];

  int get totalGained => run?.totalGained ?? 0;

  TaskRunResultEnum get result => run?.result ?? TaskRunResultEnum.none;

  bool get hasRefreshError => status == TasksStatus.data && error != null;

  /// 结果已产生（非运行中且不是初始 NONE）。
  bool get hasFinished => !isRunning && result != TaskRunResultEnum.none;

  TasksState copyWith({
    TasksStatus? status,
    TaskOverview? overview,
    TaskRunSnapshot? run,
    bool? riskConfirmed,
    bool? starting,
    AppError? error,
    bool clearError = false,
  }) {
    return TasksState(
      status: status ?? this.status,
      overview: overview ?? this.overview,
      run: run ?? this.run,
      riskConfirmed: riskConfirmed ?? this.riskConfirmed,
      starting: starting ?? this.starting,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
