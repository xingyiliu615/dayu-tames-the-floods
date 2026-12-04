import 'package:dayu_zhishui/data/fake/fake_account_store.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 登录域 repository。
abstract class LoginRepository {
  Future<Result<Captcha>> loadCaptcha(String phone);

  Future<Result<void>> sendSms(
    String phone,
    String graphCode,
    String captchaKey,
    LoginPlatformEnum platform,
  );

  Future<Result<LoginResult>> login(
    String phone,
    String smsCode,
    LoginPlatformEnum platform,
  );

  Future<Result<TokenInspection>> inspectToken(
    String token,
    String expectedPhone,
  );
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonLoginRepository implements LoginRepository {
  PigeonLoginRepository({LoginApi? api}) : _api = api ?? LoginApi();

  final LoginApi _api;

  @override
  Future<Result<Captcha>> loadCaptcha(String phone) =>
      guard(() => _api.loadCaptcha(phone));

  @override
  Future<Result<void>> sendSms(
    String phone,
    String graphCode,
    String captchaKey,
    LoginPlatformEnum platform,
  ) => guardUnit(
    () => _api.sendSms(phone, graphCode, captchaKey, platform),
  );

  @override
  Future<Result<LoginResult>> login(
    String phone,
    String smsCode,
    LoginPlatformEnum platform,
  ) => guard(() => _api.login(phone, smsCode, platform));

  @override
  Future<Result<TokenInspection>> inspectToken(
    String token,
    String expectedPhone,
  ) => guard(() => _api.inspectToken(token, expectedPhone));
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeLoginRepository implements LoginRepository {
  FakeLoginRepository(
    this.scenario, {
    this.captcha,
    this.loginResult,
    this.tokenInspection,
    this.store,
  });

  final FakeScenario scenario;
  final Captcha? captcha;
  final LoginResult? loginResult;
  final TokenInspection? tokenInspection;

  /// debug 共享的内存账号状态：登录成功后让账号列表出现新账号。
  final FakeAccountStore? store;

  @override
  Future<Result<Captcha>> loadCaptcha(String phone) => guard(
    () => resolveFake(
      scenario,
      data: () => captcha ?? fakeCaptcha(),
      empty: fakeCaptchaEmpty,
    ),
  );

  @override
  Future<Result<void>> sendSms(
    String phone,
    String graphCode,
    String captchaKey,
    LoginPlatformEnum platform,
  ) => guardUnit(() => resolveFakeUnit(scenario));

  @override
  Future<Result<LoginResult>> login(
    String phone,
    String smsCode,
    LoginPlatformEnum platform,
  ) => guard(
    () => resolveFake(
      scenario,
      data: () {
        store?.applyLogin(phone, platform);
        return loginResult ?? fakeLoginResult();
      },
      empty: () => loginResult ?? fakeLoginResult(),
    ),
  );

  @override
  Future<Result<TokenInspection>> inspectToken(
    String token,
    String expectedPhone,
  ) => guard(
    () => resolveFake(
      scenario,
      data: () => tokenInspection ?? fakeTokenInspection(),
      empty: () => tokenInspection ?? fakeTokenInspection(),
    ),
  );
}
