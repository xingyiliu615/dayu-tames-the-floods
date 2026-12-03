// 主题：只保留种子色 / 动态取色 / 纯黑与官方的 ColorScheme、TextTheme、组件默认值。
//
// F4.5：删除对官方组件形状、字号、动效的自定义覆盖（AppShape/AppTypography/
// AppMotion 等），组件外观一律取 Material 3 Expressive 默认值；这里只放
// ColorScheme 角色、状态色扩展与页面转场（SharedAxis）。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/shared_axis_page_transitions.dart';
import 'package:water_widget/theme/app_color_scheme.dart';

abstract final class AppTheme {
  static ThemeData light({
    Color seedColor = AppColors.seed,
    ColorScheme? dynamicScheme,
  }) => build(
    buildColorScheme(
      seedColor: seedColor,
      brightness: Brightness.light,
      dynamicScheme: dynamicScheme,
    ),
  );

  static ThemeData dark({
    Color seedColor = AppColors.seed,
    ColorScheme? dynamicScheme,
    bool pureBlack = false,
  }) => build(
    buildColorScheme(
      seedColor: seedColor,
      brightness: Brightness.dark,
      dynamicScheme: dynamicScheme,
      pureBlack: pureBlack,
    ),
  );

  static ThemeData build(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      extensions: <ThemeExtension<dynamic>>[
        AppStatusColors.fromBrightness(scheme.brightness),
      ],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          // 二级页进入用官方 SharedAxis（300ms），并保留预测性返回手势。
          TargetPlatform.android: AppSharedAxisPageTransitionsBuilder(),
        },
      ),
    );
  }
}
