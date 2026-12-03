// 非交互状态 chip：官方 Material 3 `Chip`，颜色取 ColorScheme 角色。
//
// F4.5：去掉自绘胶囊容器；形状、高度、内边距用 `Chip` 默认值。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_color_scheme.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final status = AppStatusColors.of(context);
    final (background, foreground) = switch (tone) {
      StatusTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      StatusTone.primary => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      StatusTone.success => (
        status.successContainer,
        status.onSuccessContainer,
      ),
      StatusTone.warning => (
        status.warningContainer,
        status.onWarningContainer,
      ),
      StatusTone.error => (scheme.errorContainer, scheme.onErrorContainer),
    };
    final effectiveIcon = icon ?? _defaultIcon(tone);

    return Semantics(
      container: true,
      label: semanticLabel ?? label,
      child: ExcludeSemantics(
        child: Chip(
          label: Text(label),
          avatar: effectiveIcon == null ? null : Icon(effectiveIcon),
          backgroundColor: background,
          labelStyle: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: foreground),
          side: BorderSide.none,
          visualDensity: VisualDensity.compact,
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
