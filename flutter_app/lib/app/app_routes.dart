// 路由表：与 FlClash 一致（MaterialApp + Navigator.push + MaterialPageRoute），
// 不引入 go_router；预测性返回手势由 AppTheme 的 PredictiveBackPageTransitionsBuilder 提供。
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/consumption/consumption_page.dart';
import 'package:water_widget/features/device_add/add_device_page.dart';
import 'package:water_widget/features/device_add/add_device_state.dart';
import 'package:water_widget/features/quota/quota_page.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/widgets/widgets.dart';

abstract final class AppRoutes {
  static const String quotaDetail = '/quota-detail';
  static const String consumption = '/consumption';
  static const String addDevice = '/add-device';

  /// 供 `MaterialApp.routes` 使用；`/` 由 `home` 提供。
  static Map<String, WidgetBuilder> get routes => <String, WidgetBuilder>{
    quotaDetail: (_) => const QuotaPage(),
    consumption: (_) => const ConsumptionPage(),
    addDevice: (_) => const AddDevicePage(),
  };

  static Route<void> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => Scaffold(
        appBar: AppTopBar.small(title: AppStrings.routeNotFound),
        body: SafeArea(
          top: false,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              EmptyState(
                icon: Icons.help_outline,
                title: AppStrings.routeNotFound,
                message: AppStrings.routeNotFoundMessage,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> openQuotaDetail(
    BuildContext context, {
    VoidCallback? onOpenAccounts,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: quotaDetail),
      builder: (_) => QuotaPage(onOpenAccounts: onOpenAccounts),
    ),
  );

  static Future<void> openConsumption(BuildContext context) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: consumption),
          builder: (_) => const ConsumptionPage(),
        ),
      );

  /// 添加设备需要把「已保存/已存在」结果带回首页以刷新设备列表，
  /// 因此使用可返回值的直接 push（命名路由仍保留给深链）。
  static Future<AddDeviceOutcome?> openAddDevice(
    BuildContext context, {
    bool startWithScan = false,
  }) => Navigator.of(context).push<AddDeviceOutcome>(
    MaterialPageRoute<AddDeviceOutcome>(
      settings: const RouteSettings(name: addDevice),
      builder: (_) => AddDevicePage(startWithScan: startWithScan),
    ),
  );
}
