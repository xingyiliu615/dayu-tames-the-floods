// 登录页 view-model：图形验证码、短信发送（含倒计时）、登录。
//
// 手机号 / 短信 / 图形码的校验与网络调用全部经 LoginApi（Kotlin 侧沿用 LoginActivity 规则）；
// 本类只维护表单状态、按钮可用性与焦点信号，不打印、不持久化手机号或验证码。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/data/account_revision.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/login/login_state.dart';
import 'package:water_widget/l10n/strings_login.dart';

/// 登录页入参：默认通道 + 重新登录时的脱敏手机号（完整手机号不进入 Dart）。
typedef LoginArgs = ({LoginPlatformEnum platform, String maskedPhone});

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
    return LoginState(platform: args.platform);
  }

  void setPlatform(LoginPlatformEnum platform) {
    if (state.busy || state.platform == platform) return;
    // 沿用原 LoginActivity：切换通道后需要重新发送短信。
    state = state.copyWith(
      platform: platform,
      smsSent: false,
      clearSendError: true,
      clearLoginError: true,
    );
  }

  void setPhone(String value) {
    final phone = value.trim();
    if (phone == state.phone) return;
    // 沿用原 LoginActivity：手机号变化后需要重新发送短信。
    state = state.copyWith(
      phone: phone,
      smsSent: false,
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
    state = state.copyWith(
      smsCode: value.trim(),
      clearLoginError: true,
    );
  }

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
    final result =
        await ref.read(loginRepositoryProvider).loadCaptcha(state.phone);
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
    final result = await ref.read(loginRepositoryProvider).sendSms(
          state.phone,
          state.graphCode,
          state.captchaKey,
        );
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
    state = state.copyWith(
      loggingIn: true,
      clearLoginError: true,
    );
    final result = await ref.read(loginRepositoryProvider).login(
          state.phone,
          state.smsCode,
          state.platform,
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
