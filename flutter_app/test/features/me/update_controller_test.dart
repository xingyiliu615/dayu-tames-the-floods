import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/update_repository.dart';
import 'package:dayu_zhishui/features/me/update_controller.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';

void main() {
  test('默认每次打开应用检查，默认更新源为 Gitee', () {
    final container = _container(FakeUpdateRepository(FakeScenario.data));
    final state = container.read(updateControllerProvider);

    expect(state.policy, AutoUpdateCheckEnum.onOpen);
    expect(state.source, UpdateSourceEnum.gitee);
  });

  test('加载当前版本与自动检查策略', () async {
    final container = _container(
      FakeUpdateRepository(
        FakeScenario.data,
        policy: AutoUpdateCheckEnum.weekly,
        version: '5.5.0',
      ),
    );

    await container.read(updateControllerProvider.notifier).load();
    final state = container.read(updateControllerProvider);

    expect(state.hasVersion, isTrue);
    expect(state.version, '5.5.0');
    expect(state.policy, AutoUpdateCheckEnum.weekly);
    expect(state.statusText, MeStrings.updateStatusIdle);
  });

  test('手动检查发现新版本', () async {
    final container = _container(FakeUpdateRepository(FakeScenario.data));
    final controller = container.read(updateControllerProvider.notifier);

    final result = await controller.check();
    final state = container.read(updateControllerProvider);

    expect(result?.availableVersion, '5.6.0');
    expect(state.hasAvailable, isTrue);
    expect(state.checking, isFalse);
    expect(state.statusText, '发现新版本 v5.6.0');
  });

  test('手动检查失败时保留可重试文案', () async {
    final container = _container(FakeUpdateRepository(FakeScenario.error));
    final controller = container.read(updateControllerProvider.notifier);

    final result = await controller.check();
    final state = container.read(updateControllerProvider);

    expect(result, isNull);
    expect(state.checking, isFalse);
    expect(state.statusText, contains(MeStrings.updateFailed));
  });

  test('自动检查未到期不发请求', () async {
    final container = _container(FakeUpdateRepository(FakeScenario.data));
    final controller = container.read(updateControllerProvider.notifier);

    final result = await controller.checkIfDue();

    expect(result, isNull);
    expect(container.read(updateControllerProvider).result, isNull);
  });

  test('自动检查到期并发现新版本', () async {
    final container = _container(
      FakeUpdateRepository(
        FakeScenario.data,
        autoCheckResult: AutoCheckResult(
          checked: true,
          result: fakeUpdateCheckResult(),
        ),
      ),
    );
    final controller = container.read(updateControllerProvider.notifier);

    final result = await controller.checkIfDue();

    expect(result?.availableVersion, '5.6.0');
    expect(container.read(updateControllerProvider).hasAvailable, isTrue);
  });

  test('自动检查到期但失败时显示可重试状态', () async {
    final container = _container(
      FakeUpdateRepository(
        FakeScenario.data,
        autoCheckResult: AutoCheckResult(checked: true, result: null),
      ),
    );

    final result = await container
        .read(updateControllerProvider.notifier)
        .checkIfDue();

    expect(result, isNull);
    expect(
      container.read(updateControllerProvider).statusText,
      MeStrings.updateCheckFailed,
    );
  });

  test('保存自动检查策略', () async {
    final repository = FakeUpdateRepository(FakeScenario.data);
    final container = _container(repository);
    final controller = container.read(updateControllerProvider.notifier);

    final result = await controller.setPolicy(AutoUpdateCheckEnum.off);

    expect(result.isError, isFalse);
    expect(result.message, MeStrings.updatePolicySaved);
    expect(
      container.read(updateControllerProvider).policy,
      AutoUpdateCheckEnum.off,
    );
  });

  test('打开外部链接记录 URL；失败返回错误', () async {
    final repository = FakeUpdateRepository(FakeScenario.data);
    final container = _container(repository);
    final controller = container.read(updateControllerProvider.notifier);

    final result = await controller.openUrl('https://example.com/release');
    expect(result.isError, isFalse);
    expect(repository.lastOpenedUrl, 'https://example.com/release');

    final failing = _container(FakeUpdateRepository(FakeScenario.error));
    final failed = await failing
        .read(updateControllerProvider.notifier)
        .openUrl('https://example.com/release');
    expect(failed.isError, isTrue);
  });

  test('更新事件流更新状态文案', () async {
    final repository = FakeUpdateRepository(FakeScenario.data);
    final container = _container(repository);
    final subscription = container.listen(
      updateControllerProvider,
      (previous, next) {},
    );
    addTearDown(subscription.close);

    repository.emitStatus(
      UpdateCheckResult(
        status: '已是最新正式版',
        message: '当前已是最新正式版（v5.5.0）',
        availableVersion: '',
        notes: '',
        url: '',
        downloadUrl: '',
        sha256Url: '',
        source: 'auto',
      ),
    );
    await Future<void>.delayed(Duration.zero);

    final state = container.read(updateControllerProvider);
    expect(state.statusText, '已是最新正式版');
    expect(state.hasAvailable, isFalse);
  });
}

ProviderContainer _container(FakeUpdateRepository repository) {
  return ProviderContainer.test(
    overrides: [updateRepositoryProvider.overrideWithValue(repository)],
  );
}
