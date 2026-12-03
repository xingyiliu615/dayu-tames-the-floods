// 额度详情·钱包段：钱包选择、充值档位、支付宝充值状态与待核对订单。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/quota/wallet_state.dart';
import 'package:water_widget/features/quota/widgets/quota_skeleton.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_quota.dart';
import 'package:water_widget/theme/app_color_scheme.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class WalletSection extends StatelessWidget {
  const WalletSection({
    super.key,
    required this.state,
    required this.onRetry,
    required this.onSelectWallet,
    required this.onSelectProduct,
    required this.onRecharge,
    required this.onCheckOrder,
    this.onOpenAccounts,
  });

  final WalletState state;
  final VoidCallback onRetry;
  final ValueChanged<WalletInfo> onSelectWallet;
  final ValueChanged<RechargeProductInfo> onSelectProduct;
  final ValueChanged<RechargeProductInfo> onRecharge;
  final VoidCallback onCheckOrder;

  /// 缺少用水登录时跳到「我的」页账号管理（对应原 WalletActivity「前往账户管理」按钮）。
  final VoidCallback? onOpenAccounts;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      WalletStatus.loading => const QuotaSkeleton(),
      WalletStatus.error => EmptyState(
        isError: true,
        icon: Icons.cloud_off,
        title: QuotaStrings.walletLoadFailed,
        message: state.error?.message ?? AppStrings.loadFailedMessage,
        action: FilledButton(
          onPressed: onRetry,
          child: const Text(AppStrings.retry),
        ),
      ),
      WalletStatus.empty =>
        state.missingAppToken
            ? _MissingTokenCard(onOpenAccounts: onOpenAccounts)
            : const _EmptyWallets(),
      WalletStatus.data => _content(context),
    };
  }

  Widget _content(BuildContext context) {
    final product = state.selectedProduct;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.notice.isNotEmpty &&
            state.notice != state.rechargeMessage) ...[
          _MessageCard(
            message: state.notice,
            tone: StatusTone.success,
            icon: Icons.check_circle_outline,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.rechargeMessage.isNotEmpty) ...[
          _MessageCard(
            message: state.rechargeMessage,
            tone: _rechargeTone(state.rechargeStage),
            icon: _rechargeIcon(state.rechargeStage),
          ),
          if (state.rechargeStage == RechargeStage.failed)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                QuotaStrings.rechargeInstallHint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.hasPendingOrder) ...[
          OutlinedButton(
            onPressed: state.busy ? null : onCheckOrder,
            child: Text(
              state.rechargeStage == RechargeStage.checking
                  ? QuotaStrings.rechargeChecking
                  : QuotaStrings.rechargeCheck,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        const SectionTitle(
          title: QuotaStrings.walletSelect,
          padding: EdgeInsets.only(bottom: AppSpacing.sm),
        ),
        for (final wallet in state.wallets)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _WalletCard(
              wallet: wallet,
              selected:
                  state.selectedWallet?.endpointId == wallet.endpointId &&
                  state.selectedWallet?.ownerId == wallet.ownerId,
              enabled: !state.busy,
              onTap: () => onSelectWallet(wallet),
            ),
          ),
        const SectionTitle(
          title: QuotaStrings.rechargeSelect,
          padding: EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
        ),
        if (state.productsLoading) const QuotaSkeleton(),
        if (state.productsError.isNotEmpty) ...[
          InlineErrorNotice(
            title: AppStrings.loadFailedTitle,
            message: state.productsError,
            onRetry: onRetry,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (!state.productsLoading && state.productsError.isEmpty) ...[
          if (state.products.isEmpty)
            Text(
              QuotaStrings.rechargeEmpty,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          else
            for (final product in state.products)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _ProductCard(
                  product: product,
                  selected: product.id == state.selectedProductId,
                  enabled: !state.busy,
                  onTap: () => onSelectProduct(product),
                ),
              ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: state.canRecharge ? () => onRecharge(product!) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Text(
              product == null
                  ? QuotaStrings.rechargeSelectHint
                  : '${QuotaStrings.rechargeButton}  ${product.priceText}',
            ),
          ),
        ),
        if (state.hasPendingOrder)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              QuotaStrings.rechargeInstallHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  static StatusTone _rechargeTone(RechargeStage stage) => switch (stage) {
    RechargeStage.success => StatusTone.success,
    RechargeStage.failed => StatusTone.error,
    RechargeStage.cancelled => StatusTone.neutral,
    RechargeStage.pendingCheck => StatusTone.warning,
    _ => StatusTone.primary,
  };

  static IconData _rechargeIcon(RechargeStage stage) => switch (stage) {
    RechargeStage.success => Icons.check_circle_outline,
    RechargeStage.failed => Icons.error_outline,
    RechargeStage.cancelled => Icons.cancel_outlined,
    RechargeStage.pendingCheck => Icons.schedule,
    _ => Icons.hourglass_top,
  };
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({
    required this.wallet,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final WalletInfo wallet;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CommonCard(
      selected: selected,
      enabled: enabled,
      showSelectedMark: false,
      semanticLabel:
          '${wallet.name}，${QuotaStrings.balanceLabel} ${wallet.balanceText}',
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet_outlined, color: scheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wallet.name,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${QuotaStrings.balanceLabel} ${wallet.balanceText}',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (selected)
            Icon(Icons.check_circle, color: scheme.primary)
          else
            Icon(Icons.radio_button_unchecked, color: scheme.outline),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final RechargeProductInfo product;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return CommonCard(
      selected: selected,
      enabled: enabled,
      showSelectedMark: false,
      semanticLabel: '${product.name}，${product.priceText}',
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            selected ? Icons.check_circle : Icons.radio_button_unchecked,
            color: selected ? scheme.primary : scheme.outline,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: theme.textTheme.titleSmall),
                if (product.description.isNotEmpty)
                  Text(
                    product.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                product.priceText,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (product.hasDiscount && product.originalPriceText.isNotEmpty)
                Text(
                  product.originalPriceText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.message,
    required this.tone,
    required this.icon,
  });

  final String message;
  final StatusTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = AppStatusColors.of(context);
    final (background, foreground) = switch (tone) {
      StatusTone.success => (
        status.successContainer,
        status.onSuccessContainer,
      ),
      StatusTone.error => (scheme.errorContainer, scheme.onErrorContainer),
      StatusTone.warning => (
        status.warningContainer,
        status.onWarningContainer,
      ),
      StatusTone.primary => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      StatusTone.neutral => (
        scheme.surfaceContainerHigh,
        scheme.onSurfaceVariant,
      ),
    };
    return CommonCard(
      color: background,
      semanticLabel: message,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingTokenCard extends StatelessWidget {
  const _MissingTokenCard({this.onOpenAccounts});

  final VoidCallback? onOpenAccounts;

  @override
  Widget build(BuildContext context) {
    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            QuotaStrings.missingTokenTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            QuotaStrings.missingTokenMessage,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (onOpenAccounts != null) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: onOpenAccounts,
                child: const Text(QuotaStrings.missingTokenAction),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyWallets extends StatelessWidget {
  const _EmptyWallets();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.account_balance_wallet_outlined,
      title: QuotaStrings.walletEmpty,
      message: QuotaStrings.walletEmptyMessage,
    );
  }
}
