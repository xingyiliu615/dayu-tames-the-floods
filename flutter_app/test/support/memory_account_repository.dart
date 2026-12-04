// 测试用有状态账号仓库：模拟原生 AccountStore 的当前账号/删除回退行为。
import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/result.dart';

const AppError networkError = AppError(
  AppErrorCode.network,
  '网络不可用',
  'NETWORK',
);

class MemoryAccountRepository implements AccountRepository {
  MemoryAccountRepository(List<AccountSummary> accounts)
    : _accounts = [...accounts];

  final List<AccountSummary> _accounts;
  bool failList = false;
  bool failSwitch = false;
  bool failDelete = false;
  bool failCheck = false;
  int listCalls = 0;
  int switchCalls = 0;
  int copyCalls = 0;
  int checkCalls = 0;
  bool? lastCopyApp;

  List<AccountSummary> get accountsForTest => [..._accounts];

  @override
  Future<Result<List<AccountSummary>>> listAccounts() async {
    listCalls++;
    if (failList) return const Err(networkError);
    return Ok<List<AccountSummary>>([..._accounts]);
  }

  @override
  Future<Result<DashboardSummary>> dashboardSummary() async =>
      Ok<DashboardSummary>(fakeDashboard());

  @override
  Future<Result<void>> setCurrentAccount(String accountId) async {
    if (failSwitch) return const Err<void>(networkError);
    switchCalls++;
    for (var index = 0; index < _accounts.length; index++) {
      _accounts[index] = _copy(
        _accounts[index],
        isCurrent: _accounts[index].accountId == accountId,
      );
    }
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> deleteAccount(String accountId) async {
    if (failDelete) return const Err<void>(networkError);
    final removedCurrent = _accounts.any(
      (a) => a.accountId == accountId && a.isCurrent,
    );
    _accounts.removeWhere((a) => a.accountId == accountId);
    if (removedCurrent && _accounts.isNotEmpty) {
      _accounts[0] = _copy(_accounts[0], isCurrent: true);
    }
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> checkLoginStatus(String accountId) async {
    checkCalls++;
    if (failCheck) return const Err<void>(networkError);
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> copyTokenToClipboard(String accountId, bool app) async {
    copyCalls++;
    lastCopyApp = app;
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> clearLegacyPointsToken(String accountId) async {
    for (var index = 0; index < _accounts.length; index++) {
      if (_accounts[index].accountId == accountId) {
        _accounts[index] = _copy(
          _accounts[index],
          hasLegacyPointsToken: false,
        );
      }
    }
    return const Ok<void>(null);
  }

  AccountSummary _copy(
    AccountSummary source, {
    bool? isCurrent,
    bool? hasLegacyPointsToken,
  }) => AccountSummary(
    accountId: source.accountId,
    maskedPhone: source.maskedPhone,
    title: source.title,
    isCurrent: isCurrent ?? source.isCurrent,
    appLoginStatus: source.appLoginStatus,
    alipayLoginStatus: source.alipayLoginStatus,
    deviceSummary: source.deviceSummary,
    hasAppToken: source.hasAppToken,
    hasLegacyPointsToken:
        hasLegacyPointsToken ?? source.hasLegacyPointsToken,
  );
}
