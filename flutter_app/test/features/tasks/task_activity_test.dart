import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/task_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';
import 'package:dayu_zhishui/features/tasks/task_activity.dart';

void main() {
  test('任务运行结束会通知数据页刷新，且不依赖任务页存在', () async {
    final run = FakeTaskRunRepository();
    final container = ProviderContainer.test(
      overrides: [
        taskRunRepositoryProvider.overrideWithValue(run),
        taskRepositoryProvider.overrideWithValue(
          FakeTaskRepository(FakeScenario.data, run: run),
        ),
      ],
    );
    addTearDown(container.dispose);
    final revision = container.read(accountRevisionProvider);
    container.read(taskActivityProvider.notifier).ensureStarted();

    run.emit(fakeTaskRunRunning());
    await Future<void>.delayed(Duration.zero);
    expect(container.read(taskActivityProvider).running, isTrue);
    expect(container.read(accountRevisionProvider), revision);

    run.emit(fakeTaskRun());
    await Future<void>.delayed(Duration.zero);
    expect(container.read(taskActivityProvider).running, isFalse);
    expect(container.read(accountRevisionProvider), revision + 1);
  });

  test('后台停止轮询，回前台恢复并立即对齐一次', () async {
    final run = FakeTaskRunRepository();
    final container = ProviderContainer.test(
      overrides: [
        taskRunRepositoryProvider.overrideWithValue(run),
        taskRepositoryProvider.overrideWithValue(
          FakeTaskRepository(FakeScenario.data, run: run),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(taskActivityProvider.notifier).ensureStarted();

    run.emit(fakeTaskRunRunning());
    await Future<void>.delayed(Duration.zero);
    container.read(taskActivityProvider.notifier).setForeground(false);
    container.read(taskActivityProvider.notifier).setForeground(true);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(taskActivityProvider).running, isTrue);
  });
}
