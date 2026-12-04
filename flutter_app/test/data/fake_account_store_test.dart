import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/fake/fake_account_store.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

void main() {
  test('积分验证写入积分凭据，不覆盖用水凭据', () {
    final store = FakeAccountStore();
    expect(store.list().length, 2);

    // 旧版「积分登录」= alipay 通道：1,5 凭据只写 token，不产生 appToken。
    store.applyLogin('13712345678', LoginPlatformEnum.alipay);

    final accounts = store.list();
    expect(accounts.length, 3);
    final added = accounts.last;
    expect(added.maskedPhone, '137****5678');
    expect(added.isCurrent, isTrue);
    expect(added.hasPointsToken, isTrue);
    expect(added.hasAppToken, isFalse);
    expect(added.appLoginStatus, '未登录');
    expect(accounts.where((a) => a.isCurrent).length, 1);

    // 同一账号再做用水登录：两份凭据并存。
    store.applyLogin('13712345678', LoginPlatformEnum.app);
    final both = store.list().last;
    expect(both.hasAppToken, isTrue);
    expect(both.hasPointsToken, isTrue);
    expect(both.appLoginStatus, '有效');
  });

  test('已存在手机号登录只更新状态与当前账号', () {
    final store = FakeAccountStore();
    final current = store.list().first;

    store.applyLogin('13800138000', LoginPlatformEnum.app);

    final accounts = store.list();
    expect(accounts.length, 2);
    final updated = accounts.firstWhere(
      (a) => a.accountId == current.accountId,
    );
    expect(updated.isCurrent, isTrue);
    expect(updated.appLoginStatus, '有效');
    expect(updated.hasAppToken, isTrue);
    // 用水登录不清除已有积分凭据。
    expect(updated.hasPointsToken, isTrue);
  });

  test('切换与删除当前账号会回退到剩余账号', () {
    final store = FakeAccountStore();
    final accounts = store.list();

    store.setCurrent(accounts[1].accountId);
    expect(
      store.list().firstWhere((a) => a.isCurrent).accountId,
      accounts[1].accountId,
    );

    store.remove(accounts[1].accountId);
    final remaining = store.list();
    expect(remaining.length, 1);
    expect(remaining.single.isCurrent, isTrue);
  });
}
