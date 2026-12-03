// 通用卡片：官方 Material 3 Card（不自定义形状与动效）。
//
// F4.5：内部实现由自绘 Material + 连续圆角换成官方 `Card`，对外 API 保持不变；
// `radius` / `showSelectedMark` 仅为兼容旧调用保留，形状与选中标记都由官方组件
// 的默认值决定。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

class CommonCard extends StatelessWidget {
  const CommonCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.enabled = true,
    this.padding = AppSpacing.cardPadding,
    this.radius = 0,
    this.color,
    this.border,
    this.showSelectedMark = true,
    this.semanticLabel,
    this.minHeight = AppSizes.cardMinHeight,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool enabled;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final BorderSide? border;
  final bool showSelectedMark;
  final String? semanticLabel;
  final double minHeight;

  bool get _interactive => enabled && (onTap != null || onLongPress != null);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background =
        color ??
        (selected ? scheme.secondaryContainer : scheme.surfaceContainerLow);
    final card = Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: background,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _interactive ? onTap : null,
        onLongPress: _interactive ? onLongPress : null,
        excludeFromSemantics: true,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Stack(
            children: [
              Padding(padding: padding, child: child),
              if (selected && showSelectedMark)
                PositionedDirectional(
                  top: AppSpacing.md,
                  end: AppSpacing.md,
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.check,
                      size: AppSizes.iconLg,
                      color: scheme.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      button: _interactive,
      enabled: _interactive ? true : null,
      selected: selected,
      label: semanticLabel,
      onTap: _interactive ? onTap : null,
      onLongPress: _interactive ? onLongPress : null,
      child: card,
    );
  }
}
