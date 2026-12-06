import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/tasks/tasks_controller.dart';
import 'package:dayu_zhishui/features/tasks/tasks_state.dart';
import 'package:dayu_zhishui/l10n/strings_tasks.dart';

import '../../support/scripted_task_repository.dart';
import '../../support/task_test_container.dart';

void main() {
  group('TasksController 加载', () {
    test('成功加载可运行账号数、运行快照与风险状态', () async {
      final repository = ScriptedTaskRepository(
        overview: fakeTaskOverview(),
        snapshot: fakeTaskRun(),
        riskConfirmed: true,
      );
      final container = buildTasksContainer(repository);

      await container.read(tasksControllerProvider.notifier).load();
      final state = container.read(tasksControllerProvider);

      expect(state.status, TasksStatus.data);
      expect(state.runnableAccounts, 2);
      expect(state.canRun, isTrue);
      expect(state.riskConfirmed, isTrue);
      expect(state.records, isNotEmpty);
      expect(state.totalGained, 13);
      expect(state.result, TaskRunResultEnum.completed);
    });

    test('加载失败进入错误状态，重试后恢复', () async {
      final repository = ScriptedTaskRepository();
      repository.overviewError = const AppError(
        AppErrorCode.network,
        '网络不可用',
        'NETWORK',
      );
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);

      await controller.load();
      expect(container.read(tasksControllerProvider).status, TasksStatus.error);

      repository.overviewError = null;
      await controller.load();
      final state = container.read(tasksControllerProvider);

      expect(state.status, TasksStatus.data);
      expect(state.error, isNull);
    });

    test('没有账号时进入空状态', () async {
      final repository = ScriptedTaskRepository(
        overview: fakeTaskOverviewEmpty(),
        snapshot: fakeTaskRunEmpty(),
      );
      final container = buildTasksContainer(repository);

      await container.read(tasksControllerProvider.notifier).load();

      expect(container.read(tasksControllerProvider).status, TasksStatus.empty);
      expect(container.read(tasksControllerProvider).canRun, isFalse);
    });

    test('刷新失败时保留上一次数据并给出可重试错误', () async {
      final repository = ScriptedTaskRepository();
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);

      await controller.load();
      repository.overviewError = const AppError(
        AppErrorCode.network,
        '网络不可用',
        'NETWORK',
      );
      await controller.refresh();
      final state = container.read(tasksControllerProvider);

      expect(state.status, TasksStatus.data);
      expect(state.hasRefreshError, isTrue);
      expect(state.overview, isNotNull);
    });
  });

  group('TasksController 风险确认', () {
    test('未确认风险时拒绝运行且不调用核心启动', () async {
      final repository = ScriptedTaskRepository(riskConfirmed: false);
      final container = buildTasksContainer(repository);
      await container.read(tasksControllerProvider.notifier).load();

      final result = await container
          .read(tasksControllerProvider.notifier)
          .run();

      expect(result.requiresRiskConsent, isTrue);
      expect(repository.startCalls, 0);
    });

    test('确认风险后可运行，并记录确认调用', () async {
      final repository = ScriptedTaskRepository(riskConfirmed: false);
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final confirmed = await controller.confirmRisk();
      expect(confirmed.isError, isFalse);
      expect(repository.confirmCalls, 1);
      expect(container.read(tasksControllerProvider).riskConfirmed, isTrue);

      final result = await controller.run();
      expect(result.requiresRiskConsent, isFalse);
      expect(result.isError, isFalse);
      expect(repository.startCalls, 1);
      expect(result.message, TasksStrings.runStarted);
    });

    test('确认失败时保留未确认并返回错误文案', () async {
      final repository = ScriptedTaskRepository(riskConfirmed: false);
      repository.confirmResult = const Err<void>(
        AppError(AppErrorCode.network, '网络不可用', 'NETWORK'),
      );
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final result = await controller.confirmRisk();

      expect(result.isError, isTrue);
      expect(result.message, contains(TasksStrings.confirmFailed));
      expect(container.read(tasksControllerProvider).riskConfirmed, isFalse);
    });
  });

  group('TasksController 今日已领完', () {
    test('核心返回 alreadyCompleted 时按成功提示处理', () async {
      final repository = ScriptedTaskRepository(
        riskConfirmed: true,
        startResult: Ok<TaskStartResult>(
          TaskStartResult(
            result: TaskStartResultEnum.alreadyCompleted,
            message: TasksStrings.alreadyCompleted,
          ),
        ),
      );
      final container = buildTasksContainer(repository);
      await container.read(tasksControllerProvider.notifier).load();

      final result = await container
          .read(tasksControllerProvider.notifier)
          .run();

      expect(repository.startCalls, 1);
      expect(result.isError, isFalse);
      expect(result.message, TasksStrings.alreadyCompleted);
    });

    test('不调用核心启动并提示已领取完成', () async {
      final repository = ScriptedTaskRepository(
        overview: TaskOverview(
          totalAccounts: 1,
          runnableAccounts: 1,
          dualPlatformAccounts: 0,
          canRun: true,
          summary: '1 个账号可运行',
          pointsBlockedAccounts: 0,
          dailyKnown: true,
          dailyTotalPoints: 20,
          dailyEarnedPoints: 20,
          dailyComplete: true,
          dailyAccountCount: 1,
          dailyCompleteAccounts: 1,
        ),
        riskConfirmed: true,
      );
      final container = buildTasksContainer(repository);
      await container.read(tasksControllerProvider.notifier).load();

      final result = await container
          .read(tasksControllerProvider.notifier)
          .run();

      expect(repository.startCalls, 0);
      expect(result.message, TasksStrings.alreadyCompleted);
      expect(container.read(tasksControllerProvider).canRunNow, isFalse);
    });
  });

  group('TasksController 运行记录', () {
    test('清空记录后刷新为空并返回成功文案', () async {
      final repository = ScriptedTaskRepository(snapshot: fakeTaskRun());
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();
      expect(container.read(tasksControllerProvider).records, isNotEmpty);

      final result = await controller.clearRecords();

      expect(repository.clearCalls, 1);
      expect(result.isError, isFalse);
      expect(result.message, TasksStrings.recordsCleared);
      expect(container.read(tasksControllerProvider).records, isEmpty);
    });

    test('任务运行中不调用清空通道', () async {
      final repository = ScriptedTaskRepository(snapshot: fakeTaskRunRunning());
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final result = await controller.clearRecords();

      expect(repository.clearCalls, 0);
      expect(result.isError, isTrue);
      expect(result.message, TasksStrings.recordsClearRunning);
    });

    test('清空失败保留原记录并返回错误', () async {
      final repository = ScriptedTaskRepository(
        snapshot: fakeTaskRun(),
        clearResult: const Err<void>(
          AppError(AppErrorCode.unknown, '磁盘不可用', 'UNKNOWN'),
        ),
      );
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final result = await controller.clearRecords();

      expect(result.isError, isTrue);
      expect(result.message, contains(TasksStrings.recordsClearFailed));
      expect(container.read(tasksControllerProvider).records, isNotEmpty);
    });
  });
}
