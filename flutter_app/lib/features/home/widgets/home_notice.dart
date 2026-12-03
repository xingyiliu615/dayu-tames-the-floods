// 首页非致命提示：设备同步失败、未完成用水登录。均由通用卡片组合，不写死颜色。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class HomeWaterLoginNotice extends StatelessWidget {
  const HomeWaterLoginNotice({super.key, required this.onGoToMe});

  final VoidCallback onGoToMe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return CommonCard(
      color: scheme.secondaryContainer,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: AppSizes.icon,
                color: scheme.onSecondaryContainer,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  AppStrings.continueWaterLogin,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppStrings.continueWaterLoginMessage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: scheme.onSecondaryContainer,
              ),
              onPressed: onGoToMe,
              child: const Text(AppStrings.goToMe),
            ),
          ),
        ],
      ),
    );
  }
}
