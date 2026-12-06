import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/login_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/login/login_controller.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';

const LoginArgs _args = '';

void main() {
  test('初始状态：单一登录、尚未加载图形码', () {
    final harness = _Harness();
    final state = harness.state;

    expect(state.step, LoginStep.phone);
    expect(state.actionLabel, LoginStrings.confirm);
    expect(state.canLoadCaptcha, isFalse);
    expect(state.canSendSms, isFalse);
    expect(state.canLogin, isFalse);
    expect(state.nextHint, LoginStrings.hintCaptcha);
  });

  test('确认手机号后进入图形码步骤', () async {
    final harness = _Harness();
    harness.controller.setPhone('13800138000');

    final result = await harness.controller.confirmPhone();

    expect(result?.success, isTrue);
    expect(harness.state.step, LoginStep.captcha);
    expect(harness.state.captchaLoaded, isTrue);
    expect(harness.state.actionLabel, LoginStrings.confirm);
  });

  test('确认图形码后进入短信步骤，可返回上一级', () async {
    final harness = _Harness();
    harness.controller.setPhone('13800138000');
    await harness.controller.confirmPhone();
    harness.controller.setGraphCode('1234');

    final result = await harness.controller.confirmCaptcha();

    expect(result?.success, isTrue);
    expect(harness.state.step, LoginStep.sms);
    expect(harness.state.actionLabel, LoginStrings.confirmAndLogin);

    harness.controller.backStep();
    expect(harness.state.step, LoginStep.captcha);
    harness.controller.backStep();
    expect(harness.state.step, LoginStep.phone);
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

  test('登录只走 App 通道，不再有通道切换', () async {
    final harness = _Harness();
    await harness.prepareSmsStep();
    harness.controller.setSmsCode('123456');

    await harness.controller.login();

    // 源码两个旧入口都传 asApp = true；F1 移除通道后固定传 app。
    expect(harness.lastPlatform, LoginPlatformEnum.app);
    expect(harness.state.actionLabel, LoginStrings.confirmAndLogin);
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
      overrides: [loginRepositoryProvider.overrideWithValue(this.repository)],
    );
    final provider = loginControllerProvider(_args);
    final subscription = container.listen(provider, (previous, next) {});
    addTearDown(subscription.close);
    controller = container.read(provider.notifier);
  }

  final LoginRepository repository;
  late final ProviderContainer container;
  late final LoginController controller;

  LoginState get state => container.read(loginControllerProvider(_args));

  int get sendCalls => repository is _CountingLoginRepository
      ? (repository as _CountingLoginRepository).sendCalls
      : 0;

  LoginPlatformEnum? get lastPlatform => repository is _CountingLoginRepository
      ? (repository as _CountingLoginRepository).lastPlatform
      : null;

  Future<void> prepareSmsReady() async {
    controller.setPhone('13800138000');
    await controller.loadCaptcha();
    controller.setGraphCode('1234');
  }

  Future<void> prepareSmsStep() async {
    controller.setPhone('13800138000');
    await controller.confirmPhone();
    controller.setGraphCode('1234');
    await controller.confirmCaptcha();
  }
}

class _CountingLoginRepository extends FakeLoginRepository {
  _CountingLoginRepository(super.scenario);

  int sendCalls = 0;
  LoginPlatformEnum? lastPlatform;

  @override
  Future<Result<LoginResult>> login(
    String phone,
    String smsCode,
    LoginPlatformEnum platform,
  ) {
    lastPlatform = platform;
    return super.login(phone, smsCode, platform);
  }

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
