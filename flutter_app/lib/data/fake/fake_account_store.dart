// debug/测试用内存账号状态：让 Fake 登录、切换、删除在界面上真实生效。
//
// 只保存脱敏手机号与不透明 accountId，不涉及 token；正式构建始终走原生 AccountStore。
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

class FakeAccountStore {
  FakeAccountStore([List<AccountSummary>? initial])
    : _accounts = [...(initial ?? fakeAccounts())];

  final List<AccountSummary> _accounts;
  int _sequence = 0;

  List<AccountSummary> list() => [..._accounts];

  void setCurrent(String accountId) {
    for (var index = 0; index < _accounts.length; index++) {
      _accounts[index] = _copy(
        _accounts[index],
        isCurrent: _accounts[index].accountId == accountId,
      );
    }
  }

  void remove(String accountId) {
    final removedCurrent = _accounts.any(
      (a) => a.accountId == accountId && a.isCurrent,
    );
    _accounts.removeWhere((a) => a.accountId == accountId);
    if (removedCurrent && _accounts.isNotEmpty) {
      _accounts[0] = _copy(_accounts[0], isCurrent: true);
    }
  }

  /// 登录成功：按脱敏手机号更新或新增账号，并设为当前账号。
  ///
  /// 通道与原生 `LoginApiImpl` 一致：app → 写 `appToken`；alipay → 写 1,5 `token`
  /// （积分验证），两条凭据互不覆盖。
  void applyLogin(String phone, LoginPlatformEnum platform) {
    final masked = _mask(phone);
    final isApp = platform == LoginPlatformEnum.app;
    final existing = _accounts.indexWhere((a) => a.maskedPhone == masked);
    if (existing >= 0) {
      for (var index = 0; index < _accounts.length; index++) {
        if (index == existing) {
          _accounts[index] = _copy(
            _accounts[index],
            isCurrent: true,
            appLoginStatus: isApp
                ? '有效'
                : _accounts[index].appLoginStatus,
            hasAppToken: isApp || _accounts[index].hasAppToken,
            hasPointsToken: isApp ? _accounts[index].hasPointsToken : true,
          );
        } else {
          _accounts[index] = _copy(_accounts[index], isCurrent: false);
        }
      }
      return;
    }
    for (var index = 0; index < _accounts.length; index++) {
      _accounts[index] = _copy(_accounts[index], isCurrent: false);
    }
    _accounts.add(
      AccountSummary(
        accountId: 'fake-${++_sequence}',
        maskedPhone: masked,
        title: '账号 ${_accounts.length + 1}',
        isCurrent: true,
        appLoginStatus: isApp ? '有效' : '未登录',
        // 历史 1,5 通道字段仍由 DTO 保留，界面不再展示（F1）。
        alipayLoginStatus: '未检测',
        deviceSummary: '暂无设备',
        hasAppToken: isApp,
        hasPointsToken: !isApp,
      ),
    );
  }

  static String _mask(String phone) => phone.length == 11
      ? '${phone.substring(0, 3)}****${phone.substring(7)}'
      : phone;

  static AccountSummary _copy(
    AccountSummary source, {
    bool? isCurrent,
    String? appLoginStatus,
    bool? hasAppToken,
    bool? hasPointsToken,
  }) => AccountSummary(
    accountId: source.accountId,
    maskedPhone: source.maskedPhone,
    title: source.title,
    isCurrent: isCurrent ?? source.isCurrent,
    appLoginStatus: appLoginStatus ?? source.appLoginStatus,
    alipayLoginStatus: source.alipayLoginStatus,
    deviceSummary: source.deviceSummary,
    hasAppToken: hasAppToken ?? source.hasAppToken,
    hasPointsToken: hasPointsToken ?? source.hasPointsToken,
  );
}
