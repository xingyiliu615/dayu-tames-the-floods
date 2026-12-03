// 骨架屏：1600ms 脉冲，颜色取 surfaceContainerHighest；减少动画时静止。
// Portions derived from FlClash (GPL-3.0) `prism_ui/lib/skeleton.dart`. See NOTICE.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';

class LoadingSkeleton extends StatefulWidget {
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
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppDurations.skeleton,
      value: DateTime.now().millisecondsSinceEpoch %
          AppDurations.skeleton.inMilliseconds /
          AppDurations.skeleton.inMilliseconds,
    );
    _opacity = _controller.drive(
      Tween<double>(begin: 0.5, end: 1).chain(
        CurveTween(curve: const SinePulse()),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    final bar = DecoratedBox(
      decoration: ShapeDecoration(
        color: base,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );

    return Semantics(
      container: true,
      label: widget.semanticLabel ?? AppStrings.loading,
      child: ExcludeSemantics(
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: MediaQuery.disableAnimationsOf(context)
              ? bar
              : FadeTransition(opacity: _opacity, child: bar),
        ),
      ),
    );
  }
}

/// 0.75 ± 0.25 的余弦脉冲。
class SinePulse extends Curve {
  const SinePulse();

  @override
  double transformInternal(double t) => 0.5 + 0.5 * math.cos(2 * math.pi * t);
}
