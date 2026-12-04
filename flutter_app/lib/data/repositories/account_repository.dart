import 'package:dayu_zhishui/data/fake/fake_account_store.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 账户域 repository。
abstract class AccountRepository {
  Future<Result<List<AccountSummary>>> listAccounts();

  Future<Result<DashboardSummary>> dashboardSummary();

  Future<Result<void>> setCurrentAccount(String accountId);

  Future<Result<void>> checkLoginStatus(String accountId);

  Future<Result<void>> deleteAccount(String accountId);

  Future<Result<void>> copyTokenToClipboard(String accountId, bool app);

  /// 清除历史 1,5 积分凭据，保留 appToken。
  Future<Result<void>> clearLegacyPointsToken(String accountId);
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonAccountRepository implements AccountRepository {
  PigeonAccountRepository({AccountApi? api}) : _api = api ?? AccountApi();

  final AccountApi _api;

  @override
  Future<Result<List<AccountSummary>>> listAccounts() =>
      guard(() => _api.listAccounts());

  @override
  Future<Result<DashboardSummary>> dashboardSummary() =>
      guard(() => _api.dashboardSummary());

  @override
  Future<Result<void>> setCurrentAccount(String accountId) =>
      guardUnit(() => _api.setCurrentAccount(accountId));

  @override
  Future<Result<void>> checkLoginStatus(String accountId) =>
      guardUnit(() => _api.checkLoginStatus(accountId));

  @override
  Future<Result<void>> deleteAccount(String accountId) =>
      guardUnit(() => _api.deleteAccount(accountId));

  @override
  Future<Result<void>> copyTokenToClipboard(String accountId, bool app) =>
      guardUnit(() => _api.copyTokenToClipboard(accountId, app));

  @override
  Future<Result<void>> clearLegacyPointsToken(String accountId) =>
      guardUnit(() => _api.clearLegacyPointsToken(accountId));
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository(
    this.scenario, {
    this.accounts,
    this.dashboard,
    this.store,
  });

  final FakeScenario scenario;
  final List<AccountSummary>? accounts;
  final DashboardSummary? dashboard;

  /// debug 共享的内存账号状态；为空时保持无状态（契约测试用）。
  final FakeAccountStore? store;

  @override
  Future<Result<List<AccountSummary>>> listAccounts() => guard(
    () => resolveFake(
      scenario,
      data: () => store?.list() ?? accounts ?? fakeAccounts(),
      empty: () => const <AccountSummary>[],
    ),
  );

  @override
  Future<Result<DashboardSummary>> dashboardSummary() => guard(
    () => resolveFake(
      scenario,
      data: () => dashboard ?? fakeDashboard(),
      empty: () => dashboard ?? fakeDashboard(),
    ),
  );

  @override
  Future<Result<void>> setCurrentAccount(String accountId) => guardUnit(() {
    store?.setCurrent(accountId);
    return resolveFakeUnit(scenario);
  });

  @override
  Future<Result<void>> checkLoginStatus(String accountId) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> deleteAccount(String accountId) => guardUnit(() {
    store?.remove(accountId);
    return resolveFakeUnit(scenario);
  });

  @override
  Future<Result<void>> copyTokenToClipboard(String accountId, bool app) =>
      guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<void>> clearLegacyPointsToken(String accountId) => guardUnit(() {
    store?.clearLegacyPointsToken(accountId);
    return resolveFakeUnit(scenario);
  });
}
