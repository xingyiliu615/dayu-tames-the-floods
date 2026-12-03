// 全站顶栏：M3E flexible 顶栏（官方组件库）+ 文本缩放上限。
//
// M3E 1.2.3 的 flexible 标题带（largeFlexible / mediumFlexible）是固定高度，
// 系统字体放大到 200% 时标题会溢出。这里用官方
// `MediaQuery.withClampedTextScaling` 只限制顶栏内部的缩放：
// - largeFlexible：1.0（标题带最窄，放大即溢出）；
// - mediumFlexible：1.2（实测 2.0 下仍溢出）；
// - small：不限制（2.0 下不溢出）。
// 页面正文仍完全遵循系统字体缩放。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar._(this._bar, this._maxTextScale);

  final M3EAppBar _bar;
  final double _maxTextScale;

  factory AppTopBar.largeFlexible({
    required String title,
    List<Widget>? actions,
    Widget? leading,
    bool automaticallyImplyLeading = false,
  }) => AppTopBar._(
    M3EAppBar.top(
      titleText: title,
      variant: M3EAppBarVariant.largeFlexible,
      automaticallyImplyLeading: false,
      leading: leading ?? (automaticallyImplyLeading ? const BackButton() : null),
      actions: actions,
    ),
    1.0,
  );

  factory AppTopBar.mediumFlexible({
    required String title,
    List<Widget>? actions,
    Widget? leading,
    bool automaticallyImplyLeading = false,
  }) => AppTopBar._(
    M3EAppBar.top(
      titleText: title,
      variant: M3EAppBarVariant.mediumFlexible,
      automaticallyImplyLeading: false,
      leading: leading ?? (automaticallyImplyLeading ? const BackButton() : null),
      actions: actions,
    ),
    1.2,
  );

  factory AppTopBar.small({
    required String title,
    List<Widget>? actions,
    Widget? leading,
    bool automaticallyImplyLeading = false,
  }) => AppTopBar._(
    M3EAppBar.top(
      titleText: title,
      variant: M3EAppBarVariant.small,
      automaticallyImplyLeading: false,
      leading: leading ?? (automaticallyImplyLeading ? const BackButton() : null),
      actions: actions,
    ),
    2.0,
  );

  @override
  Size get preferredSize => _bar.preferredSize;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: _bar,
    );
  }
}
