// 金额/数字：等宽数字（tabular figures），符号随字号缩小，支持语义标签。
//
// F4：数值变化时播放一次数字过渡（250ms，M3 emphasized），首次出现与文案
// 非数值（如 `--`、`¥12.34 起`）不播放；系统「移除动画」时立即变成新值。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/theme/app_typography.dart';

class AmountText extends StatefulWidget {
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

  /// 数值变化时是否播放一次过渡（默认开启）。
  final bool animate;

  @override
  State<AmountText> createState() => _AmountTextState();
}

class _AmountTextState extends State<AmountText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  _ParsedAmount? _from;
  _ParsedAmount? _to;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.number,
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1;
      _from = _to = null;
    }
  }

  @override
  void didUpdateWidget(AmountText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amount == widget.amount) return;
    // 若上一次过渡还没结束，从「当前显示的值」继续，而不是跳回旧起点；
    // 否则以旧文案为起点。
    final shown = _controller.isAnimating ? _currentAmount() : oldWidget.amount;
    final from = _parse(shown) ?? _parse(oldWidget.amount);
    final to = _parse(widget.amount);
    if (!widget.animate ||
        from == null ||
        to == null ||
        from.value == to.value ||
        MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 1;
      _from = _to = null;
      return;
    }
    _from = from;
    _to = to;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _currentAmount() {
    final from = _from;
    final to = _to;
    if (from == null || to == null || _controller.value >= 1) {
      return widget.amount;
    }
    final t = AppMotion.emphasizedDecelerate.transform(_controller.value);
    final value = from.value + (to.value - from.value) * t;
    return '${to.prefix}${value.toStringAsFixed(to.decimals)}${to.suffix}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = widget.style ?? theme.textTheme.titleLarge!;
    final effective = AppTypography.tabular(
      base.copyWith(color: widget.color ?? theme.colorScheme.onSurface),
    );
    final symbolStyle = effective.copyWith(
      fontSize: (effective.fontSize ?? 22) * AppSizes.amountSymbolScale,
      fontWeight: FontWeight.w500,
    );

    return Semantics(
      container: true,
      label: widget.semanticLabel ?? '${widget.symbol}${widget.amount}',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Text.rich(
            TextSpan(
              children: [
                TextSpan(text: widget.symbol, style: symbolStyle),
                TextSpan(text: _currentAmount(), style: effective),
              ],
            ),
            textAlign: widget.textAlign,
            style: effective,
          ),
        ),
      ),
    );
  }
}

/// 把「¥12.34」「1,024」之类拆成前缀 + 数值 + 后缀；不是纯数值时返回 null。
class _ParsedAmount {
  const _ParsedAmount({
    required this.prefix,
    required this.suffix,
    required this.value,
    required this.decimals,
  });

  final String prefix;
  final String suffix;
  final double value;
  final int decimals;
}

final RegExp _numberPattern = RegExp(r'^([^\d]*)(\d+(?:\.\d+)?)([^\d]*)$');

_ParsedAmount? _parse(String text) {
  final match = _numberPattern.firstMatch(text);
  if (match == null) return null;
  final number = match.group(2)!;
  final dot = number.indexOf('.');
  return _ParsedAmount(
    prefix: match.group(1)!,
    suffix: match.group(3)!,
    value: double.parse(number),
    decimals: dot < 0 ? 0 : number.length - dot - 1,
  );
}
