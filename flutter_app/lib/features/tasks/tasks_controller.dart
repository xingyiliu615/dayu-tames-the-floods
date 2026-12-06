// 任务页 view-model：账号统计、风险确认、启动任务、进度事件与运行记录。
//
// 任务执行、并发、限流与积分核验全部在原生核心（TaskForegroundService /
// TokenTaskRateLimiter）；本类只经 repository 调用并把结果转成视图状态。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/tasks/tasks_state.dart';
import 'package:dayu_zhishui/l10n/strings_tasks.dart';

final tasksControllerProvider = NotifierProvider<TasksController, TasksState>(
  TasksController.new,
);

class TasksController extends Notifier<TasksState> {
  StreamSubscription<TaskRunSnapshot>? _subscription;
  Future<void>? _inFlight;
  bool _started = false;

  @override
  TasksState build() {
    final repository = ref.watch(taskRunRepositoryProvider);
    _subscription = repository.watch().listen(
      _onSnapshot,
      onError: (Object _) {},
    );
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });
    // 切换 / 删除账号后重新统计可运行账号（账号本身仍以原生 AccountStore 为准）。
    ref.listen<int>(accountRevisionProvider, (previous, next) {
      if (next != previous) unawaited(_refreshOverview());
    });
    return const TasksState();
  }

  /// 首次进入任务页时调用；重复调用不会重复加载。
  ///
  /// 延迟到下一个事件循环再改状态：`initState` 期间不允许修改 provider。
  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() {
      unawaited(load());
    });
  }

  /// 首次加载 / 错误页重试。
  Future<void> load() => _run(initial: true);

  /// 回前台或下拉刷新：重新拉取账号统计与最新运行快照。
  Future<void> refresh() => _run(initial: false);

  Future<void> _run({required bool initial}) {
    final running = _inFlight;
    if (running != null) return running;
    final future = _execute(initial: initial).whenComplete(() {
      _inFlight = null;
    });
    _inFlight = future;
    return future;
  }

  Future<void> _execute({required bool initial}) async {
    if (initial && !state.hasData) {
      state = state.copyWith(status: TasksStatus.loading, clearError: true);
    }
    final overviewResult = await ref
        .read(taskRepositoryProvider)
        .taskOverview();
    if (!ref.mounted) return;
    final overview = overviewResult.valueOrNull;
    if (overview == null) {
      _applyError(overviewResult.errorOrNull!);
      return;
    }
    final runResult = await ref.read(taskRepositoryProvider).currentTaskRun();
    if (!ref.mounted) return;
    final run = runResult.valueOrNull;
    if (run == null) {
      _applyError(runResult.errorOrNull!);
      return;
    }
    // 风险确认读取失败时按「未确认」处理（安全优先），不阻塞其余数据展示。
    final riskResult = await ref.read(taskRepositoryProvider).isRiskConfirmed();
    if (!ref.mounted) return;
    final riskConfirmed = riskResult.valueOrNull ?? state.riskConfirmed;
    state = state.copyWith(
      status: overview.totalAccounts == 0
          ? TasksStatus.empty
          : TasksStatus.data,
      overview: overview,
      run: run,
      riskConfirmed: riskConfirmed,
      starting: false,
      clearError: true,
    );
  }

  void _applyError(AppError error) {
    if (state.hasData) {
      // 保留上一次数据，页面顶部提示可重试。
      state = state.copyWith(error: error, starting: false);
      return;
    }
    state = TasksState(
      status: TasksStatus.error,
      error: error,
      run: state.run,
      riskConfirmed: state.riskConfirmed,
    );
  }

  // ============================ 风险确认 ============================

  /// 确认风险提示（文案与条件沿用核心 TaskRiskConsent）。
  Future<TasksActionResult> confirmRisk() async {
    final result = await ref.read(taskRepositoryProvider).confirmRisk();
    if (!ref.mounted) return const TasksActionResult();
    if (result case Ok()) {
      state = state.copyWith(riskConfirmed: true);
      return const TasksActionResult();
    }
    return TasksActionResult(
      message:
          '${TasksStrings.confirmFailed}${result.errorOrNull?.message ?? ''}',
      isError: true,
    );
  }

  // ============================ 运行任务 ============================

  /// 启动今日任务。风险未确认时返回 [TasksActionResult.requiresRiskConsent]，不调用核心。
  Future<TasksActionResult> run() async {
    if (state.isBusy) return const TasksActionResult();
    if (state.dailyComplete) {
      return const TasksActionResult(message: TasksStrings.alreadyCompleted);
    }
    if (!state.riskConfirmed) {
      return const TasksActionResult(
        requiresRiskConsent: true,
        message: TasksStrings.riskRequired,
      );
    }
    state = state.copyWith(starting: true);
    final result = await ref.read(taskRepositoryProvider).startTasks();
    if (!ref.mounted) return const TasksActionResult();
    state = state.copyWith(starting: false);
    switch (result) {
      case Ok(:final value):
        switch (value.result) {
          case TaskStartResultEnum.started:
            unawaited(refreshRun());
            return const TasksActionResult(message: TasksStrings.runStarted);
          case TaskStartResultEnum.alreadyRunning:
            unawaited(refreshRun());
            return TasksActionResult(message: value.message, isError: true);
          case TaskStartResultEnum.alreadyCompleted:
            unawaited(_refreshOverview());
            return TasksActionResult(message: value.message);
          case TaskStartResultEnum.riskNotConfirmed:
            state = state.copyWith(riskConfirmed: false);
            return const TasksActionResult(
              requiresRiskConsent: true,
              message: TasksStrings.riskRequired,
            );
          case TaskStartResultEnum.noAccounts:
          case TaskStartResultEnum.failed:
            return TasksActionResult(message: value.message, isError: true);
        }
      case Err(:final error):
        return _runError(error);
    }
  }

  TasksActionResult _runError(AppError error) {
    if (error.code == AppErrorCode.riskConsentRequired) {
      state = state.copyWith(riskConfirmed: false);
      return const TasksActionResult(
        requiresRiskConsent: true,
        message: TasksStrings.riskRequired,
      );
    }
    if (error.code == AppErrorCode.rateLimited) {
      // 原文案 + 原因说明：频率限制由核心控制，不会为了提高成功率而加速。
      return TasksActionResult(
        message: TasksStrings.rateLimited(error.message),
        isError: true,
      );
    }
    return TasksActionResult(message: error.message, isError: true);
  }

  // ============================ 刷新 ============================

  /// 只重新拉取最新运行快照（事件流断开或后台恢复时兜底）。
  Future<void> refreshRun() async {
    final result = await ref.read(taskRepositoryProvider).currentTaskRun();
    if (!ref.mounted) return;
    if (result case Ok(:final value)) {
      _applySnapshot(value);
    }
  }

  Future<void> _refreshOverview() async {
    final result = await ref.read(taskRepositoryProvider).taskOverview();
    if (!ref.mounted) return;
    if (result case Ok(:final value)) {
      state = state.copyWith(
        overview: value,
        status: value.totalAccounts == 0 ? TasksStatus.empty : TasksStatus.data,
      );
    }
  }

  /// 清空本机保存的运行记录；原生会拒绝运行中的清空请求。
  Future<TasksActionResult> clearRecords() async {
    if (state.isRunning) {
      return const TasksActionResult(
        message: TasksStrings.recordsClearRunning,
        isError: true,
      );
    }
    final result = await ref.read(taskRepositoryProvider).clearRunHistory();
    if (!ref.mounted) return const TasksActionResult();
    if (result case Err(:final error)) {
      return TasksActionResult(
        message: '${TasksStrings.recordsClearFailed}${error.message}',
        isError: true,
      );
    }
    await refreshRun();
    if (!ref.mounted) return const TasksActionResult();
    return const TasksActionResult(message: TasksStrings.recordsCleared);
  }

  // ============================ 事件流 ============================

  void _onSnapshot(TaskRunSnapshot snapshot) {
    if (!ref.mounted) return;
    _applySnapshot(snapshot);
  }

  void _applySnapshot(TaskRunSnapshot snapshot) {
    state = state.copyWith(
      run: snapshot,
      starting: snapshot.running ? false : state.starting,
    );
  }
}
