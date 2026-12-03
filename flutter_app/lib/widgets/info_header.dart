// 分组卡片内的小标题（FlClash `InfoHeader`）。
// Portions derived from FlClash (GPL-3.0) `prism_ui/lib/card.dart`. See NOTICE.
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/theme/app_typography.dart';

class InfoHeader extends StatelessWidget {
  const InfoHeader({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      header: true,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: AppSizes.icon, color: scheme.onSurfaceVariant),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Text(
                title,
                style: AppTypography.sectionTitle(theme.textTheme, scheme),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
