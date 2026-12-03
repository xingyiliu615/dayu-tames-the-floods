// 非交互状态 chip：颜色 + 图标 + 文字三重表达，不只靠颜色。
// Portions derived from FlClash (GPL-3.0) `prism_ui/lib/chip.dart`. See NOTICE.
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_color_scheme.dart';
import 'package:water_widget/theme/app_tokens.dart';

enum StatusTone { neutral, primary, success, warning, error }

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = AppStatusColors.of(context);
    final (background, foreground) = switch (tone) {
      StatusTone.neutral => (
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
        ),
      StatusTone.primary => (scheme.primaryContainer, scheme.onPrimaryContainer),
      StatusTone.success => (status.successContainer, status.onSuccessContainer),
      StatusTone.warning => (status.warningContainer, status.onWarningContainer),
      StatusTone.error => (scheme.errorContainer, scheme.onErrorContainer),
    };
    final effectiveIcon = icon ?? _defaultIcon(tone);

    return Semantics(
      container: true,
      label: semanticLabel ?? label,
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSizes.chipHeight,
            minWidth: AppSizes.chipHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: ShapeDecoration(
            color: background,
            shape: const RoundedSuperellipseBorder(
              borderRadius: AppRadius.full,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (effectiveIcon != null) ...[
                Icon(effectiveIcon, size: AppSizes.iconSm, color: foreground),
                const SizedBox(width: AppSizes.chipGap),
              ],
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData? _defaultIcon(StatusTone tone) => switch (tone) {
        StatusTone.neutral => null,
        StatusTone.primary => Icons.info_outline,
        StatusTone.success => Icons.check_circle_outline,
        StatusTone.warning => Icons.warning_amber_rounded,
        StatusTone.error => Icons.error_outline,
      };
}
