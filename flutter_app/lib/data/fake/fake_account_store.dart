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
  /// F1：单一登录——无论调用方传哪个通道枚举，都只产生一份 App 凭据（与原生
  /// `LoginApiImpl` 一致：两个旧入口都写 `appToken`），因此状态直接为「有效」。
  void applyLogin(String phone, LoginPlatformEnum platform) {
    final masked = _mask(phone);
    final existing = _accounts.indexWhere((a) => a.maskedPhone == masked);
    if (existing >= 0) {
      for (var index = 0; index < _accounts.length; index++) {
        _accounts[index] = _copy(
          _accounts[index],
          isCurrent: index == existing,
          appLoginStatus: index == existing
              ? '有效'
              : _accounts[index].appLoginStatus,
          hasAppToken: index == existing || _accounts[index].hasAppToken,
        );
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
        appLoginStatus: '有效',
        // 历史 1,5 通道字段仍由 DTO 保留，界面不再展示（F1）。
        alipayLoginStatus: '未检测',
        deviceSummary: '暂无设备',
        hasAppToken: true,
        hasLegacyPointsToken: false,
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
    bool? hasLegacyPointsToken,
  }) => AccountSummary(
    accountId: source.accountId,
    maskedPhone: source.maskedPhone,
    title: source.title,
    isCurrent: isCurrent ?? source.isCurrent,
    appLoginStatus: appLoginStatus ?? source.appLoginStatus,
    alipayLoginStatus: source.alipayLoginStatus,
    deviceSummary: source.deviceSummary,
    hasAppToken: hasAppToken ?? source.hasAppToken,
    hasLegacyPointsToken:
        hasLegacyPointsToken ?? source.hasLegacyPointsToken,
  );

  void clearLegacyPointsToken(String accountId) {
    for (var index = 0; index < _accounts.length; index++) {
      if (_accounts[index].accountId == accountId) {
        _accounts[index] = _copy(
          _accounts[index],
          hasLegacyPointsToken: false,
        );
      }
    }
  }
}
