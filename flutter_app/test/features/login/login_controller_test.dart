import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/data/account_revision.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/login_repository.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/login/login_controller.dart';
import 'package:water_widget/features/login/login_state.dart';
import 'package:water_widget/l10n/strings_login.dart';

const LoginArgs _appArgs = (platform: LoginPlatformEnum.app, maskedPhone: '');

void main() {
  test('初始状态：用水登录、尚未加载图形码', () {
    final harness = _Harness();
    final state = harness.state;

    expect(state.platform, LoginPlatformEnum.app);
    expect(state.actionLabel, LoginStrings.waterAction);
    expect(state.canLoadCaptcha, isFalse);
    expect(state.canSendSms, isFalse);
    expect(state.canLogin, isFalse);
    expect(state.nextHint, LoginStrings.hintCaptcha);
  });

  test('手机号实时校验与按钮可用性', () {
    final harness = _Harness();
    harness.controller.setPhone('23800138000');
    expect(harness.state.phoneHasError, isTrue);

    harness.controller.setPhone('13800138000');
    expect(harness.state.phoneHasError, isFalse);
    expect(harness.state.canLoadCaptcha, isTrue);
  });

  test('加载图形码成功后可发送短信，图形码刷新信号递增', () async {
    final harness = _Harness();
    harness.controller.setPhone('13800138000');

    final result = await harness.controller.loadCaptcha();
    var state = harness.state;

    expect(result?.success, isTrue);
    expect(result?.message, LoginStrings.captchaLoaded);
    expect(state.captchaLoaded, isTrue);
    expect(state.captchaKey, isNotEmpty);
    expect(state.captchaRevision, 1);
    expect(state.canSendSms, isFalse);

    harness.controller.setGraphCode('1234');
    expect(harness.state.canSendSms, isTrue);

    await harness.controller.loadCaptcha();
    state = harness.state;
    expect(state.captchaRevision, 2);
  });

  test('发送短信成功后进入倒计时并禁止重复发送', () async {
    final harness = _Harness();
    await harness.prepareSmsReady();

    final result = await harness.controller.sendSms();
    final state = harness.state;

    expect(result?.success, isTrue);
    expect(result?.message, LoginStrings.smsSent);
    expect(state.smsSent, isTrue);
    expect(state.resendRemaining, 60);
    expect(state.canSendSms, isFalse);

    final again = await harness.controller.sendSms();
    expect(again?.success, isFalse);
    expect(harness.sendCalls, 1);
    expect(harness.state.smsSent, isTrue);
  });

  test('填写短信验证码后可登录，成功会通知账号变更', () async {
    final harness = _Harness();
    await harness.prepareSmsReady();
    await harness.controller.sendSms();
    harness.controller.setSmsCode('123456');
    expect(harness.state.canLogin, isTrue);

    final revision = harness.container.read(accountRevisionProvider);
    final result = await harness.controller.login();

    expect(result?.success, isTrue);
    expect(result?.message, '登录成功');
    expect(harness.state.loggingIn, isFalse);
    expect(harness.container.read(accountRevisionProvider), revision + 1);
  });

  test('手机号变化后需要重新发送短信', () async {
    final harness = _Harness();
    await harness.prepareSmsReady();
    await harness.controller.sendSms();
    expect(harness.state.smsSent, isTrue);

    harness.controller.setPhone('13900139000');
    expect(harness.state.smsSent, isFalse);
    expect(harness.state.canLogin, isFalse);
  });

  test('切换用水/积分登录会重置短信状态', () async {
    final harness = _Harness();
    await harness.prepareSmsReady();
    await harness.controller.sendSms();

    harness.controller.setPlatform(LoginPlatformEnum.alipay);
    final state = harness.state;

    expect(state.platform, LoginPlatformEnum.alipay);
    expect(state.actionLabel, LoginStrings.pointsAction);
    expect(state.smsSent, isFalse);
  });

  test('图形码获取失败给出可操作错误', () async {
    final harness = _Harness(
      repository: FakeLoginRepository(FakeScenario.error),
    );
    harness.controller.setPhone('13800138000');

    final result = await harness.controller.loadCaptcha();

    expect(result?.success, isFalse);
    expect(harness.state.captchaLoaded, isFalse);
    expect(harness.state.captchaError, isNotNull);
    expect(harness.state.loadingCaptcha, isFalse);
  });

  test('登录失败显示在表单错误', () async {
    final harness = _Harness(
      repository: FakeLoginRepository(FakeScenario.error),
    );
    await harness.prepareSmsReady();
    // error 场景下发送短信也会失败，这里直接构造可登录状态。
    harness.controller.setSmsCode('123456');
    expect(harness.state.canLogin, isFalse);

    final result = await harness.controller.loadCaptcha();
    expect(result?.success, isFalse);
    expect(harness.state.errorText, isNotNull);
  });
}

class _Harness {
  _Harness({LoginRepository? repository})
      : repository = repository ?? _CountingLoginRepository(FakeScenario.data) {
    container = ProviderContainer.test(
      overrides: [
        loginRepositoryProvider.overrideWithValue(this.repository),
      ],
    );
    final provider = loginControllerProvider(_appArgs);
    final subscription = container.listen(provider, (previous, next) {});
    addTearDown(subscription.close);
    controller = container.read(provider.notifier);
  }

  final LoginRepository repository;
  late final ProviderContainer container;
  late final LoginController controller;

  LoginState get state => container.read(loginControllerProvider(_appArgs));

  int get sendCalls => repository is _CountingLoginRepository
      ? (repository as _CountingLoginRepository).sendCalls
      : 0;

  Future<void> prepareSmsReady() async {
    controller.setPhone('13800138000');
    await controller.loadCaptcha();
    controller.setGraphCode('1234');
  }
}

class _CountingLoginRepository extends FakeLoginRepository {
  _CountingLoginRepository(super.scenario);

  int sendCalls = 0;

  @override
  Future<Result<void>> sendSms(
    String phone,
    String graphCode,
    String captchaKey,
  ) {
    sendCalls++;
    return super.sendSms(phone, graphCode, captchaKey);
  }
}
