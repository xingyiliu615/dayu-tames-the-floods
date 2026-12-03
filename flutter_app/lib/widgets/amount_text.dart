// 金额/数字：官方 `Text` 静态渲染（F4.5 降级：不再做数字滚动）。
//
// 只保留等宽数字（`FontFeature.tabularFigures`，属于字体特性而非动画/尺寸 token）
// 与「符号小一号」的排版；`animate` 参数为兼容旧调用保留，已无动画。

import 'package:material_ui/material_ui.dart';

/// 金额文本。
class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amount,
    this.symbol = '¥',
    this.style,
    this.color,
    this.semanticLabel,
    this.textAlign,
    this.animate = true,
  });

  final String amount;
  final String symbol;
  final TextStyle? style;
  final Color? color;
  final String? semanticLabel;
  final TextAlign? textAlign;

  /// 兼容旧 API：F4.5 起数字不再滚动。
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final base =
        style ??
        Theme.of(context).textTheme.headlineSmall ??
        const TextStyle();
    final resolved = base
        .copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]);

    return Semantics(
      label: semanticLabel ?? '$symbol$amount',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            if (symbol.isNotEmpty)
              TextSpan(
                text: symbol,
                style: TextStyle(fontSize: (resolved.fontSize ?? 16) * 0.7),
              ),
            TextSpan(text: amount),
          ],
        ),
        style: resolved,
        textAlign: textAlign,
      ),
    );
  }
}
