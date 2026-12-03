// 设计 token。数值来源见 docs/design-spec.md（FlClash v0.9.5 / prism_ui）。
// Portions derived from FlClash (GPL-3.0, https://github.com/concord-net/FlClash)
// and its prism_ui design system. See NOTICE.
import 'package:material_ui/material_ui.dart';

/// 间距刻度：4dp 网格（FlClash `prism_ui/lib/metrics.dart`）。
abstract final class AppSpacing {
  static const double none = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double giant = 48;

  /// 页面水平边距：<400dp 为 16，否则 20（`ListInsets.compact/regular/wide`）。
  static const double pageCompact = 16;
  static const double pageWide = 20;

  /// 卡片内边距（`baseInfoEdgeInsetsOf` 16；dashboard 移动端 20×18）。
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
  static const EdgeInsets metricPadding =
      EdgeInsets.symmetric(horizontal: 20, vertical: 18);

  /// 页面分区间距（`infoSectionSpacing = 16`）。
  static const double sectionGap = 16;

  /// 分组标题下间距（`listHeaderGap = 6`）。
  static const double listHeaderGap = 6;

  /// 区块内容与标题之间（`infoSectionContentGap = 8`）。
  static const double sectionContentGap = 8;

  /// 列表行最小高度（FlClash 44dp；本项目按 48dp 触控目标取 56）。
  static const double listRowMinHeight = 56;
  static const double listRowTwoLineMinHeight = 64;
  static const double listLeadingSlot = 24;
  static const double listTitleGap = 16;
  static const double minTouchTarget = 48;

  /// 宽屏内容最大宽度（docs/UI_SPEC.md：600–840dp）。
  static const double contentMaxWidth = 720;

  /// 表单页（登录）内容最大宽度。
  static const double formMaxWidth = 560;

  /// 悬浮底栏（F3）：栏体外侧边距（左/右/下方）与内容间距。
  /// 参考 PiliPlus `floating_navigation_bar.dart` 的「左右贴安全区、底部 8dp + 安全区」方案并加大，
  /// 让其与页面水平边距（16/20）形成同一条视觉基准。
  static const double floatingNavMargin = 16;
  static const double floatingNavGap = 8;

  /// 悬浮底栏栏高（M3 默认 80 过高，取 64 让吸附感更明确）。
  static const double floatingNavHeight = 64;

  /// 悬浮底栏占用高度 = 栏高 + 外侧边距 + 系统手势区。
  static double floatingNavExtent(double bottomInset) =>
      floatingNavHeight + floatingNavMargin + bottomInset;

  /// 悬浮底栏存在时，页面滚动内容必须预留的底部内边距。
  static double floatingNavPageBottom(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    return floatingNavExtent(media?.padding.bottom ?? 0) + floatingNavGap;
  }

  static EdgeInsets pageOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return EdgeInsets.symmetric(
      horizontal: width > 402 ? pageWide : pageCompact,
    );
  }

  static double widthOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width > 402 ? pageWide : pageCompact;
}

/// 响应式断点（docs/UI_SPEC.md：宽屏用 NavigationRail，内容最大宽度约 600–840）。
abstract final class AppBreakpoints {
  /// 达到该宽度改用 NavigationRail。
  static const double wide = 600;
}

/// 圆角刻度（FlClash `AppCorner`），一律配合连续圆角形状使用。
abstract final class AppCorner {
  static const double none = 0;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;

  /// 悬浮底栏圆角（F3）：28，与 `RoundedSuperellipseBorder` 组合。
  static const double floatingNav = 28;
  static const double listGroup = 26;
  static const double alert = 34;
  static const double full = 1000;

  /// 按最短边收缩，避免小尺寸控件出现半圆以上的圆角。
  static double fit(double shortestSide) {
    final limit = shortestSide / 3;
    for (final value in [xxl, xl, lg, md, sm, xs]) {
      if (limit >= value) return value;
    }
    return none;
  }
}

abstract final class AppRadius {
  static const BorderRadius none = BorderRadius.zero;
  static const BorderRadius xs = BorderRadius.all(Radius.circular(AppCorner.xs));
  static const BorderRadius sm = BorderRadius.all(Radius.circular(AppCorner.sm));
  static const BorderRadius md = BorderRadius.all(Radius.circular(AppCorner.md));
  static const BorderRadius lg = BorderRadius.all(Radius.circular(AppCorner.lg));
  static const BorderRadius xl = BorderRadius.all(Radius.circular(AppCorner.xl));
  static const BorderRadius xxl =
      BorderRadius.all(Radius.circular(AppCorner.xxl));
  static const BorderRadius floatingNav =
      BorderRadius.all(Radius.circular(AppCorner.floatingNav));
  static const BorderRadius card = md;
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(AppCorner.xxl),
  );
  static const BorderRadius dialog =
      BorderRadius.all(Radius.circular(AppCorner.alert));
  static const BorderRadius full =
      BorderRadius.all(Radius.circular(AppCorner.full));

  static BorderRadius all(double corner) => BorderRadius.circular(corner);
}

/// 连续圆角（超椭圆）形状。FlClash 全应用统一用 `RoundedSuperellipseBorder`。
abstract final class AppShape {
  static const RoundedSuperellipseBorder none = RoundedSuperellipseBorder();
  static const RoundedSuperellipseBorder xs =
      RoundedSuperellipseBorder(borderRadius: AppRadius.xs);
  static const RoundedSuperellipseBorder sm =
      RoundedSuperellipseBorder(borderRadius: AppRadius.sm);
  static const RoundedSuperellipseBorder md =
      RoundedSuperellipseBorder(borderRadius: AppRadius.md);
  static const RoundedSuperellipseBorder lg =
      RoundedSuperellipseBorder(borderRadius: AppRadius.lg);
  static const RoundedSuperellipseBorder xl =
      RoundedSuperellipseBorder(borderRadius: AppRadius.xl);
  static const RoundedSuperellipseBorder xxl =
      RoundedSuperellipseBorder(borderRadius: AppRadius.xxl);
  static const RoundedSuperellipseBorder floatingNav =
      RoundedSuperellipseBorder(borderRadius: AppRadius.floatingNav);
  static const RoundedSuperellipseBorder card = md;
  static const RoundedSuperellipseBorder sheetTop =
      RoundedSuperellipseBorder(borderRadius: AppRadius.sheetTop);
  static const RoundedSuperellipseBorder dialog =
      RoundedSuperellipseBorder(borderRadius: AppRadius.dialog);
  static const RoundedSuperellipseBorder full =
      RoundedSuperellipseBorder(borderRadius: AppRadius.full);

  static RoundedSuperellipseBorder all(double corner) =>
      RoundedSuperellipseBorder(borderRadius: AppRadius.all(corner));

  static RoundedSuperellipseBorder of(BorderRadius radius) =>
      RoundedSuperellipseBorder(borderRadius: radius);
}

/// 动效时长（FlClash `metrics.dart` / `motion.dart`）。
abstract final class AppDurations {
  static const Duration instant = Duration.zero;
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration mid = Duration(milliseconds: 200);
  static const Duration tab = Duration(milliseconds: 220);

  /// 同级目的地（底部导航）的 FadeThrough 转场：M3 推荐 300ms，不超出预算。
  static const Duration page = Duration(milliseconds: 300);
  static const Duration common = Duration(milliseconds: 300);
  static const Duration dialog = Duration(milliseconds: 404);
  static const Duration skeleton = Duration(milliseconds: 1600);
}

/// MD3 标准曲线 + 本文档使用的单条曲线。
abstract final class AppCurves {
  static const Curve standard = Cubic(0.2, 0, 0, 1);
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0, 0.8, 0.15);
  static const Curve easeOutCubic = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve overshoot = Curves.easeOutBack;
}

/// 透明度 token（FlClash 状态层/分隔线/遮罩）。
abstract final class AppOpacity {
  static const double disabled = 0.38;
  static const double divider = 0.14;
  static const double pressed = 0.10;
  static const double hover = 0.04;
  static const double focus = 0.12;
  static const double scrim = 0.32;
  static const double selection = 0.24;
}

/// 组件尺寸（全部来自 FlClash 设计系统或 48dp 无障碍下限）。
abstract final class AppSizes {
  static const double iconSm = 16;
  static const double icon = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;
  static const double emptyIcon = 72;

  static const double chipHeight = 28;
  static const double chipGap = 6;

  static const double sheetHandleWidth = 28;
  static const double sheetHandleHeight = 4;
  static const double sheetHandleTop = 6;
  static const double sheetHeaderGap = 8;
  static const double sheetDefaultInitial = 0.56;
  static const double sheetDefaultMax = 0.9;
  static const double sheetDefaultMin = 0.32;

  static const double dialogWidth = 348;
  static const double dialogContentMaxWidth = 300;

  /// 弹窗内可滚动内容最大高度（更新说明、长文案）。
  static const double dialogScrollMax = 320;

  /// 登录页图形验证码图片高度（与原 LoginScreen 的 76dp 视觉近似，取 4dp 网格）。
  static const double captchaHeight = 72;

  /// 主题色板单个选项宽度。
  static const double seedOptionWidth = 72;

  static const double cardMinHeight = 64;
  static const double metricMinHeight = 112;
  static const double skeletonLine = 12;
  static const double emptyMaxWidth = 320;
  static const double emptyIllustration = 160;
  static const double emptyCompactIllustration = 120;

  static const double dividerThickness = 1;
  static const double focusRingWidth = 2;
  static const double progressStroke = 2;
  static const double navigationBarHeight = 80;
  static const double amountSymbolScale = 0.62;
}
