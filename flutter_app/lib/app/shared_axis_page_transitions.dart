// F4：二级页 SharedAxis 转场（官方 animations 3.0.0）+ 预测性返回保持。
//
// 背景：Flutter 的预测性返回跟手预览只由 `PredictiveBackPageTransitionsBuilder`
// 内置的私有 observer 提供；把安卓的 PageTransitionsBuilder 换成
// `SharedAxisPageTransitionsBuilder` 会静默丢掉跟手预览。这里用**公开 API**
// 补一个转发器：`WidgetsBindingObserver.handleStartBackGesture` 等回调把系统
// back 手势进度转发给 `PageRoute`（framework 的 `routes.dart` 就是这么做），
// 于是 route.animation 会跟手变化，而 SharedAxisTransition 正是由它驱动的。
// 视觉与 Android 16 的 shared-element 规范不同（是 SharedAxis 跟手），但保留了
// 「手势跟手 + 可取消」的预测性返回语义，并且没有复制 framework 私有实现。
import 'package:animations/animations.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/motion.dart';

class AppSharedAxisPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppSharedAxisPageTransitionsBuilder({
    this.transitionType = SharedAxisTransitionType.horizontal,
  });

  final SharedAxisTransitionType transitionType;

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _PredictiveBackForwarder(
      route: route,
      child: SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: transitionType,
        fillColor: Theme.of(context).canvasColor,
        child: child,
      ),
    );
  }
}

/// 把系统 back 手势转发给所在 [PageRoute]，让 route.animation 跟手驱动 SharedAxis。
class _PredictiveBackForwarder extends StatefulWidget {
  const _PredictiveBackForwarder({required this.route, required this.child});

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_PredictiveBackForwarder> createState() =>
      _PredictiveBackForwarderState();
}

class _PredictiveBackForwarderState extends State<_PredictiveBackForwarder>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _enabled => widget.route.isCurrent && widget.route.popGestureEnabled;

  // framework 的约定：start 返回 true 表示本 route 接管这次手势。
  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent || !_enabled) return false;
    widget.route.handleStartBackGesture(progress: _progressOf(backEvent));
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!widget.route.isCurrent) return;
    widget.route.handleUpdateBackGestureProgress(
      progress: _progressOf(backEvent),
    );
  }

  @override
  void handleCancelBackGesture() {
    widget.route.handleCancelBackGesture();
  }

  @override
  void handleCommitBackGesture() {
    widget.route.handleCommitBackGesture();
  }

  /// 与 framework 的 PredictiveBackPageTransitionsBuilder 相同的映射。
  static double _progressOf(PredictiveBackEvent event) =>
      (1 - event.progress).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) => widget.child;
}
