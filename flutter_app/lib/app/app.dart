// 应用根：主题（动态取色/纯黑/种子色）、系统栏、路由与外壳。
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/app_routes.dart';
import 'package:water_widget/app/app_shell.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/theme.dart';

class WaterWidgetApp extends ConsumerWidget {
  const WaterWidgetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeControllerProvider);

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final useDynamic = settings.dynamicColor;
        final lightTheme = AppTheme.light(
          seedColor: settings.seedColor,
          dynamicScheme: useDynamic ? lightDynamic : null,
        );
        final darkTheme = AppTheme.dark(
          seedColor: settings.seedColor,
          dynamicScheme: useDynamic ? darkDynamic : null,
          pureBlack: settings.mode == AppThemeMode.black,
        );

        return MaterialApp(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: settings.mode.materialMode,
          themeAnimationDuration: AppDurations.mid,
          themeAnimationCurve: AppCurves.standard,
          routes: AppRoutes.routes,
          onUnknownRoute: AppRoutes.onUnknownRoute,
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            final iconBrightness = brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: iconBrightness,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarIconBrightness: iconBrightness,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarContrastEnforced: false,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          // 启动页是正式外壳；debug 工具从「我的」页进入。
          home: const AppShell(),
        );
      },
    );
  }
}
