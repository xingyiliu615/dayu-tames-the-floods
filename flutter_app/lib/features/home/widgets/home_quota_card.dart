// 首页额度卡（hero）：额度大字 + 钱包/积分构成 + 只读脱敏账号标签，整卡进入额度详情。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/theme/app_typography.dart';
import 'package:water_widget/widgets/widgets.dart';

class HomeQuotaCard extends StatelessWidget {
  const HomeQuotaCard({
    super.key,
    required this.dashboard,
    required this.maskedAccount,
    required this.onTap,
  });

  final DashboardSummary dashboard;
  final String maskedAccount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final amount = dashboard.scoreTitle;
    final composition =
        dashboard.hasAccount ? dashboard.scoreSubtitle : AppStrings.quotaUnavailable;
    final account = maskedAccount.isNotEmpty
        ? maskedAccount
        : dashboard.accountTitle.isNotEmpty
            ? dashboard.accountTitle
            : '—';

    return CommonCard(
      onTap: onTap,
      semanticLabel: '${AppStrings.quotaLabel} $amount，${AppStrings.quotaOpenDetail}',
      color: scheme.surfaceContainerHigh,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.quotaLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: AppSizes.icon,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AmountText(
            amount: amount,
            symbol: '',
            style: AppTypography.heroAmount(theme.textTheme),
            semanticLabel: '${AppStrings.quotaLabel} $amount',
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            composition,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                AppStrings.quotaAccountLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              StatusChip(
                label: account,
                semanticLabel:
                    '${AppStrings.quotaAccountLabel} $account，${AppStrings.quotaAccountReadOnly}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
