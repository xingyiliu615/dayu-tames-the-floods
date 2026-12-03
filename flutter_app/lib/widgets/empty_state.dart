// 空状态：图标 + 标题 + 说明 + 可选操作。
// Portions derived from FlClash (GPL-3.0) `prism_ui/lib/null_status.dart`. See NOTICE.
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.message,
    this.action,
    this.isError = false,
    this.semanticLabel,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final bool isError;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = isError ? scheme.error : scheme.primary;

    return Semantics(
      container: true,
      label: semanticLabel ?? [title, if (message != null) message].join('。'),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.emptyMaxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxxl,
              vertical: AppSpacing.xxl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: AppSizes.emptyIcon,
                    height: AppSizes.emptyIcon,
                    decoration: ShapeDecoration(
                      color: scheme.surfaceContainerHighest,
                      shape: const RoundedSuperellipseBorder(
                        borderRadius: AppRadius.full,
                      ),
                    ),
                    child: Icon(icon, size: AppSizes.iconXl, color: accent),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ExcludeSemantics(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                if (message != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ExcludeSemantics(
                    child: Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.xxl),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
