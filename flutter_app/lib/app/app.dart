// 应用根部：主题（动态取色/纯黑/种子色）、系统栏、路由、启动门禁与应用外壳。
//
// 启动流程（F2）：原生 SplashScreen → Flutter 首帧 → 读取本机同意记录
//   ├─ 无记录 / 版本落后 → 使用须知页（全屏）→ 同意 → 欢迎/登录引导页 → 进入应用外壳
//   └─ 记录有效 → 直接进入应用外壳
//
// 未同意阶段只构建使用须知页（或欢迎页），**不构建 AppShell**：因此首页/我的/任务页的
// provider 都不会被创建，更新检查、设备同步、登录状态检查等网络请求一个都不会发出。
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/app_routes.dart';
import 'package:water_widget/app/app_shell.dart';
import 'package:water_widget/features/legal/legal_gate.dart';
import 'package:water_widget/features/legal/usage_notice_page.dart';
import 'package:water_widget/features/legal/welcome_page.dart';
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
          home: const AppGate(),
        );
      },
    );
  }
}

/// 启动门禁：按同意状态在「使用须知」「欢迎/登录引导」「应用外壳」之间切换。
class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stage = ref.watch(legalGateProvider.select((state) => state.stage));
    return switch (stage) {
      LegalStage.loading => const _GateLoading(),
      LegalStage.notice => const UsageNoticePage(),
      LegalStage.welcome => const WelcomePage(),
      LegalStage.agreed => const AppShell(),
    };
  }
}

/// 读取本机同意记录期间的过渡画面（同步读取，通常只有 1 帧）。
class _GateLoading extends StatelessWidget {
  const _GateLoading();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: AppStrings.loading,
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}
