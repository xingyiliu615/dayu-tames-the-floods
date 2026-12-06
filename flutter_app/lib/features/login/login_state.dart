// 登录页视图状态（手机号 → 图形验证码 → 短信验证码）。
//
// 按钮可用性沿用原 ui/LoginUiState.kt 的规则（手机号 11 位、先加载图形码再发短信、
// 发过短信且填了验证码才可登录）；倒计时为防重复发送的界面约束，不改变服务端规则。
// F1：不再有通道维度（源码两个旧入口都走 App 通道，只写 appToken）。
// P14：拆成三级步骤，每步只显示一个输入框和「确定 / 返回上一步」。
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/l10n/strings_login.dart';

/// 登录三级步骤；顺序即界面顺序。
enum LoginStep { phone, captcha, sms }

@immutable
class LoginState {
  const LoginState({
    this.step = LoginStep.phone,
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

  final LoginStep step;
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

  int get stepNumber => step.index + 1;

  /// 只用于展示的脱敏手机号；完整号码不出现在页面外的任何输出。
  String get maskedPhone {
    if (!phoneValid) return '';
    return '${phone.substring(0, 3)}****${phone.substring(7)}';
  }

  /// 手机号错误只在能明确判断时提示（满 11 位或首位不是 1），避免输入过程中打扰。
  bool get phoneHasError =>
      step == LoginStep.phone &&
      phone.isNotEmpty &&
      !phoneValid &&
      (phone.length >= 11 || !phone.startsWith('1'));

  bool get canLoadCaptcha => phoneValid && !busy;

  bool get canSendSms =>
      captchaLoaded && graphCode.isNotEmpty && !busy && resendRemaining == 0;

  bool get canLogin => smsSent && smsCode.isNotEmpty && !loggingIn;

  bool get canConfirmPhone => canLoadCaptcha;

  /// 已发过短信时允许直接返回短信步骤；否则要求图形码与发送条件都满足。
  bool get canConfirmCaptcha =>
      captchaLoaded &&
      graphCode.isNotEmpty &&
      !busy &&
      (smsSent || resendRemaining == 0);

  bool get canConfirmSms => canLogin;

  String get actionLabel => switch (step) {
    LoginStep.phone => LoginStrings.confirm,
    LoginStep.captcha => LoginStrings.confirm,
    LoginStep.sms => LoginStrings.confirmAndLogin,
  };

  String get nextHint {
    if (!captchaLoaded) return LoginStrings.hintCaptcha;
    if (!smsSent) return LoginStrings.hintSend;
    return LoginStrings.hintCode;
  }

  String? get errorText => loginError ?? sendError ?? captchaError;

  LoginState copyWith({
    LoginStep? step,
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
    bool clearCaptcha = false,
    bool clearCaptchaError = false,
    bool clearSendError = false,
    bool clearLoginError = false,
  }) {
    return LoginState(
      step: step ?? this.step,
      phone: phone ?? this.phone,
      graphCode: graphCode ?? this.graphCode,
      smsCode: smsCode ?? this.smsCode,
      captchaBytes: clearCaptcha ? null : (captchaBytes ?? this.captchaBytes),
      captchaKey: clearCaptcha ? '' : (captchaKey ?? this.captchaKey),
      captchaRevision: captchaRevision ?? this.captchaRevision,
      loadingCaptcha: loadingCaptcha ?? this.loadingCaptcha,
      sendingSms: sendingSms ?? this.sendingSms,
      loggingIn: loggingIn ?? this.loggingIn,
      smsSent: smsSent ?? this.smsSent,
      resendRemaining: resendRemaining ?? this.resendRemaining,
      captchaError: clearCaptchaError
          ? null
          : (captchaError ?? this.captchaError),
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
