import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/tasks/tasks_controller.dart';

import '../../support/scripted_task_repository.dart';
import '../../support/task_test_container.dart';

void main() {
  group('TasksController 运行', () {
    test('启动成功后拉取最新快照并进入运行中', () async {
      final repository = ScriptedTaskRepository();
      final run = FakeTaskRunRepository();
      final container = buildTasksContainer(repository, run: run);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();
      repository.snapshot = fakeTaskRunRunning();

      final result = await controller.run();
      await flushAsync();
      final state = container.read(tasksControllerProvider);

      expect(result.isError, isFalse);
      expect(state.isRunning, isTrue);
      expect(state.isBusy, isTrue);
      expect(state.lanes, isNotEmpty);
      expect(state.lanes.first.accountLabel, '138****8000');
    });

    test('事件流推送部分失败结果与已核验积分', () async {
      final repository = ScriptedTaskRepository();
      final run = FakeTaskRunRepository();
      final container = buildTasksContainer(repository, run: run);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();
      expect(container.read(tasksControllerProvider).isRunning, isFalse);

      run.emit(fakeTaskRunRunning());
      await flushAsync();
      expect(container.read(tasksControllerProvider).isRunning, isTrue);

      run.emit(fakeTaskRunPartial());
      await flushAsync();
      final state = container.read(tasksControllerProvider);

      expect(state.isRunning, isFalse);
      expect(state.hasFinished, isTrue);
      expect(state.result, TaskRunResultEnum.partial);
      expect(
        state.records.where((record) => record.verified).map((r) => r.gained),
        contains(5),
      );
      expect(state.records.any((record) => record.failure), isTrue);
    });

    test('启动返回已运行时展示核心原文案', () async {
      final repository = ScriptedTaskRepository(
        startResult: Ok<TaskStartResult>(
          TaskStartResult(
            result: TaskStartResultEnum.alreadyRunning,
            message: '积分任务正在运行，请勿重复启动',
          ),
        ),
      );
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final result = await controller.run();

      expect(result.isError, isTrue);
      expect(result.message, '积分任务正在运行，请勿重复启动');
      expect(repository.startCalls, 1);
    });

    test('通道返回 RISK_CONSENT_REQUIRED 时要求重新确认风险', () async {
      final repository = ScriptedTaskRepository(
        startResult: const Err<TaskStartResult>(
          AppError(
            AppErrorCode.riskConsentRequired,
            '请先进入积分任务页，阅读风险提示并确认',
            'RISK_CONSENT_REQUIRED',
          ),
        ),
      );
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final result = await controller.run();
      final state = container.read(tasksControllerProvider);

      expect(result.requiresRiskConsent, isTrue);
      expect(state.riskConfirmed, isFalse);
    });

    test('被限流时展示原文案并说明原因', () async {
      final repository = ScriptedTaskRepository(
        startResult: const Err<TaskStartResult>(
          AppError(AppErrorCode.rateLimited, '请求过于频繁，请稍后再试', 'RATE_LIMITED'),
        ),
      );
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final result = await controller.run();

      expect(result.isError, isTrue);
      expect(result.message, contains('请求过于频繁，请稍后再试'));
      expect(result.message, contains('频率限制'));
      expect(result.message, contains('不会提高请求频率'));
    });

    test('没有可运行账号时返回核心原文案', () async {
      final repository = ScriptedTaskRepository(
        startResult: Ok<TaskStartResult>(
          TaskStartResult(
            result: TaskStartResultEnum.noAccounts,
            message: '没有可运行账号，请先登录账号',
          ),
        ),
      );
      final container = buildTasksContainer(repository);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();

      final result = await controller.run();

      expect(result.isError, isTrue);
      expect(result.message, '没有可运行账号，请先登录账号');
    });
  });

  group('TasksController 后台恢复', () {
    test('回前台拉取最新快照后恢复运行进度与结果', () async {
      final repository = ScriptedTaskRepository(snapshot: fakeTaskRunEmpty());
      final run = FakeTaskRunRepository();
      final container = buildTasksContainer(repository, run: run);
      final controller = container.read(tasksControllerProvider.notifier);
      await controller.load();
      expect(container.read(tasksControllerProvider).isRunning, isFalse);

      // 后台期间事件流没有送达，但原生核心仍在执行。
      repository.snapshot = fakeTaskRunRunning();
      await controller.refresh();

      expect(container.read(tasksControllerProvider).isRunning, isTrue);
      expect(container.read(tasksControllerProvider).lanes, isNotEmpty);

      repository.snapshot = fakeTaskRunPartial();
      await controller.refresh();
      final state = container.read(tasksControllerProvider);

      expect(state.isRunning, isFalse);
      expect(state.result, TaskRunResultEnum.partial);
      expect(state.records, isNotEmpty);
    });

    test('账号切换后重新统计可运行账号数', () async {
      final repository = ScriptedTaskRepository(overview: fakeTaskOverview());
      final container = buildTasksContainer(repository);
      await container.read(tasksControllerProvider.notifier).load();
      expect(container.read(tasksControllerProvider).runnableAccounts, 2);

      repository.nextOverview = TaskOverview(
        totalAccounts: 1,
        runnableAccounts: 1,
        dualPlatformAccounts: 0,
        canRun: true,
        summary: '1 个账号可运行',
        pointsBlockedAccounts: 0,
        dailyKnown: true,
        dailyTotalPoints: 20,
        dailyEarnedPoints: 5,
        dailyComplete: false,
        dailyAccountCount: 1,
        dailyCompleteAccounts: 0,
      );
      container.read(accountRevisionProvider.notifier).bump();
      await flushAsync();

      final state = container.read(tasksControllerProvider);
      expect(state.runnableAccounts, 1);
      expect(state.summary, '1 个账号可运行');
    });
  });
}
