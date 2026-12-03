// 二级页占位：路由先接通，页面在后续会话替换为正式实现。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class PlaceholderDetailPage extends StatelessWidget {
  const PlaceholderDetailPage({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(
            top: AppSpacing.huge,
            bottom: AppSpacing.xxl,
          ),
          children: [
            EmptyState(
              icon: icon,
              title: AppStrings.placeholderComingSoon,
              message: message,
            ),
          ],
        ),
      ),
    );
  }
}
