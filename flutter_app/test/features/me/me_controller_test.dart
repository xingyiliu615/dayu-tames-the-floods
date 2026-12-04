import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/login_status_repository.dart';
import 'package:dayu_zhishui/data/repositories/settings_repository.dart';
import 'package:dayu_zhishui/features/me/me_controller.dart';
import 'package:dayu_zhishui/features/me/me_state.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';

import '../../support/memory_account_repository.dart';

void main() {
  group('MeController 加载', () {
    test('加载账号、当前账号与水量设置摘要', () async {
      final container = _container();
      await container.read(meControllerProvider.notifier).load();
      final state = container.read(meControllerProvider);

      expect(state.status, MeStatus.data);
      expect(state.accounts.length, 2);
      expect(state.currentAccount?.accountId, 'acct-1');
      expect(state.currentAccount?.maskedPhone, '138****8000');
      expect(state.waterUsage?.amountYuan, '3.50');
      expect(state.error, isNull);
    });

    test('没有账号时进入空状态但保留设置读取结果', () async {
      final container = _container(account: MemoryAccountRepository([]));
      await container.read(meControllerProvider.notifier).load();
      final state = container.read(meControllerProvider);

      expect(state.status, MeStatus.empty);
      expect(state.currentAccount, isNull);
      expect(state.waterUsage, isNotNull);
    });

    test('加载失败进入错误状态，重试后恢复', () async {
      final repository = MemoryAccountRepository(fakeAccounts())
        ..failList = true;
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);

      await controller.load();
      expect(container.read(meControllerProvider).status, MeStatus.error);

      repository.failList = false;
      await controller.load();
      final state = container.read(meControllerProvider);
      expect(state.status, MeStatus.data);
      expect(state.error, isNull);
    });

    test('刷新失败保留已有账号并给出可重试错误', () async {
      final repository = MemoryAccountRepository(fakeAccounts());
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();

      repository.failList = true;
      await controller.refresh();
      final state = container.read(meControllerProvider);

      expect(state.status, MeStatus.data);
      expect(state.accounts, isNotEmpty);
      expect(state.hasRefreshError, isTrue);
    });
  });

  group('MeController 账号操作', () {
    test('切换账号后更新当前账号并通知首页刷新', () async {
      final repository = MemoryAccountRepository(fakeAccounts());
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();

      final revision = container.read(accountRevisionProvider);
      final target = container.read(meControllerProvider).accounts[1];
      final result = await controller.switchAccount(target);

      expect(result.isError, isFalse);
      expect(result.message, MeStrings.accountSwitched);
      expect(repository.switchCalls, 1);
      expect(
        container.read(meControllerProvider).currentAccount?.accountId,
        'acct-2',
      );
      expect(container.read(accountRevisionProvider), revision + 1);
    });

    test('切换失败返回具体错误且不改变当前账号', () async {
      final repository = MemoryAccountRepository(fakeAccounts())
        ..failSwitch = true;
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();

      final revision = container.read(accountRevisionProvider);
      final result = await controller.switchAccount(
        container.read(meControllerProvider).accounts[1],
      );

      expect(result.isError, isTrue);
      expect(result.message, contains(MeStrings.accountSwitchFailed));
      expect(
        container.read(meControllerProvider).currentAccount?.accountId,
        'acct-1',
      );
      expect(container.read(accountRevisionProvider), revision);
    });

    test('删除当前账号后回退到剩余账号', () async {
      final repository = MemoryAccountRepository(fakeAccounts());
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();

      final current = container.read(meControllerProvider).currentAccount!;
      final result = await controller.deleteAccount(current);

      expect(result.isError, isFalse);
      expect(result.message, MeStrings.accountDeleted);
      final state = container.read(meControllerProvider);
      expect(state.accounts.length, 1);
      expect(state.currentAccount?.accountId, 'acct-2');
    });

    test('删除失败保留账号并返回错误', () async {
      final repository = MemoryAccountRepository(fakeAccounts())
        ..failDelete = true;
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();

      final result = await controller.deleteAccount(
        container.read(meControllerProvider).accounts.first,
      );

      expect(result.isError, isTrue);
      expect(result.message, contains(MeStrings.accountDeleteFailed));
      expect(container.read(meControllerProvider).accounts.length, 2);
    });

    test('登录状态事件流到达后重新读取账号列表', () async {
      final statuses = FakeLoginStatusRepository();
      final repository = MemoryAccountRepository(fakeAccounts());
      final container = _container(account: repository, statuses: statuses);
      await container.read(meControllerProvider.notifier).load();
      expect(repository.listCalls, 1);

      statuses.emit(<AccountLoginStatus>[
        AccountLoginStatus(
          accountId: 'acct-1',
          appStatus: TokenValidityEnum.valid,
          alipayStatus: TokenValidityEnum.unchecked,
        ),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(repository.listCalls, greaterThanOrEqualTo(2));
    });

    test('下拉刷新不重新发起登录状态检查', () async {
      final repository = MemoryAccountRepository(fakeAccounts());
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();
      final afterLoad = repository.checkCalls;
      expect(afterLoad, greaterThan(0));

      await controller.refresh();
      await controller.refresh();

      // 刷新只重读列表；状态探测是网络请求，重复触发会把瞬时失败显示成「已失效」。
      expect(repository.checkCalls, afterLoad);
      expect(repository.listCalls, greaterThanOrEqualTo(3));
    });

    test('检查登录状态失败返回可读错误', () async {
      final repository = MemoryAccountRepository(fakeAccounts())
        ..failCheck = true;
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();

      final result = await controller.checkLoginStatus('acct-1');

      expect(result.isError, isTrue);
      expect(result.message, contains(MeStrings.accountCheckFailed));
      expect(container.read(meControllerProvider).checkingIds, isEmpty);
    });

    test('复制登录信息仅经原生接口，并返回提示', () async {
      final repository = MemoryAccountRepository(fakeAccounts());
      final container = _container(account: repository);
      await container.read(meControllerProvider.notifier).load();

      final result = await container
          .read(meControllerProvider.notifier)
          .copyToken('acct-1');

      expect(result.isError, isFalse);
      expect(result.message, MeStrings.accountCopied);
      expect(repository.copyCalls, 1);
      // 界面只有单一登录，复制固定走 App 通道凭据。
      expect(repository.lastCopyApp, isTrue);
    });

    test('清除历史积分凭据后账号标记消失', () async {
      final accounts = [
        AccountSummary(
          accountId: 'acct-1',
          maskedPhone: '138****8000',
          title: '默认账户',
          isCurrent: true,
          appLoginStatus: '有效',
          alipayLoginStatus: '未登录',
          deviceSummary: '2 台设备',
          hasAppToken: true,
          hasLegacyPointsToken: true,
        ),
      ];
      final repository = MemoryAccountRepository(accounts);
      final container = _container(account: repository);
      final controller = container.read(meControllerProvider.notifier);
      await controller.load();

      final result = await controller.clearLegacyPointsToken('acct-1');

      expect(result.isError, isFalse);
      expect(result.message, MeStrings.accountClearLegacyPointsDone);
      expect(
        container.read(meControllerProvider).accounts.first.hasLegacyPointsToken,
        isFalse,
      );
    });
  });
}

ProviderContainer _container({
  AccountRepository? account,
  FakeLoginStatusRepository? statuses,
  SettingsRepository? settings,
}) {
  return ProviderContainer.test(
    overrides: [
      accountRepositoryProvider.overrideWithValue(
        account ?? MemoryAccountRepository(fakeAccounts()),
      ),
      settingsRepositoryProvider.overrideWithValue(
        settings ?? FakeSettingsRepository(FakeScenario.data),
      ),
      loginStatusRepositoryProvider.overrideWithValue(
        statuses ?? FakeLoginStatusRepository(),
      ),
    ],
  );
}
