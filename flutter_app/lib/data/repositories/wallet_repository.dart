import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 钱包域 repository。
abstract class WalletRepository {
  Future<Result<List<WalletInfo>>> loadWallets();

  Future<Result<List<RechargeProductInfo>>> loadRechargeProducts(
    String endpointId,
  );

  Future<Result<int>> loadAvailableScore();

  Future<Result<ExchangeOptions>> loadExchangeOptions();

  Future<Result<ExchangeQuote>> exchangeQuote(
    int unitScore,
    int quantity,
    int availableScore,
  );

  Future<Result<ExchangeResult>> exchangeScore(String endpointId, int score);

  Future<Result<AlipayResultData>> startRecharge(
    String endpointId,
    String ownerId,
    String productId,
  );

  Future<Result<RechargeCheckResult>> checkRecharge(String orderId);
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonWalletRepository implements WalletRepository {
  PigeonWalletRepository({WalletApi? api}) : _api = api ?? WalletApi();

  final WalletApi _api;

  @override
  Future<Result<List<WalletInfo>>> loadWallets() =>
      guard(() => _api.loadWallets());

  @override
  Future<Result<List<RechargeProductInfo>>> loadRechargeProducts(
    String endpointId,
  ) => guard(() => _api.loadRechargeProducts(endpointId));

  @override
  Future<Result<int>> loadAvailableScore() =>
      guard(() => _api.loadAvailableScore());

  @override
  Future<Result<ExchangeOptions>> loadExchangeOptions() =>
      guard(() => _api.loadExchangeOptions());

  @override
  Future<Result<ExchangeQuote>> exchangeQuote(
    int unitScore,
    int quantity,
    int availableScore,
  ) => guard(() => _api.exchangeQuote(unitScore, quantity, availableScore));

  @override
  Future<Result<ExchangeResult>> exchangeScore(String endpointId, int score) =>
      guard(() => _api.exchangeScore(endpointId, score));

  @override
  Future<Result<AlipayResultData>> startRecharge(
    String endpointId,
    String ownerId,
    String productId,
  ) => guard(() => _api.startRecharge(endpointId, ownerId, productId));

  @override
  Future<Result<RechargeCheckResult>> checkRecharge(String orderId) =>
      guard(() => _api.checkRecharge(orderId));
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository(
    this.scenario, {
    this.wallets,
    this.products,
    this.availableScore,
    this.exchangeResult,
    this.alipayResult,
    this.exchangeOptions,
    this.exchangeQuoteResult,
    this.rechargeCheck,
  });

  final FakeScenario scenario;
  final List<WalletInfo>? wallets;
  final List<RechargeProductInfo>? products;
  final int? availableScore;
  final ExchangeResult? exchangeResult;
  final AlipayResultData? alipayResult;
  final ExchangeOptions? exchangeOptions;
  final ExchangeQuote? exchangeQuoteResult;
  final RechargeCheckResult? rechargeCheck;

  @override
  Future<Result<List<WalletInfo>>> loadWallets() => guard(
    () => resolveFake(
      scenario,
      data: () => wallets ?? fakeWallets(),
      empty: () => const <WalletInfo>[],
    ),
  );

  @override
  Future<Result<List<RechargeProductInfo>>> loadRechargeProducts(
    String endpointId,
  ) => guard(
    () => resolveFake(
      scenario,
      data: () => products ?? fakeRechargeProducts(),
      empty: () => const <RechargeProductInfo>[],
    ),
  );

  @override
  Future<Result<int>> loadAvailableScore() => guard(
    () => resolveFake(
      scenario,
      data: () => availableScore ?? fakeAvailableScore(),
      empty: () => availableScore ?? fakeAvailableScore(),
    ),
  );

  @override
  Future<Result<ExchangeOptions>> loadExchangeOptions() => guard(
    () => resolveFake(
      scenario,
      data: () => exchangeOptions ?? fakeExchangeOptions(),
      empty: () => exchangeOptions ?? fakeExchangeOptions(),
    ),
  );

  @override
  Future<Result<ExchangeQuote>> exchangeQuote(
    int unitScore,
    int quantity,
    int availableScore,
  ) => guard(
    () => resolveFake(
      scenario,
      data: () =>
          exchangeQuoteResult ??
          fakeExchangeQuote(unitScore: unitScore, quantity: quantity),
      empty: () =>
          exchangeQuoteResult ??
          fakeExchangeQuote(unitScore: unitScore, quantity: quantity),
    ),
  );

  @override
  Future<Result<ExchangeResult>> exchangeScore(String endpointId, int score) =>
      guard(
        () => resolveFake(
          scenario,
          data: () => exchangeResult ?? fakeExchangeResult(),
          empty: () => exchangeResult ?? fakeExchangeResult(),
        ),
      );

  @override
  Future<Result<AlipayResultData>> startRecharge(
    String endpointId,
    String ownerId,
    String productId,
  ) => guard(
    () => resolveFake(
      scenario,
      data: () => alipayResult ?? fakeAlipayResult(),
      empty: () => alipayResult ?? fakeAlipayResult(),
    ),
  );

  @override
  Future<Result<RechargeCheckResult>> checkRecharge(String orderId) => guard(
    () => resolveFake(
      scenario,
      data: () => rechargeCheck ?? fakeRechargeCheckResult(),
      empty: () => rechargeCheck ?? fakeRechargeCheckResult(),
    ),
  );
}
