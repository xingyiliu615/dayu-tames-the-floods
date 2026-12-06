// 方案 D：沉浸聚焦。大号步骤编号 + 单一问题，弱化容器边界，适合单手操作。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/login/login_scheme_view.dart';
import 'package:dayu_zhishui/features/login/widgets/login_step_head.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class FocusLoginScheme extends StatelessWidget {
  const FocusLoginScheme({super.key, required this.data});

  final LoginSchemeData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.widthOf(context),
        AppSpacing.xl,
        AppSpacing.widthOf(context),
        AppSpacing.huge,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              data.state.stepNumber.toString().padLeft(2, '0'),
              style: theme.textTheme.displayMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w300,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                ' / 03',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const Spacer(),
            Row(
              children: [
                for (var index = 0; index < 3; index++)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.xs),
                    child: AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : Durations.short4,
                      width: index == data.state.step.index
                          ? AppSpacing.lg
                          : AppSpacing.sm,
                      height: AppSpacing.sm,
                      decoration: BoxDecoration(
                        color: index <= data.state.step.index
                            ? scheme.primary
                            : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(AppSpacing.xs),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        LoginStepHead(state: data.state),
        const SizedBox(height: AppSpacing.xl),
        CommonCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              data.fields,
              if (data.error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                data.error!,
              ],
              const SizedBox(height: AppSpacing.lg),
              data.actions,
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const LoginPrivacyNote(),
      ],
    );
  }
}
