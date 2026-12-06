// 积分任务风险提示（AlertDialog）。
//
// 文案与确认条件逐字沿用原 `ui/TaskRiskDialog.kt`：
// - 只能点「我已阅读并确认」；
// - 返回键与点击遮罩都不能关闭（dismissOnBackPress / dismissOnClickOutside = false）。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/l10n/strings_tasks.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class TaskRiskDialog extends StatelessWidget {
  const TaskRiskDialog({super.key, required this.onConfirm});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final body = text.bodyMedium!.copyWith(color: scheme.onSurface);

    return PopScope(
      canPop: false,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: TasksStrings.riskTitle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.dialogWidth),
          child: AlertDialog(
            scrollable: true,
            icon: Icon(Icons.error_outline, color: scheme.error),
            title: Text(
              TasksStrings.riskTitle,
              style: text.titleLarge!.copyWith(fontWeight: FontWeight.bold),
            ),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(TasksStrings.riskIntro, style: body),
                const SizedBox(height: AppSpacing.md),
                Text(TasksStrings.riskItemPointsLoss, style: body),
                const SizedBox(height: AppSpacing.md),
                Text(TasksStrings.riskItemNoPoints, style: body),
                const SizedBox(height: AppSpacing.md),
                Text(TasksStrings.riskItemAccount, style: body),
                const SizedBox(height: AppSpacing.md),
                Text(TasksStrings.riskItemLimits, style: body),
                const SizedBox(height: AppSpacing.md),
                Text(TasksStrings.riskOutro, style: body),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  TasksStrings.riskDisclaimerTitle,
                  style: text.titleSmall!.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  TasksStrings.riskDisclaimer,
                  style: text.bodySmall!.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: onConfirm,
                child: const Text(TasksStrings.riskConfirm),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
