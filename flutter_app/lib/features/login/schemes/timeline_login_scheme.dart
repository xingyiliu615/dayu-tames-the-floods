// 方案 C：步骤时间线。左侧圆点 + 连接线展示三级关系，右侧只展开当前步骤。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/login/login_scheme_view.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/features/login/widgets/login_step_head.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class TimelineLoginScheme extends StatelessWidget {
  const TimelineLoginScheme({super.key, required this.data});

  final LoginSchemeData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final step in LoginStep.values)
          _TimelineStep(data: data, step: step),
        const SizedBox(height: AppSpacing.md),
        const LoginPrivacyNote(),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({required this.data, required this.step});

  final LoginSchemeData data;
  final LoginStep step;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = data.state.step == step;
    final done = step.index < data.state.step.index;
    final last = step == LoginStep.sms;
    final title = switch (step) {
      LoginStep.phone => LoginStrings.stepPhoneShort,
      LoginStep.captcha => LoginStrings.stepCaptchaShort,
      LoginStep.sms => LoginStrings.stepSmsShort,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: AppSpacing.xxl,
            child: Column(
              children: [
                Container(
                  width: AppSpacing.xxl,
                  height: AppSpacing.xxl,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: current || done
                        ? scheme.primary
                        : scheme.surfaceContainerHighest,
                  ),
                  child: Center(
                    child: done
                        ? Icon(
                            Icons.check,
                            size: AppSizes.iconSm,
                            color: scheme.onPrimary,
                          )
                        : Text(
                            '${step.index + 1}',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: current
                                      ? scheme.onPrimary
                                      : scheme.onSurfaceVariant,
                                ),
                          ),
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: AppSizes.dividerThickness,
                      color: scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.lg),
              child: current
                  ? CommonCard(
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
                    )
                  : CommonCard(
                      color: done
                          ? scheme.surfaceContainerHigh
                          : scheme.surfaceContainerLow,
                      onTap: done ? () => data.onStepSelected(step) : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          Text(
                            done
                                ? LoginStrings.stepDone
                                : LoginStrings.stepPending,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
