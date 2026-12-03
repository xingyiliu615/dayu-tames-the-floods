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
          // 中文本地化：时间选择器、返回/关闭按钮等系统组件不再显示英文。
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('zh', 'CN')],
          locale: const Locale('zh', 'CN'),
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
          // 启动即进入正式外壳；应用内没有调试入口。
          home: const AppShell(),
        );
      },
    );
  }
}
