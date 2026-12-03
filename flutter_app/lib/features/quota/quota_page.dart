// 额度详情：钱包 / 积分分段。钱包段=余额、支付宝充值、订单核对；
// 积分段=多账号积分概览与积分兑换。消费记录是独立二级页。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/quota/score_controller.dart';
import 'package:water_widget/features/quota/wallet_controller.dart';
import 'package:water_widget/features/quota/wallet_state.dart';
import 'package:water_widget/features/quota/widgets/exchange_dialog.dart';
import 'package:water_widget/features/quota/widgets/score_section.dart';
import 'package:water_widget/features/quota/widgets/wallet_section.dart';
import 'package:water_widget/l10n/strings_quota.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

enum QuotaSection { wallet, score }

class QuotaPage extends ConsumerStatefulWidget {
  const QuotaPage({super.key, this.onOpenAccounts});

  /// 缺少用水登录时跳到「我的」页账号管理（来自首页的页签切换回调）。
  final VoidCallback? onOpenAccounts;

  @override
  ConsumerState<QuotaPage> createState() => _QuotaPageState();
}

class _QuotaPageState extends ConsumerState<QuotaPage> {
  QuotaSection _section = QuotaSection.wallet;

  @override
  void initState() {
    super.initState();
    scheduleMicrotask(() {
      if (!mounted) return;
      ref.read(walletControllerProvider.notifier).ensureLoaded();
      ref.read(scoreControllerProvider.notifier).ensureLoaded();
    });
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(walletControllerProvider);
    final score = ref.watch(scoreControllerProvider);
    final width = AppSpacing.widthOf(context);

    ref.listen<WalletState>(walletControllerProvider, (previous, next) {
      if (previous?.rechargeStage == next.rechargeStage) return;
      if (next.rechargeMessage.isEmpty) return;
      if (next.rechargeStage == RechargeStage.preparing ||
          next.rechargeStage == RechargeStage.checking) {
        return;
      }
      _showMessage(next.rechargeMessage);
    });

    return Scaffold(
      appBar: AppTopBar.mediumFlexible(title: QuotaStrings.title, automaticallyImplyLeading: true),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.contentMaxWidth,
            ),
            child: M3ERefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  width,
                  AppSpacing.sm,
                  width,
                  AppSpacing.xxl,
                ),
                children: [
                  M3EButtonGroup(
                    type: M3EButtonGroupType.connected,
                    selectedIndex: _section.index,
                    onSelectedIndexChanged: (index) => setState(
                      () => _section = QuotaSection.values[index ?? 0],
                    ),
                    actions: const [
                      M3EButtonGroupAction(
                        semanticLabel: QuotaStrings.walletSegment,
                        label: Text(QuotaStrings.walletSegment),
                        icon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      M3EButtonGroupAction(
                        semanticLabel: QuotaStrings.scoreSegment,
                        label: Text(QuotaStrings.scoreSegment),
                        icon: Icon(Icons.stars_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_section == QuotaSection.wallet)
                    WalletSection(
                      state: wallet,
                      onRetry: () => unawaited(
                        ref.read(walletControllerProvider.notifier).load(),
                      ),
                      onSelectWallet: (value) => unawaited(
                        ref
                            .read(walletControllerProvider.notifier)
                            .selectWallet(value),
                      ),
                      onSelectProduct: (product) => ref
                          .read(walletControllerProvider.notifier)
                          .selectProduct(product.id),
                      onRecharge: _confirmRecharge,
                      onCheckOrder: () => unawaited(
                        ref
                            .read(walletControllerProvider.notifier)
                            .checkPendingOrder(),
                      ),
                      onOpenAccounts: _openAccounts,
                    )
                  else
                    ScoreSection(
                      state: score,
                      wallet: wallet,
                      onRetry: () => unawaited(
                        ref.read(scoreControllerProvider.notifier).load(),
                      ),
                      onExchange: _exchange,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(walletControllerProvider.notifier).refresh(),
      ref.read(scoreControllerProvider.notifier).refresh(),
    ]);
  }

  /// 对应原 WalletActivity「前往账户管理」：回到外壳并切到「我的」页签。
  void _openAccounts() {
    final callback = widget.onOpenAccounts;
    if (callback == null) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    callback();
  }

  Future<void> _confirmRecharge(RechargeProductInfo product) async {
    final walletState = ref.read(walletControllerProvider);
    final wallet = walletState.selectedWallet;
    if (wallet == null) return;
    final confirmed = await showCommonDialog(
      context,
      title: QuotaStrings.rechargeConfirmTitle,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(QuotaStrings.rechargeConfirmWallet(wallet.name)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            QuotaStrings.rechargeConfirmAmount(product.priceText),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            QuotaStrings.rechargeConfirmHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      confirmText: QuotaStrings.rechargeConfirmAction,
    );
    if (confirmed != true || !mounted) return;
    await ref.read(walletControllerProvider.notifier).startRecharge(product);
  }

  Future<void> _exchange(ExchangeOption option) async {
    final walletState = ref.read(walletControllerProvider);
    final wallet = walletState.selectedWallet;
    final exchange = walletState.exchange;
    if (wallet == null || exchange == null) return;
    final request = await showExchangeDialog(
      context,
      option: option,
      availableScore: exchange.availableScore,
      walletName: wallet.name,
    );
    if (request == null || !mounted) return;
    final result = await ref
        .read(walletControllerProvider.notifier)
        .exchange(
          unitScore: request.unitScore,
          quantity: request.quantity,
          totalScore: request.totalScore,
        );
    if (!mounted) return;
    if (result.message.isNotEmpty) _showMessage(result.message);
    await ref.read(scoreControllerProvider.notifier).refresh();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
