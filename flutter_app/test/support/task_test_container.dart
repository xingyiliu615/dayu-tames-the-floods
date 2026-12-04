import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';

import 'scripted_task_repository.dart';

/// 任务 view-model 测试用容器：注入可控 repository 与假事件流。
ProviderContainer buildTasksContainer(
  ScriptedTaskRepository repository, {
  FakeTaskRunRepository? run,
}) {
  final fakeRun = run ?? FakeTaskRunRepository();
  final container = ProviderContainer(
    overrides: [
      taskRepositoryProvider.overrideWithValue(repository),
      taskRunRepositoryProvider.overrideWithValue(fakeRun),
      accountRepositoryProvider.overrideWithValue(
        FakeAccountRepository(FakeScenario.data),
      ),
    ],
  );
  addTearDown(container.dispose);
  addTearDown(fakeRun.dispose);
  return container;
}

/// 让事件流/微任务送达。
Future<void> flushAsync() => Future<void>.delayed(Duration.zero);
