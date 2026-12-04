import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/stats_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/consumption/consumption_controller.dart';
import 'package:dayu_zhishui/features/consumption/consumption_state.dart';

import '../../support/memory_account_repository.dart';

void main() {
  group('按账号加载', () {
    test('默认选中当前账号并加载第一页', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      final state = env.controller.state;
      expect(state.status, ConsumptionStatus.data);
      expect(state.selectedAccountId, 'acct-1');
      expect(state.bills.length, 2);
      expect(state.page, 0);
      expect(state.hasMore, isTrue);
      expect(env.stats.pages, [0]);
    });

    test('仅展示具备用水登录的账号', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      expect(env.controller.state.accounts.length, 2);
    });

    test('切换账号重置分页与明细', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.ensurePayment('bill-1');
      expect(env.controller.state.details['bill-1']?.payment, isNotNull);
      final second = env.controller.state.accounts[1];
      await env.controller.selectAccount(second);
      final state = env.controller.state;
      expect(state.selectedAccountId, 'acct-2');
      expect(state.page, 0);
      expect(state.details.containsKey('bill-9'), isTrue);
      expect(state.details.containsKey('bill-1'), isFalse);
      expect(env.stats.accountIds.last, 'acct-2');
    });

    test('没有用水登录账号时为空态', () async {
      final env = _ConsumptionEnv(accounts: [_account('acct-1', false)]);
      addTearDown(env.dispose);
      await env.controller.load();
      expect(env.controller.state.status, ConsumptionStatus.empty);
      expect(env.stats.pages, isEmpty);
    });

    test('第一页失败显示错误，重试恢复', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      env.stats.pageError = const AppError(
        AppErrorCode.network,
        '网络不可用',
        'NETWORK',
      );
      await env.controller.load();
      expect(env.controller.state.status, ConsumptionStatus.error);
      env.stats.pageError = null;
      await env.controller.load();
      expect(env.controller.state.status, ConsumptionStatus.data);
    });
  });

  group('翻页边界', () {
    test('加载更多追加第二页并在无更多时停止', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.loadMore();
      final state = env.controller.state;
      expect(state.page, 1);
      expect(state.bills.length, 3);
      expect(state.hasMore, isFalse);
      expect(env.stats.pages, [0, 1]);
      await env.controller.loadMore();
      expect(env.stats.pages, [0, 1]);
    });

    test('重复点击加载更多只发起一次请求', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      final gate = Completer<void>();
      env.stats.gate = gate;
      final first = env.controller.loadMore();
      final second = env.controller.loadMore();
      await Future<void>.delayed(Duration.zero);
      expect(env.stats.pages, [0, 1]);
      gate.complete();
      await Future.wait([first, second]);
      expect(env.controller.state.page, 1);
    });

    test('第二页失败保留第一页数据并可重试', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      env.stats.failPage = 1;
      await env.controller.loadMore();
      expect(env.controller.state.status, ConsumptionStatus.data);
      expect(env.controller.state.bills.length, 2);
      expect(env.controller.state.loadingMore, isFalse);
      expect(env.controller.state.loadMoreError, isNotEmpty);
      env.stats.failPage = null;
      await env.controller.loadMore();
      expect(env.controller.state.bills.length, 3);
    });

    test('空页但 hasMore 时仍允许继续加载', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      env.stats.pageZero = BillPage(
        records: const <BillRecord>[],
        hasMore: true,
        message: '已读取的账单中暂无接水消费，可继续加载',
      );
      await env.controller.load();
      expect(env.controller.state.status, ConsumptionStatus.data);
      expect(env.controller.state.hasMore, isTrue);
      await env.controller.loadMore();
      expect(env.controller.state.bills.length, 1);
    });

    test('重复账单 id 去重', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      env.stats.nextPage = BillPage(
        records: [_bill('bill-2'), _bill('bill-3')],
        hasMore: false,
        message: '',
      );
      await env.controller.loadMore();
      expect(env.controller.state.bills.map((b) => b.id).toList(), [
        'bill-1',
        'bill-2',
        'bill-3',
      ]);
    });
  });

  group('支付明细', () {
    test('自动加载金额与水量（原生格式化结果）', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      await Future<void>.delayed(Duration.zero);
      final payment = env.controller.state.details['bill-1']?.payment;
      expect(payment?.paymentText, '¥12.34');
      expect(payment?.waterText, '38.6 L');
    });

    test('明细失败可重试', () async {
      final env = _ConsumptionEnv();
      addTearDown(env.dispose);
      env.stats.paymentError = const AppError(
        AppErrorCode.network,
        '明细失败',
        'NETWORK',
      );
      await env.controller.load();
      await Future<void>.delayed(Duration.zero);
      expect(env.controller.state.details['bill-1']?.error, '明细失败');
      env.stats.paymentError = null;
      await env.controller.retryPayment('bill-1');
      expect(env.controller.state.details['bill-1']?.payment, isNotNull);
    });
  });
}

AccountSummary _account(String id, bool hasAppToken) => AccountSummary(
  accountId: id,
  maskedPhone: '$id****8000',
  title: '账号 $id',
  isCurrent: id == 'acct-1',
  appLoginStatus: hasAppToken ? '有效' : '未登录',
  alipayLoginStatus: '未登录',
  deviceSummary: '暂无设备',
  hasAppToken: hasAppToken,
  hasPointsToken: hasAppToken,
);

BillRecord _bill(String id) => BillRecord(
  id: id,
  timeText: '12-03 10:00',
  title: '客厅水表',
  paymentText: '',
  paymentLoaded: false,
  error: '',
  waterText: '',
  parts: const <PaymentPart>[],
);

class _ConsumptionEnv {
  _ConsumptionEnv({List<AccountSummary>? accounts})
    : stats = _ScriptedStats(),
      accounts =
          accounts ?? [_account('acct-1', true), _account('acct-2', true)] {
    container = ProviderContainer(
      overrides: [
        accountRepositoryProvider.overrideWithValue(
          MemoryAccountRepository(this.accounts),
        ),
        statsRepositoryProvider.overrideWithValue(stats),
      ],
    );
    sub = container.listen(consumptionControllerProvider, (_, _) {});
    controller = container.read(consumptionControllerProvider.notifier);
  }

  final List<AccountSummary> accounts;
  final _ScriptedStats stats;
  late final ProviderContainer container;
  late final ProviderSubscription<ConsumptionState> sub;
  late final ConsumptionController controller;

  void dispose() {
    sub.close();
    container.dispose();
  }
}

class _ScriptedStats implements StatsRepository {
  BillPage? pageZero;
  BillPage? nextPage;
  AppError? pageError;
  AppError? paymentError;
  int? failPage;
  Completer<void>? gate;
  final List<int> pages = [];
  final List<String> accountIds = [];

  @override
  Future<Result<String>> refreshRecentWaterBills() async =>
      const Ok<String>('已刷新');

  @override
  Future<Result<BillPage>> loadBills(String accountId, int page) async {
    pages.add(page);
    accountIds.add(accountId);
    if (gate != null && page > 0) await gate!.future;
    if (pageError != null && (failPage == null || failPage == page)) {
      return Err<BillPage>(pageError!);
    }
    if (failPage == page) {
      return const Err<BillPage>(
        AppError(AppErrorCode.network, '加载更多失败', 'NETWORK'),
      );
    }
    if (page == 0) {
      if (pageZero != null) return Ok<BillPage>(pageZero!);
      if (accountId == 'acct-2') {
        return Ok<BillPage>(
          BillPage(
            records: [_bill('bill-9')],
            hasMore: false,
            message: '已加载全部可查询账单 · 仅显示接水消费',
          ),
        );
      }
      return Ok<BillPage>(
        BillPage(
          records: [_bill('bill-1'), _bill('bill-2')],
          hasMore: true,
          message: '已加载 1 页账单 · 仅显示接水消费',
        ),
      );
    }
    return Ok<BillPage>(
      nextPage ??
          BillPage(
            records: [_bill('bill-3')],
            hasMore: false,
            message: '已加载全部可查询账单 · 仅显示接水消费',
          ),
    );
  }

  @override
  Future<Result<BillRecord>> loadBillPayment(
    String accountId,
    String billId,
  ) async {
    if (paymentError != null) return Err<BillRecord>(paymentError!);
    return Ok<BillRecord>(
      BillRecord(
        id: billId,
        timeText: '',
        title: '',
        paymentText: '¥12.34',
        paymentLoaded: true,
        error: '',
        waterText: '38.6 L',
        parts: const <PaymentPart>[],
      ),
    );
  }
}
