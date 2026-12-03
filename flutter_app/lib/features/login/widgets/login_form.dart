// 登录表单：手机号、图形验证码图片与刷新、短信验证码、登录按钮。
//
// 键盘类型、粘贴与焦点顺序按移动端输入习惯处理；手机号/验证码只存在于本页状态，不写日志。
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/login/login_state.dart';
import 'package:water_widget/l10n/strings_login.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class LoginForm extends StatelessWidget {
  const LoginForm({
    super.key,
    required this.state,
    required this.phoneFocus,
    required this.graphFocus,
    required this.smsFocus,
    required this.onPhoneChanged,
    required this.onGraphChanged,
    required this.onSmsChanged,
    required this.onLoadCaptcha,
    required this.onSendSms,
    required this.onLogin,
  });

  final LoginState state;
  final FocusNode phoneFocus;
  final FocusNode graphFocus;
  final FocusNode smsFocus;
  final ValueChanged<String> onPhoneChanged;
  final ValueChanged<String> onGraphChanged;
  final ValueChanged<String> onSmsChanged;
  final VoidCallback onLoadCaptcha;
  final VoidCallback onSendSms;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return CommonCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('login-phone'),
            focusNode: phoneFocus,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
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
            ),
            onChanged: onPhoneChanged,
            onSubmitted: (_) => state.canLoadCaptcha
                ? onLoadCaptcha()
                : graphFocus.requestFocus(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: _CaptchaImage(state: state)),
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
            focusNode: graphFocus,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: LoginStrings.graphCodeLabel,
              hintText: LoginStrings.graphCodeHint,
              helperText: state.captchaLoaded
                  ? LoginStrings.graphCodeHint
                  : null,
            ),
            onChanged: onGraphChanged,
            onSubmitted: (_) =>
                state.canSendSms ? onSendSms() : smsFocus.requestFocus(),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: state.canSendSms ? onSendSms : null,
            child: state.sendingSms
                ? _ProgressLabel(label: LoginStrings.processing)
                : Text(_sendLabel(state)),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('login-sms-code'),
            focusNode: smsFocus,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: LoginStrings.smsCodeLabel,
              hintText: LoginStrings.smsCodeHint,
            ),
            onChanged: onSmsChanged,
            onSubmitted: (_) => state.canLogin ? onLogin() : null,
          ),
          if (state.errorText != null) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              child: Text(
                state.errorText!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            button: true,
            enabled: state.canLogin,
            label: state.actionLabel,
            child: ExcludeSemantics(
              child: FilledButton(
                onPressed: state.canLogin ? onLogin : null,
                child: state.loggingIn
                    ? _ProgressLabel(label: LoginStrings.processing)
                    : Text(state.actionLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _sendLabel(LoginState state) {
    if (state.resendRemaining > 0) {
      return LoginStrings.resendCountdown(state.resendRemaining);
    }
    return state.smsSent ? LoginStrings.resendSms : LoginStrings.sendSms;
  }
}

class _ProgressLabel extends StatelessWidget {
  const _ProgressLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: AppSizes.icon,
          height: AppSizes.icon,
          child: CircularProgressIndicator(
            strokeWidth: AppSizes.progressStroke,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(label),
      ],
    );
  }
}

class _CaptchaImage extends StatelessWidget {
  const _CaptchaImage({required this.state});

  final LoginState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bytes = state.captchaBytes;
    return Container(
      height: AppSizes.captchaHeight,
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerHigh,
        shape: const RoundedRectangleBorder(),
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
