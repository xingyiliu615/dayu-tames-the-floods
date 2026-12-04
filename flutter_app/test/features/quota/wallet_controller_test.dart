import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/pending_recharge_store.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/wallet_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/quota/wallet_controller.dart';
import 'package:dayu_zhishui/features/quota/wallet_state.dart';

import '../../support/memory_account_repository.dart';

void main() {
  group('钱包加载', () {
    test('加载钱包、产品与兑换档位并默认选中第一个钱包', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      final state = env.controller.state;
      expect(state.status, WalletStatus.data);
      expect(state.wallets.length, 2);
      expect(state.selectedWallet?.endpointId, 'ep-1');
      expect(state.products.length, 2);
      expect(state.exchange?.availableScore, 1234);
    });

    test('切换钱包重新加载对应充值产品', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.selectWallet(env.wallet.wallets[1]);
      expect(env.controller.state.selectedWallet?.endpointId, 'ep-2');
      expect(env.wallet.productCalls, 2);
      expect(env.controller.state.products.length, 2);
    });

    test('缺用水登录时进入空态且不请求钱包', () async {
      final env = _WalletEnv(accounts: [_accountWithoutToken()]);
      addTearDown(env.dispose);
      await env.controller.load();
      expect(env.controller.state.status, WalletStatus.empty);
      expect(env.controller.state.missingAppToken, isTrue);
      expect(env.wallet.walletCalls, 0);
    });

    test('钱包加载失败可重试', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      env.wallet.walletError = const AppError(
        AppErrorCode.network,
        '网络不可用',
        'NETWORK',
      );
      await env.controller.load();
      expect(env.controller.state.status, WalletStatus.error);
      env.wallet.walletError = null;
      await env.controller.load();
      expect(env.controller.state.status, WalletStatus.data);
    });
  });

  group('充值状态机', () {
    test('支付成功：success + 刷新余额 + 清除待核对订单', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.startRecharge(env.wallet.products.first);
      final state = env.controller.state;
      expect(state.rechargeStage, RechargeStage.success);
      expect(state.notice, '充值订单已付款');
      expect(state.pendingOrderId, isEmpty);
      expect(env.store.values, isEmpty);
      expect(env.wallet.walletCalls, greaterThan(1));
    });

    test('用户取消：cancelled 且不保留待核对订单', () async {
      final env = _WalletEnv(alipay: fakeAlipayCancelled());
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.startRecharge(env.wallet.products.first);
      final state = env.controller.state;
      expect(state.rechargeStage, RechargeStage.cancelled);
      expect(state.rechargeIsError, isFalse);
      expect(state.pendingOrderId, isEmpty);
    });

    test('支付失败：failed + 可重试提示', () async {
      final env = _WalletEnv(alipay: fakeAlipayFailed());
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.startRecharge(env.wallet.products.first);
      expect(env.controller.state.rechargeStage, RechargeStage.failed);
      expect(env.controller.state.rechargeIsError, isTrue);
    });

    test('支付成功但核对未确认：pendingCheck + 订单号写入本地', () async {
      final env = _WalletEnv(alipay: fakeAlipayProcessing());
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.startRecharge(env.wallet.products.first);
      final state = env.controller.state;
      expect(state.rechargeStage, RechargeStage.pendingCheck);
      expect(state.pendingOrderId, 'order-1');
      expect(env.store.values['acct-1'], 'order-1');
    });

    test('手动查询待核对订单：paid 后清除并刷新', () async {
      final env = _WalletEnv(alipay: fakeAlipayProcessing());
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.startRecharge(env.wallet.products.first);
      await env.controller.checkPendingOrder();
      final state = env.controller.state;
      expect(state.rechargeStage, RechargeStage.success);
      expect(state.pendingOrderId, isEmpty);
      expect(env.store.values, isEmpty);
    });

    test('查询订单失败：保留 pendingCheck 与订单号', () async {
      final env = _WalletEnv(alipay: fakeAlipayProcessing());
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.startRecharge(env.wallet.products.first);
      env.wallet.checkError = const AppError(
        AppErrorCode.network,
        '查询充值订单失败',
        'NETWORK',
      );
      await env.controller.checkPendingOrder();
      final state = env.controller.state;
      expect(state.rechargeStage, RechargeStage.pendingCheck);
      expect(state.pendingOrderId, 'order-1');
      expect(state.rechargeIsError, isTrue);
    });

    test('处理中订单查询为未确认时继续保留订单', () async {
      final env = _WalletEnv(alipay: fakeAlipayProcessing());
      addTearDown(env.dispose);
      await env.controller.load();
      await env.controller.startRecharge(env.wallet.products.first);
      env.wallet.check = fakeRechargeCheckResult(
        status: RechargeStatusEnum.pending,
      );
      await env.controller.checkPendingOrder();
      expect(env.controller.state.rechargeStage, RechargeStage.pendingCheck);
      expect(env.controller.state.pendingOrderId, 'order-1');
    });

    test('进入页面时恢复本地待核对订单', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      env.store.values['acct-1'] = 'order-9';
      await env.controller.load();
      await Future<void>.delayed(Duration.zero);
      expect(env.controller.state.pendingOrderId, 'order-9');
    });
  });

  group('积分兑换', () {
    test('报价返回核心计算合计', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      final quote = await env.controller.quote(100, 3);
      expect(quote?.valid, isTrue);
      expect(quote?.totalScore, 300);
    });

    test('兑换成功返回原生文案并刷新钱包', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      await env.controller.load();
      final result = await env.controller.exchange(
        unitScore: 100,
        quantity: 1,
        totalScore: 100,
      );
      expect(result.isError, isFalse);
      expect(result.message, '兑换成功');
      expect(env.wallet.exchangeCalls, 1);
      expect(env.wallet.lastExchangeScore, 100);
    });

    test('没有选中钱包时拒绝兑换并提示', () async {
      final env = _WalletEnv();
      addTearDown(env.dispose);
      final result = await env.controller.exchange(
        unitScore: 100,
        quantity: 1,
        totalScore: 100,
      );
      expect(result.isError, isTrue);
      expect(result.message, contains('钱包'));
    });
  });
}

AccountSummary _accountWithoutToken() => AccountSummary(
  accountId: 'acct-1',
  maskedPhone: '138****8000',
  title: '默认账户',
  isCurrent: true,
  appLoginStatus: '未登录',
  alipayLoginStatus: '未登录',
  deviceSummary: '暂无设备',
  hasAppToken: false,
  hasLegacyPointsToken: false,
);

class _MemoryPendingStore extends PendingRechargeStore {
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

class _WalletEnv {
  _WalletEnv({List<AccountSummary>? accounts, AlipayResultData? alipay})
    : wallet = _ScriptedWallet(alipay: alipay) {
    container = ProviderContainer(
      overrides: [
        accountRepositoryProvider.overrideWithValue(
          MemoryAccountRepository(accounts ?? fakeAccounts()),
        ),
        walletRepositoryProvider.overrideWithValue(wallet),
        pendingRechargeStoreProvider.overrideWithValue(store),
      ],
    );
    sub = container.listen(walletControllerProvider, (_, _) {});
    controller = container.read(walletControllerProvider.notifier);
  }

  final _ScriptedWallet wallet;
  final _MemoryPendingStore store = _MemoryPendingStore();
  late final ProviderContainer container;
  late final ProviderSubscription<WalletState> sub;
  late final WalletController controller;

  void dispose() {
    sub.close();
    container.dispose();
  }
}

class _ScriptedWallet implements WalletRepository {
  _ScriptedWallet({AlipayResultData? alipay})
    : alipay = alipay ?? fakeAlipayResult();

  final List<WalletInfo> wallets = [...fakeWallets()];
  final List<RechargeProductInfo> products = [...fakeRechargeProducts()];
  AlipayResultData alipay;
  RechargeCheckResult check = fakeRechargeCheckResult();
  AppError? walletError;
  AppError? checkError;
  int walletCalls = 0;
  int productCalls = 0;
  int exchangeCalls = 0;
  int lastExchangeScore = 0;

  @override
  Future<Result<List<WalletInfo>>> loadWallets() async {
    walletCalls++;
    if (walletError != null) return Err<List<WalletInfo>>(walletError!);
    return Ok<List<WalletInfo>>([...wallets]);
  }

  @override
  Future<Result<List<RechargeProductInfo>>> loadRechargeProducts(
    String endpointId,
  ) async {
    productCalls++;
    return Ok<List<RechargeProductInfo>>([...products]);
  }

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
  ) async => Ok<AlipayResultData>(alipay);

  @override
  Future<Result<RechargeCheckResult>> checkRecharge(String orderId) async {
    if (checkError != null) {
      return Err<RechargeCheckResult>(checkError!);
    }
    return Ok<RechargeCheckResult>(check);
  }
}
