// 积分兑换份数对话框：份数校验与合计金额由原生 exchangeQuote 返回。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/quota/wallet_controller.dart';
import 'package:water_widget/l10n/strings_quota.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class ExchangeRequest {
  const ExchangeRequest({
    required this.unitScore,
    required this.quantity,
    required this.totalScore,
  });

  final int unitScore;
  final int quantity;
  final int totalScore;
}

Future<ExchangeRequest?> showExchangeDialog(
  BuildContext context, {
  required ExchangeOption option,
  required int availableScore,
  required String walletName,
}) {
  return showDialog<ExchangeRequest>(
    context: context,
    builder: (_) => ExchangeDialog(
      option: option,
      availableScore: availableScore,
      walletName: walletName,
    ),
  );
}

class ExchangeDialog extends ConsumerStatefulWidget {
  const ExchangeDialog({
    super.key,
    required this.option,
    required this.availableScore,
    required this.walletName,
  });

  final ExchangeOption option;
  final int availableScore;
  final String walletName;

  @override
  ConsumerState<ExchangeDialog> createState() => _ExchangeDialogState();
}

class _ExchangeDialogState extends ConsumerState<ExchangeDialog> {
  final TextEditingController _quantity = TextEditingController(text: '1');
  Timer? _debounce;
  ExchangeQuote? _quote;
  bool _loading = false;
  int _sequence = 0;

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(_refresh);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quantity = int.tryParse(_quantity.text.trim());
    final quote = _quote;
    final message = quote == null
        ? (quantity == null
              ? QuotaStrings.exchangeInvalid(widget.option.maxQuantity)
              : QuotaStrings.scoreLoading)
        : (quote.valid
              ? QuotaStrings.exchangeTotal(quote.totalScore, quote.moneyText)
              : (quote.error.isEmpty
                    ? QuotaStrings.exchangeInvalid(widget.option.maxQuantity)
                    : quote.error));
    return CommonDialog(
      title: QuotaStrings.exchangeDialogTitle,
      confirmText: QuotaStrings.exchangeConfirm,
      confirmEnabled: !_loading && quote != null && quote.valid,
      onConfirm: () {
        if (quote == null || !quote.valid) return;
        Navigator.of(context).pop(
          ExchangeRequest(
            unitScore: widget.option.unitScore,
            quantity: quantity ?? 0,
            totalScore: quote.totalScore,
          ),
        );
      },
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${QuotaStrings.exchangeTarget}${widget.walletName}'),
            const SizedBox(height: AppSpacing.xs),
            Text(
              QuotaStrings.exchangePerUnit(
                widget.option.unitScore,
                widget.option.moneyText,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                IconButton(
                  tooltip: QuotaStrings.exchangeDecrease,
                  onPressed: _canDecrease(quantity)
                      ? () => _setQuantity((quantity ?? 1) - 1)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: TextField(
                    controller: _quantity,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: QuotaStrings.exchangeQuantity,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _scheduleRefresh(),
                  ),
                ),
                IconButton(
                  tooltip: QuotaStrings.exchangeIncrease,
                  onPressed: _canIncrease(quantity)
                      ? () => _setQuantity((quantity ?? 0) + 1)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              QuotaStrings.exchangeMax(
                widget.availableScore,
                widget.option.maxQuantity,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: quote != null && !quote.valid
                    ? Theme.of(context).colorScheme.error
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _canDecrease(int? quantity) =>
      quantity != null && quantity > 1 && !_loading;

  bool _canIncrease(int? quantity) =>
      quantity != null && quantity < widget.option.maxQuantity && !_loading;

  void _setQuantity(int value) {
    _quantity.text = value.toString();
    _quantity.selection = TextSelection.collapsed(
      offset: _quantity.text.length,
    );
    _refresh();
  }

  void _scheduleRefresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _refresh);
  }

  Future<void> _refresh() async {
    final quantity = int.tryParse(_quantity.text.trim());
    if (quantity == null) {
      setState(() {
        _quote = null;
        _loading = false;
      });
      return;
    }
    final sequence = ++_sequence;
    setState(() => _loading = true);
    final quote = await ref
        .read(walletControllerProvider.notifier)
        .quote(widget.option.unitScore, quantity);
    if (!mounted || sequence != _sequence) return;
    setState(() {
      _loading = false;
      _quote = quote;
    });
  }
}
