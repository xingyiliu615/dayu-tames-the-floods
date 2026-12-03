// F4：成功 / 失败状态的图标过渡（轻微缩放 + 颜色过渡，200ms）。
//
// 只改图标与底色，不改变布局尺寸；系统「移除动画」时立即切换。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

class AnimatedStatusIcon extends StatelessWidget {
  const AnimatedStatusIcon({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    this.size = AppSizes.iconXl + AppSpacing.md,
    this.iconSize = AppSizes.iconLg,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolve(context, AppMotion.mid);
    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.emphasized,
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: background,
        shape: const RoundedSuperellipseBorder(borderRadius: AppRadius.full),
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: AppMotion.emphasized,
          switchOutCurve: AppMotion.emphasizedAccelerate,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.85, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: ExcludeSemantics(
            child: Icon(
              icon,
              key: ValueKey<IconData>(icon),
              size: iconSize,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}
