// 列表项：内部用官方 Material 3 `ListTile`，对外 API 保持不变。
//
// F4.5：去掉自绘 Row/形状/尺寸，交给 `ListTile` 的默认高度、内边距与语义；
// `radius` 仅保留参数以兼容调用方，不做自定义形状。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/theme/app_tokens.dart';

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
    this.radius = 0,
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
    final scheme = Theme.of(context).colorScheme;
    final trailingWidget =
        trailing ??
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
      child: ListTile(
        enabled: enabled,
        selected: selected,
        leading: leading,
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: trailingWidget,
        onTap: _interactive ? onTap : null,
        onLongPress: _interactive ? onLongPress : null,
        minVerticalPadding: AppSpacing.sm,
      ),
    );
  }
}
