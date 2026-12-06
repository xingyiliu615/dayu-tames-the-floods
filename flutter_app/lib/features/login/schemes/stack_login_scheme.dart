// 方案 B：三级卡片。三个步骤同时可见，已完成步骤折叠为可回看的摘要。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/login/login_scheme_view.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/features/login/widgets/login_step_head.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class StackLoginScheme extends StatelessWidget {
  const StackLoginScheme({super.key, required this.data});

  final LoginSchemeData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.widthOf(context),
        AppSpacing.lg,
        AppSpacing.widthOf(context),
        AppSpacing.huge,
      ),
      children: [
        Text(
          LoginStrings.subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final step in LoginStep.values) ...[
          if (step != LoginStep.phone) const SizedBox(height: AppSpacing.md),
          _StepCard(data: data, step: step),
        ],
        const SizedBox(height: AppSpacing.xl),
        const LoginPrivacyNote(),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.data, required this.step});

  final LoginSchemeData data;
  final LoginStep step;

  @override
  Widget build(BuildContext context) {
    final current = data.state.step == step;
    final done = step.index < data.state.step.index;
    if (current) {
      return CommonCard(
        selected: true,
        showSelectedMark: false,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoginStepHead(state: data.state, compact: true),
            const SizedBox(height: AppSpacing.lg),
            data.fields,
            if (data.error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              data.error!,
            ],
            const SizedBox(height: AppSpacing.lg),
            data.actions,
          ],
        ),
      );
    }
    final title = switch (step) {
      LoginStep.phone => LoginStrings.stepPhoneShort,
      LoginStep.captcha => LoginStrings.stepCaptchaShort,
      LoginStep.sms => LoginStrings.stepSmsShort,
    };
    final summary = done
        ? switch (step) {
            LoginStep.phone => data.state.maskedPhone,
            LoginStep.captcha => LoginStrings.stepDone,
            LoginStep.sms => LoginStrings.stepDone,
          }
        : LoginStrings.stepPending;
    return CommonCard(
      color: done
          ? Theme.of(context).colorScheme.surfaceContainerHigh
          : Theme.of(context).colorScheme.surfaceContainerLow,
      onTap: done ? () => data.onStepSelected(step) : null,
      semanticLabel: done ? '$title，$summary' : '$title，$summary',
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
          Text(
            summary,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
