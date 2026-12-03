// 列表项：FlClash `ListItem` 的简化 Dart 版（标题/副标题/前后槽、选中、可点击）。
// Portions derived from FlClash (GPL-3.0) `lib/widgets/list.dart` (v0.8.19)
// and `prism_ui/lib/list_row.dart` (v0.9.5). See NOTICE.
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

class ListItem extends StatelessWidget {
  const ListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.enabled = true,
    this.semanticLabel,
    this.radius = AppCorner.none,
    this.showChevron = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool enabled;
  final String? semanticLabel;
  final double radius;
  final bool showChevron;

  String get _label =>
      semanticLabel ?? (subtitle == null ? title : '$title，$subtitle');

  bool get _interactive => enabled && (onTap != null || onLongPress != null);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    final trailingWidget = trailing ??
        (showChevron
            ? Icon(
                Icons.chevron_right,
                size: AppSizes.icon,
                color: scheme.onSurfaceVariant,
              )
            : null);

    return Semantics(
      container: true,
      button: _interactive,
      enabled: _interactive ? true : null,
      selected: selected,
      label: _label,
      onTap: _interactive ? onTap : null,
      onLongPress: _interactive ? onLongPress : null,
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _interactive ? onTap : null,
          onLongPress: _interactive ? onLongPress : null,
          excludeFromSemantics: true,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: subtitle == null
                  ? AppSpacing.listRowMinHeight
                  : AppSpacing.listRowTwoLineMinHeight,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: subtitle == null ? AppSpacing.lg : AppSpacing.md,
              ),
              child: Row(
                children: [
                  if (leading != null) ...[
                    ExcludeSemantics(
                      child: IconTheme.merge(
                        data: IconThemeData(
                          color: scheme.onSurfaceVariant,
                          size: AppSizes.iconLg,
                        ),
                        child: SizedBox(
                          width: AppSpacing.listLeadingSlot,
                          child: Center(child: leading),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.listTitleGap),
                  ],
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: textTheme.bodyLarge?.copyWith(
                              color: enabled
                                  ? scheme.onSurface
                                  : scheme.onSurface.withValues(
                                      alpha: AppOpacity.disabled,
                                    ),
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              subtitle!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (trailingWidget != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    DefaultTextStyle(
                      style: textTheme.labelMedium!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      child: trailingWidget,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
