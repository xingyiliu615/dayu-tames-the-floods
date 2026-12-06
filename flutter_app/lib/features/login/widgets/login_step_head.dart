// 登录三级步骤的共享 MD3 组件：步骤标题、进度、错误、操作与隐私说明。
//
// 四个视觉方案共用这些组件，保证文案、可用性与无障碍行为一致；方案只改变排版。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class LoginStepHead extends StatelessWidget {
  const LoginStepHead({
    super.key,
    required this.state,
    this.compact = false,
    this.irregularIcon = false,
  });

  final LoginState state;
  final bool compact;

  /// 方案 A 使用 Material 3 Expressive 官方 cookie 形；其余方案保留圆形。
  final bool irregularIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (icon, title, description) = switch (state.step) {
      LoginStep.phone => (
        Icons.phone_iphone,
        LoginStrings.stepPhoneTitle,
        LoginStrings.stepPhoneDescription,
      ),
      LoginStep.captcha => (
        Icons.image_outlined,
        LoginStrings.stepCaptchaTitle,
        LoginStrings.stepCaptchaDescription,
      ),
      LoginStep.sms => (
        Icons.mark_email_read_outlined,
        LoginStrings.stepSmsTitle,
        LoginStrings.sentTo(state.maskedPhone),
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (irregularIcon)
              M3EShapeContainer.cookie9Sided(
                key: const Key('login-step-icon-shape'),
                width: AppSpacing.giant,
                height: AppSpacing.giant,
                color: scheme.primaryContainer,
                child: Center(
                  child: Icon(icon, color: scheme.onPrimaryContainer),
                ),
              )
            else
              Container(
                width: AppSpacing.giant,
                height: AppSpacing.giant,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    LoginStrings.stepOf(state.stepNumber, 3),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    title,
                    style:
                        (compact
                                ? theme.textTheme.titleLarge
                                : theme.textTheme.headlineSmall)
                            ?.copyWith(color: scheme.onSurface),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          description,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class LoginStepProgress extends StatelessWidget {
  const LoginStepProgress({super.key, required this.step});

  final LoginStep step;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: LoginStrings.stepOf(step.index + 1, 3),
      child: Row(
        children: [
          for (var index = 0; index < 3; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.xs),
                child: LinearProgressIndicator(
                  value: index <= step.index ? 1 : 0,
                  minHeight: AppSpacing.xs,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: scheme.primary,
                  semanticsLabel: LoginStrings.stepOf(index + 1, 3),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class LoginErrorText extends StatelessWidget {
  const LoginErrorText({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

class LoginPrivacyNote extends StatelessWidget {
  const LoginPrivacyNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline,
          size: AppSizes.iconSm,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            LoginStrings.privacyNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class LoginStepActions extends StatelessWidget {
  const LoginStepActions({
    super.key,
    required this.state,
    required this.onConfirm,
    required this.onBack,
  });

  final LoginState state;
  final VoidCallback onConfirm;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final canConfirm = switch (state.step) {
      LoginStep.phone => state.canConfirmPhone,
      LoginStep.captcha => state.canConfirmCaptcha,
      LoginStep.sms => state.canConfirmSms,
    };
    final backLabel = switch (state.step) {
      LoginStep.phone => LoginStrings.cancelLogin,
      LoginStep.captcha => LoginStrings.backToPhone,
      LoginStep.sms => LoginStrings.backStep,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: canConfirm && !state.busy ? onConfirm : null,
          child: state.busy
              ? const _BusyLabel()
              : Text(
                  state.step == LoginStep.sms
                      ? LoginStrings.confirmAndLogin
                      : LoginStrings.confirm,
                ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: state.busy ? null : onBack,
          child: Text(backLabel),
        ),
      ],
    );
  }
}

class _BusyLabel extends StatelessWidget {
  const _BusyLabel();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: AppSizes.icon,
          height: AppSizes.icon,
          child: CircularProgressIndicator(
            strokeWidth: AppSizes.progressStroke,
          ),
        ),
        SizedBox(width: AppSpacing.sm),
        Text(LoginStrings.processing),
      ],
    );
  }
}
