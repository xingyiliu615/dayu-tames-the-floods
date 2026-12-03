// 额度详情·积分段：多账号积分概览、明细分页展示与积分兑换入口。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/quota/score_state.dart';
import 'package:water_widget/features/quota/wallet_state.dart';
import 'package:water_widget/features/quota/widgets/quota_skeleton.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_quota.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

const int _initialLogCount = 8;
const int _logPageSize = 12;

class ScoreSection extends StatelessWidget {
  const ScoreSection({
    super.key,
    required this.state,
    required this.wallet,
    required this.onRetry,
    required this.onExchange,
  });

  final ScoreState state;
  final WalletState wallet;
  final VoidCallback onRetry;
  final ValueChanged<ExchangeOption> onExchange;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      ScoreStatus.loading => const QuotaSkeleton(),
      ScoreStatus.error => EmptyState(
        isError: true,
        icon: Icons.cloud_off,
        title: QuotaStrings.scoreLoadFailed,
        message: state.error?.message ?? AppStrings.loadFailedMessage,
        action: FilledButton(
          onPressed: onRetry,
          child: const Text(AppStrings.retry),
        ),
      ),
      ScoreStatus.empty => const EmptyState(
        icon: Icons.person_outline,
        title: QuotaStrings.scoreEmptyTitle,
        message: QuotaStrings.scoreEmptyMessage,
      ),
      ScoreStatus.data => _content(context),
    };
  }

  Widget _content(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryCard(state: state),
        const SizedBox(height: AppSpacing.lg),
        _ExchangeCard(wallet: wallet, onExchange: onExchange),
        if (state.error != null) ...[
          const SizedBox(height: AppSpacing.md),
          InlineErrorNotice(
            title: AppStrings.refreshFailed,
            message: state.error!.message,
            onRetry: onRetry,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        for (final account in state.accounts)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _ScoreAccountCard(
              key: ValueKey<String>(account.accountId),
              account: account,
            ),
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state});

  final ScoreState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasReady = state.readyAccounts > 0;
    return CommonCard(
      color: scheme.primaryContainer,
      semanticLabel:
          '${QuotaStrings.scoreOverview}，${state.totalAvailableScore}，${QuotaStrings.scoreAccountsReady(state.readyAccounts, state.accounts.length)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            QuotaStrings.scoreOverview,
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      QuotaStrings.scoreTotalLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    AmountText(
                      amount: hasReady
                          ? state.totalAvailableScore.toString()
                          : QuotaStrings.scoreUnavailable,
                      symbol: '',
                      style: theme.textTheme.displaySmall,
                      semanticLabel: hasReady
                          ? '${QuotaStrings.scoreTotalLabel} ${state.totalAvailableScore}'
                          : QuotaStrings.scoreUnavailable,
                      color: scheme.onPrimaryContainer,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Text(
                  QuotaStrings.scoreAccountsReady(
                    state.readyAccounts,
                    state.accounts.length,
                  ),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExchangeCard extends StatelessWidget {
  const _ExchangeCard({required this.wallet, required this.onExchange});

  final WalletState wallet;
  final ValueChanged<ExchangeOption> onExchange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final options = wallet.exchange?.options ?? const <ExchangeOption>[];
    final available = wallet.exchange?.availableScore ?? 0;
    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(QuotaStrings.exchangeTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          if (wallet.exchangeLoading)
            Text(QuotaStrings.scoreLoading)
          else if (wallet.exchangeError.isNotEmpty)
            Text(
              wallet.exchangeError,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            )
          else ...[
            Text(
              wallet.selectedWallet == null
                  ? QuotaStrings.exchangeNoWallet
                  : '${QuotaStrings.exchangeAvailable(available)}  ·  '
                        '${QuotaStrings.exchangeTarget}${wallet.selectedWallet!.name}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (options.isEmpty)
              Text(
                QuotaStrings.exchangeUnavailable,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else
              for (final option in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: OutlinedButton(
                    onPressed:
                        option.maxQuantity > 0 &&
                            wallet.selectedWallet != null &&
                            !wallet.busy
                        ? () => onExchange(option)
                        : null,
                    child: Text(
                      QuotaStrings.exchangePerUnit(
                        option.unitScore,
                        option.moneyText,
                      ),
                    ),
                  ),
                ),
            if (wallet.exchangeMessage.isNotEmpty)
              Text(
                wallet.exchangeMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: wallet.exchanging
                      ? scheme.onSurfaceVariant
                      : scheme.primary,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ScoreAccountCard extends StatefulWidget {
  const _ScoreAccountCard({super.key, required this.account});

  final ScoreAccountOverview account;

  @override
  State<_ScoreAccountCard> createState() => _ScoreAccountCardState();
}

class _ScoreAccountCardState extends State<_ScoreAccountCard> {
  int _visible = _initialLogCount;

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final logs = account.logs.take(_visible).toList(growable: false);
    final hasMore = _visible < account.logs.length;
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
                    Text(
                      account.accountName,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      account.ready || account.message.isEmpty
                          ? (account.message.isEmpty
                                ? QuotaStrings.scoreRecent
                                : account.message)
                          : '${QuotaStrings.scoreUnavailable}：${account.message}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: account.ready
                            ? scheme.onSurfaceVariant
                            : scheme.error,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (account.ready) ...[
                      Text(
                        account.validScore.toString(),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                      Text(
                        QuotaStrings.scoreValid(account.validMoneyText),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ] else
                      Text(
                        QuotaStrings.scoreUnavailable,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (account.ready) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(color: scheme.outlineVariant),
            Row(
              children: [
                Text(
                  QuotaStrings.scoreTotalScoreLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    '${account.totalScore} · ${account.totalMoneyText}',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          if (logs.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(QuotaStrings.scoreRecent, style: theme.textTheme.titleSmall),
            for (var index = 0; index < logs.length; index++) ...[
              if (index > 0) Divider(color: scheme.outlineVariant),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            logs[index].title,
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            logs[index].timeText,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      logs[index].scoreText,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: logs[index].isIncome
                            ? scheme.primary
                            : scheme.tertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (hasMore)
              FilledButton.tonal(
                onPressed: () => setState(() {
                  final next = _visible + _logPageSize;
                  _visible = next > account.logs.length
                      ? account.logs.length
                      : next;
                }),
                child: Text(
                  QuotaStrings.scoreMoreLogs(account.logs.length - _visible),
                ),
              )
            else if (account.logs.length > _initialLogCount)
              Text(
                QuotaStrings.scoreAllLogs(account.logs.length),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
