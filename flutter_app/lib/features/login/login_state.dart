// 登录页视图状态（短信 + 图形验证码）。
//
// 按钮可用性沿用原 ui/LoginUiState.kt 的规则（手机号 11 位、先加载图形码再发短信、
// 发过短信且填了验证码才可登录）；倒计时为防重复发送的界面约束，不改变服务端规则。
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/l10n/strings_login.dart';

@immutable
class LoginState {
  const LoginState({
    required this.platform,
    this.phone = '',
    this.graphCode = '',
    this.smsCode = '',
    this.captchaBytes,
    this.captchaKey = '',
    this.captchaRevision = 0,
    this.loadingCaptcha = false,
    this.sendingSms = false,
    this.loggingIn = false,
    this.smsSent = false,
    this.resendRemaining = 0,
    this.captchaError,
    this.sendError,
    this.loginError,
  });

  final LoginPlatformEnum platform;
  final String phone;
  final String graphCode;
  final String smsCode;
  final Uint8List? captchaBytes;
  final String captchaKey;

  /// 每次成功加载图形码后自增；页面据此把焦点移回图形码输入框。
  final int captchaRevision;

  final bool loadingCaptcha;
  final bool sendingSms;
  final bool loggingIn;
  final bool smsSent;
  final int resendRemaining;

  final String? captchaError;
  final String? sendError;
  final String? loginError;

  static final RegExp _phonePattern = RegExp(r'^1\d{10}$');

  bool get phoneValid => _phonePattern.hasMatch(phone);

  bool get captchaLoaded => captchaBytes != null && captchaKey.isNotEmpty;

  bool get busy => loadingCaptcha || sendingSms || loggingIn;

  /// 手机号错误只在能明确判断时提示（满 11 位或首位不是 1），避免输入过程中打扰。
  bool get phoneHasError =>
      phone.isNotEmpty && !phoneValid && (phone.length >= 11 || !phone.startsWith('1'));

  bool get canLoadCaptcha => phoneValid && !busy;

  bool get canSendSms =>
      captchaLoaded && graphCode.isNotEmpty && !busy && resendRemaining == 0;

  bool get canLogin => smsSent && smsCode.isNotEmpty && !loggingIn;

  String get platformTitle => switch (platform) {
        LoginPlatformEnum.app => LoginStrings.waterDescription,
        LoginPlatformEnum.alipay => LoginStrings.pointsDescription,
      };

  String get actionLabel => switch (platform) {
        LoginPlatformEnum.app => LoginStrings.waterAction,
        LoginPlatformEnum.alipay => LoginStrings.pointsAction,
      };

  String get nextHint {
    if (!captchaLoaded) return LoginStrings.hintCaptcha;
    if (!smsSent) return LoginStrings.hintSend;
    return LoginStrings.hintCode;
  }

  String? get errorText => loginError ?? sendError ?? captchaError;

  LoginState copyWith({
    LoginPlatformEnum? platform,
    String? phone,
    String? graphCode,
    String? smsCode,
    Uint8List? captchaBytes,
    String? captchaKey,
    int? captchaRevision,
    bool? loadingCaptcha,
    bool? sendingSms,
    bool? loggingIn,
    bool? smsSent,
    int? resendRemaining,
    String? captchaError,
    String? sendError,
    String? loginError,
    bool clearCaptchaError = false,
    bool clearSendError = false,
    bool clearLoginError = false,
  }) {
    return LoginState(
      platform: platform ?? this.platform,
      phone: phone ?? this.phone,
      graphCode: graphCode ?? this.graphCode,
      smsCode: smsCode ?? this.smsCode,
      captchaBytes: captchaBytes ?? this.captchaBytes,
      captchaKey: captchaKey ?? this.captchaKey,
      captchaRevision: captchaRevision ?? this.captchaRevision,
      loadingCaptcha: loadingCaptcha ?? this.loadingCaptcha,
      sendingSms: sendingSms ?? this.sendingSms,
      loggingIn: loggingIn ?? this.loggingIn,
      smsSent: smsSent ?? this.smsSent,
      resendRemaining: resendRemaining ?? this.resendRemaining,
      captchaError:
          clearCaptchaError ? null : (captchaError ?? this.captchaError),
      sendError: clearSendError ? null : (sendError ?? this.sendError),
      loginError: clearLoginError ? null : (loginError ?? this.loginError),
    );
  }
}

/// 登录操作结果：页面据此展示 SnackBar / 关闭页面。
@immutable
class LoginActionResult {
  const LoginActionResult({required this.success, required this.message});

  final bool success;
  final String message;
}
