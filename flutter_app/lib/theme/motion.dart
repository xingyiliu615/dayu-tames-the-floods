// F4：全应用动效 token（时长 / 曲线 / 降级规则）。
//
// 数值来源：Material 3 motion tokens（m3.material.io/styles/motion）与
// docs/design-spec.md §2；M3 Expressive 曲线与弹簧 token 见 SDK
// `material_ui` 1.12.0 的 `generated/motion_defaults_m3e.g.dart`（BSD-3-Clause）。
//
// 规则（AGENTS §F/G）：单次页面转场 ≤300ms、微交互 ≤200ms、静止页面无动画；
// 页面与组件不得自己写死时长/曲线，一律引用本文件，并用 [AppMotion.resolve]
// 在系统「移除动画」时退化为 0ms。
import 'package:flutter/widgets.dart';

abstract final class AppMotion {
  // ============================ 时长 ============================
  static const Duration instant = Duration.zero;

  /// 按压 / 退出等微交互。
  static const Duration fast = Duration(milliseconds: 150);

  /// 一般状态切换（底栏指示器、开关、颜色过渡）。
  static const Duration mid = Duration(milliseconds: 200);

  /// 数值过渡（F4）：只在数值变化时播放一次。
  static const Duration number = Duration(milliseconds: 250);

  /// 通用动效（M3 standard 300ms）。
  static const Duration common = Duration(milliseconds: 300);

  /// 二级页转场（SharedAxis）与页签转场；预算上限 300ms。
  static const Duration page = Duration(milliseconds: 300);

  /// 页签 FadeThrough 的旧 token（保留兼容，值见 F3 决定 D86）。
  static const Duration tab = Duration(milliseconds: 220);

  /// 弹窗进场（prism_ui / FlClash Alert 404ms）。
  static const Duration dialog = Duration(milliseconds: 404);

  /// 骨架屏脉冲周期；只在加载时运行。
  static const Duration skeleton = Duration(milliseconds: 1600);

  /// F4 设备启动/停止按钮形状变形：250–350ms 预算内取 300ms。
  static const Duration morph = Duration(milliseconds: 300);

  /// 波浪进度一个完整波形周期；只在可见且进行中时运行。
  static const Duration wave = Duration(milliseconds: 1500);

  /// 设备列表插入/移除（AnimatedList）。
  static const Duration list = Duration(milliseconds: 250);

  // ============================ 曲线 ============================
  /// M3 standard：`Cubic(0.2, 0, 0, 1)`。
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  /// M3 emphasized（= eased emphasized decelerate）：`Cubic(0.05, 0.7, 0.1, 1)`。
  static const Curve emphasized = Cubic(0.05, 0.7, 0.1, 1);

  /// 兼容旧名（docs/design-spec.md §2 的 `emphasizedDecelerate`）。
  static const Curve emphasizedDecelerate = emphasized;

  static const Curve emphasizedAccelerate = Cubic(0.3, 0, 0.8, 0.15);
  static const Curve linear = Curves.linear;
  static const Curve easeInOut = Curves.easeInOut;
  static const Curve easeOutCubic = Curves.easeOutCubic;
  static const Curve overshoot = Curves.easeOutBack;

  // ============================ 降级规则 ============================

  /// 系统是否开启了「移除动画」（Android 开发者选项 / 无障碍）。
  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  /// 动效是否需要播放：既要系统允许动画，也要 Ticker 处于开启状态。
  ///
  /// [TickerMode] 关闭发生在页签被 [IndexedStack] 隐藏时（F3）；隐藏页的
  /// 动画必须停止，不能靠「用户看不见」继续耗电（AGENTS §F）。
  static bool enabled(BuildContext context) =>
      !reduced(context) && TickerMode.valuesOf(context).enabled;

  /// 把 token 时长换算成实际时长：系统「移除动画」时为 0。
  static Duration resolve(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}

/// 旧 API 名，保留以免 F1–F3 的调用点与测试大面积改动；值全部转发到 [AppMotion]。
abstract final class AppDurations {
  static const Duration instant = AppMotion.instant;
  static const Duration fast = AppMotion.fast;
  static const Duration mid = AppMotion.mid;
  static const Duration number = AppMotion.number;
  static const Duration common = AppMotion.common;
  static const Duration page = AppMotion.page;
  static const Duration tab = AppMotion.tab;
  static const Duration dialog = AppMotion.dialog;
  static const Duration skeleton = AppMotion.skeleton;
  static const Duration morph = AppMotion.morph;
  static const Duration wave = AppMotion.wave;
  static const Duration list = AppMotion.list;
}

/// 旧 API 名，保留兼容；值全部转发到 [AppMotion]。
abstract final class AppCurves {
  static const Curve standard = AppMotion.standard;
  static const Curve emphasized = AppMotion.emphasized;
  static const Curve emphasizedDecelerate = AppMotion.emphasizedDecelerate;
  static const Curve emphasizedAccelerate = AppMotion.emphasizedAccelerate;
  static const Curve easeOutCubic = AppMotion.easeOutCubic;
  static const Curve easeInOut = AppMotion.easeInOut;
  static const Curve overshoot = AppMotion.overshoot;
}
