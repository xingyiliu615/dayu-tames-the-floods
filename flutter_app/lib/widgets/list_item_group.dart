// 列表分组：连续圆角容器 + 行间细分隔线（FlClash 分组列表）。
// Portions derived from FlClash (GPL-3.0) `prism_ui/lib/list_selected.dart`. See NOTICE.
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

class ListItemGroup extends StatelessWidget {
  const ListItemGroup({
    super.key,
    required this.children,
    this.semanticLabel,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final String? semanticLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dividerColor = theme.dividerTheme.color ??
        scheme.onSurface.withValues(alpha: AppOpacity.divider);
    final separated = <Widget>[];
    for (var index = 0; index < children.length; index++) {
      separated.add(children[index]);
      if (index != children.length - 1) {
        separated.add(
          Divider(
            height: AppSizes.dividerThickness,
            thickness: AppSizes.dividerThickness,
            indent: AppSpacing.lg,
            color: dividerColor,
          ),
        );
      }
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: Padding(
        padding: padding,
        child: Material(
          color: scheme.surfaceContainer,
          shape: const RoundedSuperellipseBorder(
            borderRadius: AppRadius.md,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(mainAxisSize: MainAxisSize.min, children: separated),
        ),
      ),
    );
  }
}
