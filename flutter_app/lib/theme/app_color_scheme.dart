// 配色：种子色 / 动态取色 / 纯黑深色 / 状态色。
// Portions derived from FlClash (GPL-3.0) `prism_ui/lib/color.dart`. See NOTICE.
import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  /// 默认种子色：青蓝。
  static const Color seed = Color(0xFF0097A7);

  /// F6 Logo 的旧纸色底；P15 起图标改为深蓝海浪水滴，保留常量供旧引用兼容。
  static const Color logoPaper = Color(0xFFF4EFE3);

  /// P15 品牌色：取自用户提供的 seigaiha 水滴 SVG。
  static const Color logoNavy = Color(0xFF0A1B3D);
  static const Color logoWave = Color(0xFF2B7BF0);
  static const Color logoFoam = Color(0xFFEAF4FF);

  /// 可选主题色（外观设置用）。
  static const List<Color> seeds = [
    seed,
    Color(0xFF3F51B5),
    Color(0xFF7B1FA2),
    Color(0xFFC2185B),
    Color(0xFFE64A19),
    Color(0xFF388E3C),
    Color(0xFF455A64),
  ];

  /// FlClash 固定绿色/橙色状态盘（不随种子色变化），保证 warning 与 error 可区分。
  static const Color successLight = Color(0xFF2E7D32);
  static const Color successDark = Color(0xFF81C784);
  static const Color successContainerLight = Color(0xFFC8E6C9);
  static const Color successContainerDark = Color(0xFF1B5E20);
  static const Color onSuccessContainerLight = Color(0xFF1B5E20);
  static const Color onSuccessContainerDark = Color(0xFFC8E6C9);

  static const Color warningLight = Color(0xFF8A5300);
  static const Color warningDark = Color(0xFFFFB74D);
  static const Color warningContainerLight = Color(0xFFFFE0B2);
  static const Color warningContainerDark = Color(0xFF5D3A00);
  static const Color onWarningContainerLight = Color(0xFF5D3A00);
  static const Color onWarningContainerDark = Color(0xFFFFE0B2);
}

/// 从种子色或动态取色生成完整 ColorScheme；纯黑只改 surface 系。
ColorScheme buildColorScheme({
  Color seedColor = AppColors.seed,
  required Brightness brightness,
  ColorScheme? dynamicScheme,
  bool pureBlack = false,
}) {
  final base =
      dynamicScheme ??
      ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      );
  return pureBlack ? base.toPureBlack() : base;
}

extension AppPureBlackScheme on ColorScheme {
  /// 纯黑深色：surface 置黑，其余 surface 层级按原 tone 下移（FlClash `toPureBlack`）。
  ColorScheme toPureBlack() {
    if (brightness != Brightness.dark) return this;
    Color lower(Color color, double shift) {
      final hsl = HSLColor.fromColor(color);
      final lightness = (hsl.lightness - shift).clamp(0.0, 1.0);
      return hsl.withLightness(lightness).toColor();
    }

    const shift = 0.04;
    return copyWith(
      surface: Colors.black,
      surfaceDim: Colors.black,
      surfaceContainerLowest: Colors.black,
      surfaceContainerLow: lower(surfaceContainerLow, shift * 0.5),
      surfaceContainer: lower(surfaceContainer, shift),
      surfaceContainerHigh: lower(surfaceContainerHigh, shift * 1.25),
      surfaceContainerHighest: lower(surfaceContainerHighest, shift * 1.5),
      surfaceBright: lower(surfaceBright, shift * 1.75),
    );
  }
}

/// FlClash 的状态色不是 Material 角色，用 ThemeExtension 注入，组件里不写死颜色。
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
  });

  factory AppStatusColors.fromBrightness(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return AppStatusColors(
      success: dark ? AppColors.successDark : AppColors.successLight,
      onSuccess: dark ? Colors.black : Colors.white,
      successContainer: dark
          ? AppColors.successContainerDark
          : AppColors.successContainerLight,
      onSuccessContainer: dark
          ? AppColors.onSuccessContainerDark
          : AppColors.onSuccessContainerLight,
      warning: dark ? AppColors.warningDark : AppColors.warningLight,
      onWarning: dark ? Colors.black : Colors.white,
      warningContainer: dark
          ? AppColors.warningContainerDark
          : AppColors.warningContainerLight,
      onWarningContainer: dark
          ? AppColors.onWarningContainerDark
          : AppColors.onWarningContainerLight,
    );
  }

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  static AppStatusColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppStatusColors>() ??
        AppStatusColors.fromBrightness(theme.brightness);
  }

  @override
  AppStatusColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
  }) {
    return AppStatusColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    );
  }

  @override
  AppStatusColors lerp(AppStatusColors? other, double t) {
    if (other == null) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
    );
  }
}
