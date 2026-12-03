// 路由表：与 FlClash 一致（MaterialApp + Navigator.push + MaterialPageRoute），
// 不引入 go_router；预测性返回手势由 AppTheme 的 PredictiveBackPageTransitionsBuilder 提供。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/placeholder_detail_page.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/widgets/widgets.dart';

abstract final class AppRoutes {
  static const String quotaDetail = '/quota-detail';
  static const String consumption = '/consumption';
  static const String addDevice = '/add-device';

  /// 供 `MaterialApp.routes` 使用；`/` 由 `home` 提供。
  static Map<String, WidgetBuilder> get routes => <String, WidgetBuilder>{
        quotaDetail: (_) => const PlaceholderDetailPage(
              title: AppStrings.quotaDetailTitle,
              message: AppStrings.quotaDetailMessage,
              icon: Icons.account_balance_wallet_outlined,
            ),
        consumption: (_) => const PlaceholderDetailPage(
              title: AppStrings.consumptionTitle,
              message: AppStrings.consumptionMessage,
              icon: Icons.receipt_long_outlined,
            ),
        addDevice: (_) => const PlaceholderDetailPage(
              title: AppStrings.addDeviceTitle,
              message: AppStrings.addDeviceMessage,
              icon: Icons.add_circle_outline,
            ),
      };

  static Route<void> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.routeNotFound)),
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

  static Future<void> openQuotaDetail(BuildContext context) =>
      Navigator.of(context).pushNamed(quotaDetail);

  static Future<void> openConsumption(BuildContext context) =>
      Navigator.of(context).pushNamed(consumption);

  static Future<void> openAddDevice(BuildContext context) =>
      Navigator.of(context).pushNamed(addDevice);
}
