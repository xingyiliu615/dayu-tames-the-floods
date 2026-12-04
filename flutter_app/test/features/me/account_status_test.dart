// 登录状态映射：只有服务端明确要求重新验证才算「已失效」；检查请求失败单独显示「检测失败」。
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/me/widgets/account_status.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';

AccountSummary _account({bool hasAppToken = true, String status = '未检测'}) =>
    AccountSummary(
      accountId: 'acct-1',
      maskedPhone: '138****8000',
      title: '默认账户',
      isCurrent: true,
      appLoginStatus: status,
      alipayLoginStatus: '未登录',
      deviceSummary: '暂无设备',
      hasAppToken: hasAppToken,
      hasLegacyPointsToken: false,
    );

void main() {
  test('有凭据且校验通过显示「有效」', () {
    final account = _account(status: '有效');
    expect(accountLoginState(account), AccountLoginState.valid);
    expect(accountLoginLabel(AccountLoginState.valid), MeStrings.accountLoginValid);
  });

  test('只有服务端要求重新验证才显示「已失效」', () {
    final account = _account(status: '需重新验证');
    expect(accountLoginState(account), AccountLoginState.expired);
    expect(accountLoginLabel(AccountLoginState.expired), MeStrings.accountLoginExpired);
  });

  test('检查请求失败显示「检测失败」，不伪装成已失效', () {
    final account = _account(status: '检测失败，请重试');
    expect(accountLoginState(account), AccountLoginState.checkFailed);
    expect(
      accountLoginLabel(AccountLoginState.checkFailed),
      MeStrings.accountLoginCheckFailed,
    );
    expect(MeStrings.accountLoginCheckFailed, isNot(MeStrings.accountLoginExpired));
  });

  test('无凭据显示「未登录」，未检查显示「未检测」', () {
    expect(
      accountLoginState(_account(hasAppToken: false, status: '未登录')),
      AccountLoginState.notLoggedIn,
    );
    expect(accountLoginState(_account(status: '未检测')), AccountLoginState.unchecked);
    expect(
      accountLoginLabel(AccountLoginState.unchecked),
      MeStrings.accountLoginUnchecked,
    );
  });
}
