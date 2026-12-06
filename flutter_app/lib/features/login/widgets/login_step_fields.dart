// 登录三级步骤的输入区：手机号 / 图形码（含刷新）/ 短信码（含重发倒计时）。
//
// 键盘类型、粘贴与焦点顺序按移动端输入习惯处理；手机号/验证码只存在于本页状态，不写日志。
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class LoginStepFields extends StatelessWidget {
  const LoginStepFields({
    super.key,
    required this.state,
    required this.phoneFocus,
    required this.graphFocus,
    required this.smsFocus,
    required this.phoneController,
    required this.graphController,
    required this.smsController,
    required this.onPhoneChanged,
    required this.onGraphChanged,
    required this.onSmsChanged,
    required this.onLoadCaptcha,
    required this.onSendSms,
    required this.onConfirm,
  });

  final LoginState state;
  final FocusNode phoneFocus;
  final FocusNode graphFocus;
  final FocusNode smsFocus;
  final TextEditingController phoneController;
  final TextEditingController graphController;
  final TextEditingController smsController;
  final ValueChanged<String> onPhoneChanged;
  final ValueChanged<String> onGraphChanged;
  final ValueChanged<String> onSmsChanged;
  final VoidCallback onLoadCaptcha;
  final VoidCallback onSendSms;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return switch (state.step) {
      LoginStep.phone => _phone(context),
      LoginStep.captcha => _captcha(context),
      LoginStep.sms => _sms(context),
    };
  }

  Widget _phone(BuildContext context) {
    return TextField(
      key: const Key('login-phone'),
      controller: phoneController,
      focusNode: phoneFocus,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.telephoneNumber],
      autocorrect: false,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(11),
      ],
      decoration: InputDecoration(
        labelText: LoginStrings.phoneLabel,
        hintText: LoginStrings.phoneHint,
        errorText: state.phoneHasError ? LoginStrings.phoneError : null,
        prefixIcon: const Icon(Icons.phone_iphone),
      ),
      onChanged: onPhoneChanged,
      onSubmitted: (_) => onConfirm(),
    );
  }

  Widget _captcha(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: LoginCaptchaImage(state: state)),
            const SizedBox(width: AppSpacing.md),
            IconButton.filledTonal(
              tooltip: LoginStrings.captchaRefresh,
              onPressed: state.canLoadCaptcha && !state.loadingCaptcha
                  ? onLoadCaptcha
                  : null,
              icon: state.loadingCaptcha
                  ? const SizedBox(
                      width: AppSizes.icon,
                      height: AppSizes.icon,
                      child: CircularProgressIndicator(
                        strokeWidth: AppSizes.progressStroke,
                      ),
                    )
                  : const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('login-graph-code'),
          controller: graphController,
          focusNode: graphFocus,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: LoginStrings.graphCodeLabel,
            hintText: LoginStrings.graphCodeHint,
            helperText: state.captchaLoaded ? LoginStrings.captchaLoaded : null,
            prefixIcon: const Icon(Icons.password_outlined),
          ),
          onChanged: onGraphChanged,
          onSubmitted: (_) => onConfirm(),
        ),
      ],
    );
  }

  Widget _sms(BuildContext context) {
    final resendLabel = state.resendRemaining > 0
        ? LoginStrings.resendCountdown(state.resendRemaining)
        : state.smsSent
        ? LoginStrings.resendSms
        : LoginStrings.sendSms;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('login-sms-code'),
          controller: smsController,
          focusNode: smsFocus,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: LoginStrings.smsCodeLabel,
            hintText: LoginStrings.smsCodeHint,
            prefixIcon: Icon(Icons.sms_outlined),
          ),
          onChanged: onSmsChanged,
          onSubmitted: (_) => onConfirm(),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: state.resendRemaining == 0 && !state.busy
                ? onSendSms
                : null,
            icon: const Icon(Icons.refresh, size: AppSizes.iconSm),
            label: Text(resendLabel),
          ),
        ),
      ],
    );
  }
}

class LoginCaptchaImage extends StatelessWidget {
  const LoginCaptchaImage({super.key, required this.state});

  final LoginState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bytes = state.captchaBytes;
    return Container(
      height: AppSizes.captchaHeight,
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.md),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes == null
          ? Center(
              child: Text(
                LoginStrings.captchaPlaceholder,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          : Image.memory(
              bytes,
              fit: BoxFit.cover,
              semanticLabel: LoginStrings.captchaLabel,
              errorBuilder: (context, error, stack) => Center(
                child: Text(
                  LoginStrings.captchaInvalid,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ),
            ),
    );
  }
}
