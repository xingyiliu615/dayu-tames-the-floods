// 外壳内页面与悬浮底栏的间距。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/theme/app_tokens.dart';

/// 底部导航作用域：外壳在窄屏（悬浮底栏可见）时包住三个页签，页面据此预留底部间距。
///
/// - [pageBottom]：页面底部内边距 = 底栏占位高度（栏高 + 外边距 + 安全区），
///   与外壳回填给页面的 `MediaQuery.padding.bottom` 一致。
/// - [scrollBottom]：列表自身再让出的底部留白 = [pageBottom] + 8dp，滚到底时最后一项
///   停在悬浮底栏上沿之上。
///
/// 两者都由 [AppSpacing] 计算，外壳只传一个值，避免两处算式漂移。
class NavBarScope extends InheritedWidget {
  const NavBarScope({
    super.key,
    required this.pageBottom,
    required this.scrollBottom,
    required super.child,
  });

  /// 页面底部内边距（含系统安全区）。独立方法名避免与 LayoutBuilder 的同名属性混淆。
  static double pageBottomOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<NavBarScope>();
    if (scope != null) return scope.pageBottom;
    // 不在外壳内（二级页、独立页面）时只避开系统手势区。
    return MediaQuery.maybePaddingOf(context)?.bottom ?? 0;
  }

  /// 列表底部额外留白（不在外壳内时只避开系统手势区）。
  static double scrollBottomOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavBarScope>()?.scrollBottom ??
      (MediaQuery.maybePaddingOf(context)?.bottom ?? 0);

  /// 作为底部内边距使用：内容永不被悬浮底栏遮挡。
  static EdgeInsets pagePaddingOf(BuildContext context) =>
      EdgeInsets.only(bottom: pageBottomOf(context));

  /// 作为列表内边距使用：在页面内边距之外再让出 8dp。
  static EdgeInsets scrollPaddingOf(BuildContext context) =>
      EdgeInsets.only(bottom: scrollBottomOf(context));

  final double pageBottom;
  final double scrollBottom;

  @override
  bool updateShouldNotify(NavBarScope oldWidget) =>
      oldWidget.pageBottom != pageBottom ||
      oldWidget.scrollBottom != scrollBottom;
}
