// 统计指标卡：标签 + 等宽金额 + 单位，可点击。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/amount_text.dart';
import 'package:water_widget/widgets/common_card.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.onTap,
    this.amountStyle,
    this.semanticLabel,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final VoidCallback? onTap;
  final TextStyle? amountStyle;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final valueLabel = unit == null ? value : '$value$unit';

    return CommonCard(
      onTap: onTap,
      semanticLabel: semanticLabel ?? '$label，$valueLabel',
      padding: AppSpacing.metricPadding,
      minHeight: AppSizes.metricMinHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: AppSizes.iconSm,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                AmountText(
                  amount: value,
                  style: amountStyle ?? theme.textTheme.titleLarge,
                ),
                if (unit != null) ...[
                  const SizedBox(width: AppSpacing.xxs),
                  Text(
                    unit!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
