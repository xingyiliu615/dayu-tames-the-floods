// 状态图标：F4.5 降级为静态官方组件（CircleAvatar + Icon），不再做缩放/淡入。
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
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: background,
        child: Icon(icon, size: iconSize, color: foreground),
      ),
    );
  }
}
