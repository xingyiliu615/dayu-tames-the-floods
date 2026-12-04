import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/stats_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/consumption/consumption_page.dart';
import 'package:dayu_zhishui/l10n/strings_consumption.dart';
import 'package:dayu_zhishui/theme/app_theme.dart';

import '../../support/memory_account_repository.dart';

void main() {
  testWidgets('翻页追加记录并在无更多时隐藏按钮', (tester) async {
    final stats = _Stats();
    await _pump(tester, stats);
    expect(find.text('客厅水表'), findsNWidgets(2));
    expect(find.text(ConsumptionStrings.loadMore), findsOneWidget);
    await tester.tap(find.text(ConsumptionStrings.loadMore));
    await tester.pumpAndSettle();
    expect(find.text('厨房水表'), findsOneWidget);
    expect(find.text(ConsumptionStrings.loadMore), findsNothing);
    expect(find.text(ConsumptionStrings.note), findsOneWidget);
    expect(stats.pages, [0, 1]);
  });

  testWidgets('加载更多失败保留已有记录并显示重试', (tester) async {
    final stats = _Stats(failPage: 1);
    await _pump(tester, stats);
    await tester.tap(find.text(ConsumptionStrings.loadMore));
    await tester.pumpAndSettle();
    expect(find.text(ConsumptionStrings.loadMoreFailed), findsOneWidget);
    expect(find.text('客厅水表'), findsNWidgets(2));
    stats.failPage = null;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text(ConsumptionStrings.loadMore), findsNothing);
    expect(find.text('厨房水表'), findsOneWidget);
  });

  testWidgets('空结果显示空态', (tester) async {
    final stats = _Stats(empty: true);
    await _pump(tester, stats);
    expect(find.text(ConsumptionStrings.emptyTitle), findsOneWidget);
    expect(find.textContaining('暂无已完成的接水记录'), findsWidgets);
  });

  testWidgets('第一页失败可重试', (tester) async {
    final stats = _Stats(failPage: 0);
    await _pump(tester, stats);
    expect(find.text(ConsumptionStrings.loadFailedTitle), findsOneWidget);
    stats.failPage = null;
    await tester.tap(find.text(ConsumptionStrings.retry));
    await tester.pumpAndSettle();
    expect(find.text('客厅水表'), findsNWidgets(2));
  });

  testWidgets('字体 200% 不溢出', (tester) async {
    await _pump(tester, _Stats(), textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('展开支付明细显示金额与水量', (tester) async {
    final stats = _Stats();
    await _pump(tester, stats);
    expect(find.text('¥12.34'), findsWidgets);
    expect(find.textContaining('38.6 L'), findsWidgets);
    await tester.tap(find.text(ConsumptionStrings.detailsOpen).first);
    await tester.pumpAndSettle();
    expect(find.text(ConsumptionStrings.totalLabel), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Stats stats, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountRepositoryProvider.overrideWithValue(
          MemoryAccountRepository([
            AccountSummary(
              accountId: 'acct-1',
              maskedPhone: '138****8000',
              title: '默认账户',
              isCurrent: true,
              appLoginStatus: '有效',
              alipayLoginStatus: '未登录',
              deviceSummary: '暂无设备',
              hasAppToken: true,
              hasLegacyPointsToken: false,
            ),
          ]),
        ),
        statsRepositoryProvider.overrideWithValue(stats),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const ConsumptionPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Stats implements StatsRepository {
  _Stats({this.failPage, this.empty = false});

  int? failPage;
  final bool empty;
  final List<int> pages = [];

  @override
  Future<Result<String>> refreshRecentWaterBills() async =>
      const Ok<String>('已刷新');

  @override
  Future<Result<BillPage>> loadBills(String accountId, int page) async {
    pages.add(page);
    if (failPage == page) {
      return const Err<BillPage>(
        AppError(AppErrorCode.network, '网络不可用', 'NETWORK'),
      );
    }
    if (empty) {
      return Ok<BillPage>(
        BillPage(
          records: const <BillRecord>[],
          hasMore: false,
          message: '暂无已完成的接水记录',
        ),
      );
    }
    if (page == 0) {
      return Ok<BillPage>(
        BillPage(
          records: [_bill('bill-1', '客厅水表'), _bill('bill-2', '客厅水表')],
          hasMore: true,
          message: '已加载 1 页账单 · 仅显示接水消费',
        ),
      );
    }
    return Ok<BillPage>(
      BillPage(
        records: [_bill('bill-3', '厨房水表')],
        hasMore: false,
        message: '已加载全部可查询账单 · 仅显示接水消费',
      ),
    );
  }

  @override
  Future<Result<BillRecord>> loadBillPayment(
    String accountId,
    String billId,
  ) async => Ok<BillRecord>(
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

  static BillRecord _bill(String id, String title) => BillRecord(
    id: id,
    timeText: '12-03 10:00',
    title: title,
    paymentText: '',
    paymentLoaded: false,
    error: '',
    waterText: '',
    parts: const <PaymentPart>[],
  );
}
