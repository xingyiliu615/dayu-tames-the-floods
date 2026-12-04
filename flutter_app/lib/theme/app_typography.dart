// 排版工具：只保留「等宽数字」这一字体特性；字号/字重/行高全部继承官方
// Material 3 TextTheme（F4.5：不再自定义 type scale）。
import 'package:material_ui/material_ui.dart';

abstract final class AppTypography {
  /// 金额、计数、指标统一等宽数字。
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
