import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/data/fake/fake_account_store.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';

void main() {
  test('登录新手机号会新增脱敏账号并设为当前（单一登录，无积分通道状态）', () {
    final store = FakeAccountStore();
    expect(store.list().length, 2);

    // F1：即使旧入口传 alipay，也只产生 App 凭据。
    store.applyLogin('13712345678', LoginPlatformEnum.alipay);

    final accounts = store.list();
    expect(accounts.length, 3);
    final added = accounts.last;
    expect(added.maskedPhone, '137****5678');
    expect(added.isCurrent, isTrue);
    expect(added.appLoginStatus, '有效');
    expect(added.hasAppToken, isTrue);
    expect(accounts.where((a) => a.isCurrent).length, 1);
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
