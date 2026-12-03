// 统计指标卡：标签 + 等宽金额 + 可选单位/次要数值，可点击。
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
    this.secondary,
    this.symbol = '¥',
    this.icon,
    this.onTap,
    this.amountStyle,
    this.semanticLabel,
  });

  final String label;
  final String value;

  /// 尾随单位（如 `元`），显示在金额之后。
  final String? unit;

  /// 次要数值（首页用于水量），显示在金额下方。
  final String? secondary;

  /// 金额前缀符号；数据已自带货币符号时传空字符串。
  final String symbol;

  final IconData? icon;
  final VoidCallback? onTap;
  final TextStyle? amountStyle;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final valueLabel = '${symbol.isEmpty ? '' : symbol}$value${unit ?? ''}';
    final labelText = [
      label,
      valueLabel,
      ?secondary,
    ].join('，');
    final leading = icon == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: Icon(
              icon,
              size: AppSizes.iconSm,
              color: scheme.onSurfaceVariant,
            ),
          );

    return CommonCard(
      onTap: onTap,
      semanticLabel: semanticLabel ?? labelText,
      padding: AppSpacing.metricPadding,
      minHeight: AppSizes.metricMinHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ?leading,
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
                  symbol: symbol,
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
          if (secondary != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              secondary!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
