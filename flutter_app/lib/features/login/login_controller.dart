// 登录页 view-model：图形验证码、短信发送（含倒计时）、登录。
//
// 手机号 / 短信 / 图形码的校验与网络调用全部经 LoginApi（Kotlin 侧沿用 LoginActivity 规则）；
// 本类只维护表单状态、按钮可用性与焦点信号，不打印、不持久化手机号或验证码。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';

/// 登录页入参：重新登录时的脱敏手机号（完整手机号不进入 Dart）。
///
/// F1：不再有通道入参。源码 `LoginActivity.kt:145` 两个旧入口都传 `asApp = true`，
/// 只写入 `appToken`，因此这里固定按 App 通道登录，不改变登录请求参数。
typedef LoginArgs = String;

final loginControllerProvider = NotifierProvider.autoDispose
    .family<LoginController, LoginState, LoginArgs>(LoginController.new);

class LoginController extends Notifier<LoginState> {
  LoginController(this.args);

  final LoginArgs args;
  Timer? _resendTimer;

  @override
  LoginState build() {
    ref.onDispose(() {
      _resendTimer?.cancel();
      _resendTimer = null;
    });
    return const LoginState();
  }

  void setPhone(String value) {
    final phone = value.trim();
    if (phone == state.phone) return;
    // 沿用原 LoginActivity：手机号变化后需要重新发送短信；旧图形码也不能复用。
    state = state.copyWith(
      phone: phone,
      step: LoginStep.phone,
      smsSent: false,
      resendRemaining: 0,
      clearCaptcha: true,
      clearCaptchaError: true,
      clearSendError: true,
      clearLoginError: true,
    );
  }

  void setGraphCode(String value) {
    state = state.copyWith(
      graphCode: value.trim(),
      clearSendError: true,
      clearLoginError: true,
    );
  }

  void setSmsCode(String value) {
    state = state.copyWith(smsCode: value.trim(), clearLoginError: true);
  }

  /// 返回上一级；手机号步骤不处理（由页面决定退出）。
  void backStep() {
    final previous = switch (state.step) {
      LoginStep.phone => null,
      LoginStep.captcha => LoginStep.phone,
      LoginStep.sms => LoginStep.captcha,
    };
    if (previous != null) state = state.copyWith(step: previous);
  }

  /// 步骤卡片回退（点击已完成的步骤）。
  void goToStep(LoginStep step) {
    if (step.index >= state.step.index) return;
    state = state.copyWith(step: step);
  }

  /// 手机号步骤的「确定」：校验通过后加载图形码并进入下一步。
  Future<LoginActionResult?> confirmPhone() async {
    if (!state.phoneValid) {
      return const LoginActionResult(
        success: false,
        message: LoginStrings.phoneError,
      );
    }
    final result = await loadCaptcha();
    if (!ref.mounted || result == null) return result;
    if (result.success) state = state.copyWith(step: LoginStep.captcha);
    return result;
  }

  /// 图形码步骤的「确定」：发送短信并进入最后一步。
  Future<LoginActionResult?> confirmCaptcha() async {
    if (state.smsSent) {
      state = state.copyWith(step: LoginStep.sms);
      return const LoginActionResult(
        success: true,
        message: LoginStrings.smsSent,
      );
    }
    if (!state.captchaLoaded) {
      return const LoginActionResult(
        success: false,
        message: LoginStrings.captchaInvalid,
      );
    }
    if (state.graphCode.isEmpty) {
      return const LoginActionResult(
        success: false,
        message: LoginStrings.graphCodeError,
      );
    }
    final result = await sendSms();
    if (!ref.mounted || result == null) return result;
    if (result.success) state = state.copyWith(step: LoginStep.sms);
    return result;
  }

  /// 短信步骤的「确定并登录」。
  Future<LoginActionResult?> confirmSms() => login();

  Future<LoginActionResult?> loadCaptcha() async {
    if (state.loadingCaptcha) return null;
    if (!state.phoneValid) {
      return const LoginActionResult(
        success: false,
        message: LoginStrings.phoneError,
      );
    }
    state = state.copyWith(
      loadingCaptcha: true,
      clearCaptchaError: true,
      clearSendError: true,
      clearLoginError: true,
      smsSent: false,
    );
    final result = await ref
        .read(loginRepositoryProvider)
        .loadCaptcha(state.phone);
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        if (value.bytes.isEmpty) {
          state = state.copyWith(
            loadingCaptcha: false,
            captchaError: LoginStrings.captchaInvalid,
          );
          return const LoginActionResult(
            success: false,
            message: LoginStrings.captchaInvalid,
          );
        }
        state = state.copyWith(
          loadingCaptcha: false,
          captchaBytes: value.bytes,
          captchaKey: value.captchaKey,
          captchaRevision: state.captchaRevision + 1,
          smsSent: false,
        );
        return const LoginActionResult(
          success: true,
          message: LoginStrings.captchaLoaded,
        );
      case Err(:final error):
        state = state.copyWith(
          loadingCaptcha: false,
          captchaError: error.message,
        );
        return LoginActionResult(success: false, message: error.message);
    }
  }

  Future<LoginActionResult?> sendSms() async {
    if (!state.canSendSms) {
      return const LoginActionResult(
        success: false,
        message: LoginStrings.graphCodeError,
      );
    }
    state = state.copyWith(
      sendingSms: true,
      clearSendError: true,
      clearLoginError: true,
    );
    final result = await ref
        .read(loginRepositoryProvider)
        .sendSms(state.phone, state.graphCode, state.captchaKey);
    if (!ref.mounted) return null;
    switch (result) {
      case Ok():
        state = state.copyWith(
          sendingSms: false,
          smsSent: true,
          resendRemaining: _resendSeconds,
        );
        _startResendCountdown();
        return const LoginActionResult(
          success: true,
          message: LoginStrings.smsSent,
        );
      case Err(:final error):
        state = state.copyWith(
          sendingSms: false,
          smsSent: false,
          sendError: error.message,
        );
        return LoginActionResult(success: false, message: error.message);
    }
  }

  Future<LoginActionResult?> login() async {
    if (!state.canLogin) {
      return const LoginActionResult(
        success: false,
        message: LoginStrings.smsCodeError,
      );
    }
    state = state.copyWith(loggingIn: true, clearLoginError: true);
    final result = await ref
        .read(loginRepositoryProvider)
        .login(
          state.phone,
          state.smsCode,
          // 通道标识保持 app（=1,1）：源码两个旧入口都走这条通道，积分接口只校验 Authorization。
          LoginPlatformEnum.app,
        );
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        _resendTimer?.cancel();
        _resendTimer = null;
        state = state.copyWith(loggingIn: false);
        // 账号已由原生写入 AccountStore；通知首页等页面重新拉取当前账号数据。
        ref.read(accountRevisionProvider.notifier).bump();
        final message = value.message.isEmpty
            ? LoginStrings.successFallback
            : value.message;
        return LoginActionResult(success: true, message: message);
      case Err(:final error):
        state = state.copyWith(loggingIn: false, loginError: error.message);
        return LoginActionResult(success: false, message: error.message);
    }
  }

  static const int _resendSeconds = 60;

  void _startResendCountdown() {
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!ref.mounted) {
        timer.cancel();
        return;
      }
      final remaining = state.resendRemaining - 1;
      if (remaining <= 0) {
        timer.cancel();
        state = state.copyWith(resendRemaining: 0);
      } else {
        state = state.copyWith(resendRemaining: remaining);
      }
    });
  }
}
