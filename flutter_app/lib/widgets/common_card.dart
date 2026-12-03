// 可点击 / 可选中 / 可长按的通用卡片。API 对齐 FlClash `CommonCard`。
// Portions derived from FlClash (GPL-3.0) `lib/widgets/card.dart` (v0.8.19)
// and `prism_ui/lib/card.dart` (v0.9.5). See NOTICE.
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
    this.radius = AppCorner.md,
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
        (selected ? scheme.secondaryContainer : scheme.surfaceContainer);
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
      side: border ?? BorderSide.none,
    );

    return Semantics(
      container: true,
      button: _interactive,
      enabled: _interactive ? true : null,
      selected: selected,
      label: semanticLabel,
      onTap: _interactive ? onTap : null,
      onLongPress: _interactive ? onLongPress : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        // F4：默认设备切换等选中态用隐式动画（颜色 + 连续圆角形状），
        // 200ms / emphasized；系统「移除动画」时立即切换。
        child: AnimatedContainer(
          duration: AppMotion.resolve(context, AppMotion.mid),
          curve: AppMotion.emphasized,
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(
            color: enabled ? background : scheme.surfaceContainerLow,
            shape: shape,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: _interactive ? onTap : null,
              onLongPress: _interactive ? onLongPress : null,
              excludeFromSemantics: true,
              customBorder: shape,
              child: Stack(
                children: [
                  Padding(padding: padding, child: child),
                  if (selected && showSelectedMark)
                    PositionedDirectional(
                      top: AppSpacing.md,
                      end: AppSpacing.md,
                      child: ExcludeSemantics(
                        child: _SelectedMark(
                          background: scheme.primary,
                          foreground: scheme.onPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedMark extends StatelessWidget {
  const _SelectedMark({required this.background, required this.foreground});

  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.iconLg,
      height: AppSizes.iconLg,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(Icons.check, size: AppSizes.iconSm, color: foreground),
    );
  }
}
