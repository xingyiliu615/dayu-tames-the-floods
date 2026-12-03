import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/pending_recharge_store.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/score_repository.dart';
import 'package:water_widget/data/repositories/wallet_repository.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/quota/quota_page.dart';
import 'package:water_widget/l10n/strings_quota.dart';
import 'package:water_widget/theme/app_theme.dart';

import '../../support/memory_account_repository.dart';

Future<void> _tapScoreSegment(WidgetTester tester) async {
  final rect = tester.getRect(find.byType(M3EButtonGroup));
  await tester.tapAt(Offset(rect.left + rect.width * 0.75, rect.center.dy));
}

void main() {
  testWidgets('钱包段显示余额与充值档位', (tester) async {
    await _pump(tester);
    expect(find.text('家庭钱包'), findsOneWidget);
    expect(find.textContaining('余额'), findsWidgets);
    expect(find.text('10 元充值'), findsOneWidget);
  });

  testWidgets('充值确认 → 待核对 → 查询成功', (tester) async {
    final wallet = _Wallet();
    await _pump(tester, wallet: wallet);
    await tester.tap(find.text('10 元充值'));
    await tester.pumpAndSettle();
    final rechargeButton = find.widgetWithText(FilledButton, '充值  ¥10.00');
    expect(rechargeButton, findsOneWidget);
    await tester.tap(rechargeButton);
    await tester.pumpAndSettle();
    expect(find.text(QuotaStrings.rechargeConfirmTitle), findsOneWidget);
    await tester.tap(find.text(QuotaStrings.rechargeConfirmAction));
    await tester.pumpAndSettle();
    expect(find.text(QuotaStrings.rechargeCheck), findsOneWidget);
    expect(wallet.rechargeCalls, 1);
    wallet.check = fakeRechargeCheckResult();
    await tester.tap(find.text(QuotaStrings.rechargeCheck));
    await tester.pumpAndSettle();
    expect(find.text('充值订单已付款'), findsWidgets);
    expect(find.text(QuotaStrings.rechargeCheck), findsNothing);
  });

  testWidgets('取消支付后不保留待核对订单', (tester) async {
    final wallet = _Wallet(alipay: fakeAlipayCancelled());
    await _pump(tester, wallet: wallet);
    await tester.tap(find.text('10 元充值'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '充值  ¥10.00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(QuotaStrings.rechargeConfirmAction));
    await tester.pumpAndSettle();
    expect(find.text(QuotaStrings.rechargeCheck), findsNothing);
    expect(find.text('已取消支付'), findsWidgets);
  });

  testWidgets('字体 200% 不溢出', (tester) async {
    await _pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await _tapScoreSegment(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('未完成用水登录时显示「前往账户管理」并可跳转', (tester) async {
    var opened = false;
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // 当前账号没有用水凭据 → 钱包段显示缺少用水登录。
          accountRepositoryProvider.overrideWithValue(
            MemoryAccountRepository([
              AccountSummary(
                accountId: 'acct-1',
                maskedPhone: '138****8000',
                title: '默认账户',
                isCurrent: true,
                appLoginStatus: '未登录',
                alipayLoginStatus: '未登录',
                deviceSummary: '无设备',
                hasAppToken: false,
              ),
            ]),
          ),
          walletRepositoryProvider.overrideWithValue(_Wallet()),
          scoreRepositoryProvider.overrideWithValue(
            FakeScoreRepository(FakeScenario.data),
          ),
          pendingRechargeStoreProvider.overrideWithValue(_PendingStore()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: QuotaPage(onOpenAccounts: () => opened = true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(QuotaStrings.missingTokenAction), findsOneWidget);
    await tester.tap(find.text(QuotaStrings.missingTokenAction));
    await tester.pumpAndSettle();

    expect(opened, isTrue);
  });

  testWidgets('积分段显示多账号概览并可打开兑换对话框', (tester) async {
    final wallet = _Wallet();
    await _pump(tester, wallet: wallet);
    await _tapScoreSegment(tester);
    await tester.pumpAndSettle();
    expect(find.text(QuotaStrings.scoreOverview), findsOneWidget);
    expect(find.text('默认账户'), findsOneWidget);
    expect(find.text(QuotaStrings.exchangeTitle), findsOneWidget);
    await tester.tap(find.textContaining('100 积分兑'));
    await tester.pumpAndSettle();
    expect(find.text(QuotaStrings.exchangeDialogTitle), findsOneWidget);
    await tester.tap(find.text(QuotaStrings.exchangeConfirm));
    await tester.pumpAndSettle();
    expect(wallet.exchangeCalls, 1);
    expect(wallet.lastExchangeScore, 100);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  _Wallet? wallet,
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
          MemoryAccountRepository(fakeAccounts()),
        ),
        walletRepositoryProvider.overrideWithValue(wallet ?? _Wallet()),
        scoreRepositoryProvider.overrideWithValue(
          FakeScoreRepository(FakeScenario.data),
        ),
        pendingRechargeStoreProvider.overrideWithValue(_PendingStore()),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: const QuotaPage()),
    ),
  );
  await tester.pumpAndSettle();
}

class _PendingStore extends PendingRechargeStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String accountId) async => values[accountId];

  @override
  Future<void> write(String accountId, String orderId) async {
    values[accountId] = orderId;
  }

  @override
  Future<void> clear(String accountId) async {
    values.remove(accountId);
  }
}

class _Wallet implements WalletRepository {
  _Wallet({AlipayResultData? alipay})
    : alipay = alipay ?? fakeAlipayProcessing();

  AlipayResultData alipay;
  RechargeCheckResult check = fakeRechargeCheckResult();
  int rechargeCalls = 0;
  int exchangeCalls = 0;
  int lastExchangeScore = 0;

  @override
  Future<Result<List<WalletInfo>>> loadWallets() async =>
      Ok<List<WalletInfo>>(fakeWallets());

  @override
  Future<Result<List<RechargeProductInfo>>> loadRechargeProducts(
    String endpointId,
  ) async => Ok<List<RechargeProductInfo>>(fakeRechargeProducts());

  @override
  Future<Result<int>> loadAvailableScore() async => const Ok<int>(1234);

  @override
  Future<Result<ExchangeOptions>> loadExchangeOptions() async =>
      Ok<ExchangeOptions>(fakeExchangeOptions());

  @override
  Future<Result<ExchangeQuote>> exchangeQuote(
    int unitScore,
    int quantity,
    int availableScore,
  ) async => Ok<ExchangeQuote>(
    fakeExchangeQuote(unitScore: unitScore, quantity: quantity),
  );

  @override
  Future<Result<ExchangeResult>> exchangeScore(
    String endpointId,
    int score,
  ) async {
    exchangeCalls++;
    lastExchangeScore = score;
    return Ok<ExchangeResult>(fakeExchangeResult());
  }

  @override
  Future<Result<AlipayResultData>> startRecharge(
    String endpointId,
    String ownerId,
    String productId,
  ) async {
    rechargeCalls++;
    return Ok<AlipayResultData>(alipay);
  }

  @override
  Future<Result<RechargeCheckResult>> checkRecharge(String orderId) async =>
      Ok<RechargeCheckResult>(check);
}
