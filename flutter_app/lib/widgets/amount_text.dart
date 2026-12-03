// 金额/数字：等宽数字（tabular figures），符号随字号缩小，支持语义标签。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/theme/app_typography.dart';

class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amount,
    this.symbol = '¥',
    this.style,
    this.color,
    this.semanticLabel,
    this.textAlign,
  });

  final String amount;
  final String symbol;
  final TextStyle? style;
  final Color? color;
  final String? semanticLabel;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = style ?? theme.textTheme.titleLarge!;
    final effective = AppTypography.tabular(
      base.copyWith(color: color ?? theme.colorScheme.onSurface),
    );
    final symbolStyle = effective.copyWith(
      fontSize: (effective.fontSize ?? 22) * AppSizes.amountSymbolScale,
      fontWeight: FontWeight.w500,
    );

    return Semantics(
      container: true,
      label: semanticLabel ?? '$symbol$amount',
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: symbol, style: symbolStyle),
              TextSpan(text: amount, style: effective),
            ],
          ),
          textAlign: textAlign,
          style: effective,
        ),
      ),
    );
  }
}
