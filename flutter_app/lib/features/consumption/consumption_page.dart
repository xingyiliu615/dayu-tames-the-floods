// 消费记录：按账号查看接水消费，分页加载与逐笔支付明细。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/consumption/consumption_controller.dart';
import 'package:water_widget/features/consumption/consumption_state.dart';
import 'package:water_widget/features/consumption/widgets/bill_card.dart';
import 'package:water_widget/l10n/strings_consumption.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class ConsumptionPage extends ConsumerStatefulWidget {
  const ConsumptionPage({super.key});

  @override
  ConsumerState<ConsumptionPage> createState() => _ConsumptionPageState();
}

class _ConsumptionPageState extends ConsumerState<ConsumptionPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(consumptionControllerProvider.notifier).ensureLoaded();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(consumptionControllerProvider);
    final controller = ref.read(consumptionControllerProvider.notifier);
    final width = AppSpacing.widthOf(context);

    return Scaffold(
      appBar: AppTopBar.mediumFlexible(title: ConsumptionStrings.title, automaticallyImplyLeading: true),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.contentMaxWidth,
            ),
            child: M3ERefreshIndicator(
              onRefresh: controller.refresh,
              child: switch (state.status) {
                ConsumptionStatus.loading => const _Skeleton(),
                ConsumptionStatus.error => _statusScroll(
                  EmptyState(
                    isError: true,
                    icon: Icons.cloud_off,
                    title: ConsumptionStrings.loadFailedTitle,
                    message:
                        state.error?.message ??
                        ConsumptionStrings.loadFailedMessage,
                    action: FilledButton(
                      onPressed: controller.load,
                      child: const Text(ConsumptionStrings.retry),
                    ),
                  ),
                ),
                ConsumptionStatus.empty when state.accounts.isEmpty =>
                  _statusScroll(
                    EmptyState(
                      icon: Icons.person_outline,
                      title: ConsumptionStrings.noAccountsTitle,
                      message: ConsumptionStrings.noAccountsMessage,
                    ),
                  ),
                ConsumptionStatus.empty ||
                ConsumptionStatus.data => _content(state, controller, width),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusScroll(Widget child) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }

  Widget _content(
    ConsumptionState state,
    ConsumptionController controller,
    double width,
  ) {
    final account = state.selectedAccount;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(width, AppSpacing.sm, width, AppSpacing.xxl),
      children: [
        if (account != null)
          CommonCard(
            semanticLabel:
                '${ConsumptionStrings.accountSection}，${account.title}，${account.maskedPhone}',
            onTap: () => _pickAccount(state),
            child: Row(
              children: [
                Icon(
                  Icons.account_circle_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ConsumptionStrings.accountSection,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${account.title} · ${account.maskedPhone}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.unfold_more,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        if (state.message.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            state.message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (state.bills.isEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: ConsumptionStrings.emptyTitle,
            message: state.message.isEmpty
                ? ConsumptionStrings.emptyMessage
                : state.message,
          ),
        ] else
          for (final bill in state.bills)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: BillCard(
                key: ValueKey<String>(bill.id),
                bill: bill,
                detail: state.details[bill.id],
                onEnsurePayment: () => controller.ensurePayment(bill.id),
                onRetryPayment: () => controller.retryPayment(bill.id),
              ),
            ),
        if (state.loadMoreError.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          InlineErrorNotice(
            title: ConsumptionStrings.loadMoreFailed,
            message: state.loadMoreError,
            onRetry: () => unawaited(controller.loadMore()),
          ),
        ],
        if (state.hasMore) ...[
          const SizedBox(height: AppSpacing.md),
          FilledButton.tonal(
            onPressed: state.loadingMore
                ? null
                : () => unawaited(controller.loadMore()),
            child: Text(
              state.loadingMore
                  ? ConsumptionStrings.loadingMore
                  : ConsumptionStrings.loadMore,
            ),
          ),
        ],
        if (!state.hasMore && state.bills.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            ConsumptionStrings.note,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickAccount(ConsumptionState state) async {
    final selected = await CommonBottomSheet.show<String>(
      context,
      title: ConsumptionStrings.accountSheetTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final account in state.accounts)
            ListItem(
              title: account.title,
              subtitle: account.maskedPhone,
              selected: account.accountId == state.selectedAccountId,
              leading: const Icon(Icons.account_circle_outlined),
              trailing: account.accountId == state.selectedAccountId
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.of(context).pop(account.accountId),
            ),
        ],
      ),
    );
    if (!mounted || selected == null) return;
    for (final account in state.accounts) {
      if (account.accountId == selected) {
        await ref
            .read(consumptionControllerProvider.notifier)
            .selectAccount(account);
        return;
      }
    }
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: const [
        LoadingSkeleton(height: AppSizes.cardMinHeight),
        SizedBox(height: AppSpacing.lg),
        LoadingSkeleton(height: AppSizes.cardMinHeight),
        SizedBox(height: AppSpacing.md),
        LoadingSkeleton(height: AppSizes.cardMinHeight),
      ],
    );
  }
}
