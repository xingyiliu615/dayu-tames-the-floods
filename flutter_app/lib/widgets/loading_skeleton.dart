// 加载态：官方 M3 Expressive Loading indicator。
//
// F4.5：删除自绘骨架脉冲（AnimationController + 自定义曲线），改为组件库的
// `M3ELoadingIndicator`；尺寸/颜色由组件默认值与 ColorScheme 决定。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = AppSizes.skeletonLine,
    this.radius = AppSizes.skeletonLine / 2,
    this.semanticLabel,
  });

  final double width;
  final double height;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? AppStrings.loading,
      child: SizedBox(
        width: width,
        height: height,
        child: const Center(child: M3ELoadingIndicator()),
      ),
    );
  }
}
