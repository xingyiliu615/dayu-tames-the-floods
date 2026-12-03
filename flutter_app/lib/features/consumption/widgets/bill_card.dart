// 单笔接水消费：金额/水量（原生格式化）+ 可展开支付明细。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/consumption/consumption_state.dart';
import 'package:water_widget/l10n/strings_consumption.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class BillCard extends StatefulWidget {
  const BillCard({
    super.key,
    required this.bill,
    required this.detail,
    required this.onEnsurePayment,
    required this.onRetryPayment,
  });

  final BillRecord bill;
  final BillDetailState? detail;
  final Future<void> Function() onEnsurePayment;
  final Future<void> Function() onRetryPayment;

  @override
  State<BillCard> createState() => _BillCardState();
}

class _BillCardState extends State<BillCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final detail = widget.detail;
    final payment = detail?.payment;
    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.bill.title, style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      widget.bill.timeText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              if (payment != null)
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        payment.paymentText,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                      if (payment.waterText.isNotEmpty)
                        Text(
                          '${ConsumptionStrings.waterLabel} ${payment.waterText}',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                )
              else if (detail?.error.isNotEmpty == true)
                Text(
                  ConsumptionStrings.paymentUnavailable,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                )
              else
                Text(
                  ConsumptionStrings.paymentLoading,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              TextButton(
                onPressed: () {
                  setState(() => _expanded = !_expanded);
                  if (_expanded) widget.onEnsurePayment();
                },
                child: Text(
                  _expanded
                      ? ConsumptionStrings.detailsClose
                      : ConsumptionStrings.detailsOpen,
                ),
              ),
              if (detail?.error.isNotEmpty == true)
                TextButton(
                  onPressed: () => widget.onRetryPayment(),
                  child: const Text(ConsumptionStrings.paymentRetry),
                ),
            ],
          ),
          if (_expanded) _details(context, detail),
        ],
      ),
    );
  }

  Widget _details(BuildContext context, BillDetailState? detail) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (detail == null || detail.loading) {
      return Text(
        ConsumptionStrings.detailsLoading,
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      );
    }
    if (detail.error.isNotEmpty) {
      return Text(
        detail.error,
        style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
      );
    }
    final payment = detail.payment;
    if (payment == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              ConsumptionStrings.totalLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              payment.paymentText,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (payment.parts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxs),
            child: Text(
              ConsumptionStrings.noCharge,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final part in payment.parts)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxs),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    part.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(part.value, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
      ],
    );
  }
}
