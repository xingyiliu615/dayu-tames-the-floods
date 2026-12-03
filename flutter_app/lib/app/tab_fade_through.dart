// 页签切换的 FadeThrough 转场（M3 同级目的地推荐）。
//
// 与 animations 包的 `PageTransitionSwitcher` 不同：这里**不按 key 替换子树**，
// 页面始终挂在同一个 `IndexedStack` 上（State、滚动位置、已加载数据都保留），
// 只对内容区做「淡出 → 在 40% 处换页 → 淡入并放大」的外观动画。
import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

/// 页签容器：内容由 [childBuilder] 按当前显示的下标构建，切换时只换下标。
///
/// - 页面保持存活：`IndexedStack` 的 index 变化不会重建子树。
/// - 动画只在切换瞬间运行；结束后无 Ticker。
/// - [disableAnimations]（系统「移除动画」）为真时立即切换，不产生任何过渡帧。
class TabFadeThrough extends StatefulWidget {
  const TabFadeThrough({
    super.key,
    required this.index,
    required this.childBuilder,
    required this.duration,
    required this.fillColor,
    this.disableAnimations = false,
  });

  /// 目标页签下标。
  final int index;

  /// 按「当前可见下标」构建内容（通常是 `IndexedStack`）。
  final Widget Function(BuildContext context, int index) childBuilder;

  /// 单次转场总时长（≤300ms）。
  final Duration duration;

  /// 转场期间填充色（避免透出下层页面）。
  final Color fillColor;

  /// 系统已关闭动画。
  final bool disableAnimations;

  @override
  State<TabFadeThrough> createState() => _TabFadeThroughState();
}

class _TabFadeThroughState extends State<TabFadeThrough>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// 当前可见的页签（动画中点才切到 [TabFadeThrough.index]）。
  late int _visibleIndex;

  @override
  void initState() {
    super.initState();
    _visibleIndex = widget.index;
    _controller = AnimationController(
      vsync: this,
      // 一半时长淡出、一半淡入，合计 = 传入时长。
      duration: Duration(milliseconds: widget.duration.inMilliseconds ~/ 2),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(TabFadeThrough oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = Duration(
        milliseconds: widget.duration.inMilliseconds ~/ 2,
      );
    }
    if (widget.index != oldWidget.index) {
      _switchTo(widget.index);
    }
  }

  void _switchTo(int index) {
    if (widget.disableAnimations) {
      _controller.value = 1;
      setState(() => _visibleIndex = index);
      return;
    }
    _controller.stop();
    // 旧内容淡出到 0，再换页并淡入；连点只会重启这一轮，不会堆叠动画。
    _controller.reverse().then((_) {
      if (!mounted) return;
      setState(() => _visibleIndex = widget.index);
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 动画结束后不再需要重绘分离层，但 RepaintBoundary 仍隔离内容区。
    return RepaintBoundary(
      child: FadeThroughTransition(
        animation: _controller,
        secondaryAnimation: kAlwaysDismissedAnimation,
        fillColor: widget.fillColor,
        child: widget.childBuilder(context, _visibleIndex),
      ),
    );
  }
}
