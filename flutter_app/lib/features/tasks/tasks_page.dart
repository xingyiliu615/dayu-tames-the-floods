// 任务页：顶部状态卡（可运行账号数 + 运行今日任务）+ 按账号分组的运行记录。
//
// 首次进入必须先确认风险；任务执行、限流与积分核验全部由原生核心完成。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/nav_bar_scope.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/home/points_prompt_store.dart';
import 'package:dayu_zhishui/features/points/points_activation_sheet.dart';
import 'package:dayu_zhishui/features/tasks/tasks_controller.dart';
import 'package:dayu_zhishui/features/tasks/tasks_state.dart';
import 'package:dayu_zhishui/features/tasks/widgets/task_record_card.dart';
import 'package:dayu_zhishui/features/tasks/widgets/task_risk_dialog.dart';
import 'package:dayu_zhishui/features/tasks/widgets/task_status_card.dart';
import 'package:dayu_zhishui/features/tasks/widgets/tasks_skeleton.dart';
import 'package:dayu_zhishui/app/app_top_bar.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_tasks.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class TasksPage extends ConsumerStatefulWidget {
  const TasksPage({super.key, this.isActive = true, this.onOpenMe});

  /// 当前是否停留在任务页（[IndexedStack] 会一直构建，但只有可见时才加载/提示）。
  final bool isActive;

  /// 切换到「我的」页（没有可运行账号时使用）。
  final VoidCallback? onOpenMe;

  @override
  ConsumerState<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends ConsumerState<TasksPage>
    with WidgetsBindingObserver {
  bool _riskDialogOpen = false;
  bool _confirmingRisk = false;

  /// 运行记录「仅看失败」筛选（对应原 TaskScreen.kt:180-187 的 FilterChip）。
  bool _onlyFailures = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(tasksControllerProvider.notifier).ensureLoaded();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant TasksPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      final controller = ref.read(tasksControllerProvider.notifier);
      if (ref.read(tasksControllerProvider).hasData) {
        unawaited(controller.refresh());
      } else {
        controller.ensureLoaded();
      }
      _maybeShowRiskDialog();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 退到后台再回来：重新拉取最新快照（原生前台服务在后台继续执行）。
    if (state != AppLifecycleState.resumed || !widget.isActive) return;
    unawaited(ref.read(tasksControllerProvider.notifier).refresh());
    _maybeShowRiskDialog();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tasksControllerProvider);
    final controller = ref.read(tasksControllerProvider.notifier);

    // 加载完成（或运行前）仍未确认风险时，必须先弹出风险提示。
    ref.listen<TasksState>(tasksControllerProvider, (previous, next) {
      if (!widget.isActive) return;
      if ((next.status == TasksStatus.data ||
              next.status == TasksStatus.empty) &&
          !next.riskConfirmed) {
        _maybeShowRiskDialog();
      }
    });

    return Scaffold(
      appBar: AppTopBar.largeFlexible(title: TasksStrings.tasksTitle),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: M3ERefreshIndicator(
            onRefresh: controller.refresh,
            child: switch (state.status) {
              TasksStatus.loading => const TasksSkeleton(),
              TasksStatus.error => _statusScroll(
                EmptyState(
                  isError: true,
                  icon: Icons.cloud_off,
                  title: TasksStrings.loadFailedTitle,
                  message: _messageWith(
                    state.error?.message,
                    TasksStrings.loadFailedMessage,
                  ),
                  action: FilledButton(
                    onPressed: controller.load,
                    child: const Text(AppStrings.retry),
                  ),
                ),
              ),
              TasksStatus.empty => _content(state, controller, widget),
              TasksStatus.data => _content(state, controller, widget),
            },
          ),
        ),
      ),
    );
  }

  Widget _content(
    TasksState state,
    TasksController controller,
    TasksPage page,
  ) {
    final width = AppSpacing.widthOf(context);
    final allRecords = state.records;
    final hasFailures = allRecords.any((record) => record.failure);
    final visibleRecords = _onlyFailures
        ? allRecords.where((record) => record.failure).toList(growable: false)
        : allRecords;
    final groups = groupTaskRecords(visibleRecords);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // F3：底部内边距随悬浮底栏变化，最后一项不会被底栏遮挡。
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: NavBarScope.scrollBottomOf(context),
      ),
      children: [
        if (state.hasRefreshError) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width),
            child: InlineErrorNotice(
              title: TasksStrings.refreshFailed,
              message: state.error?.message ?? '',
              onRetry: controller.refresh,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width),
          child: TaskStatusCard(
            state: state,
            onRun: _run,
            onOpenPoints: state.pointsBlockedAccounts > 0
                ? _openPointsSheet
                : null,
          ),
        ),
        if (state.status == TasksStatus.empty)
          EmptyState(
            icon: Icons.person_outline,
            title: TasksStrings.emptyTitle,
            message: TasksStrings.emptyMessage,
            action: page.onOpenMe == null
                ? null
                : FilledButton(
                    onPressed: page.onOpenMe,
                    child: const Text(AppStrings.goToMe),
                  ),
          )
        else ...[
          SectionTitle(
            title: TasksStrings.recordsSection,
            padding: EdgeInsets.fromLTRB(
              width,
              AppSpacing.xxl,
              width,
              AppSpacing.sm,
            ),
            trailing: hasFailures
                ? FilterChip(
                    selected: _onlyFailures,
                    onSelected: (value) =>
                        setState(() => _onlyFailures = value),
                    label: const Text(TasksStrings.recordsFilterFailures),
                    selectedColor: Theme.of(context).colorScheme.errorContainer,
                  )
                : null,
          ),
          if (allRecords.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: width),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _onlyFailures
                          ? TasksStrings.recordsFailuresCount(
                              visibleRecords.length,
                            )
                          : TasksStrings.recordsCount(allRecords.length),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: state.isRunning ? null : _clearRecords,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const Text(TasksStrings.recordsClearAction),
                  ),
                ],
              ),
            ),
          if (allRecords.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(
                width,
                AppSpacing.xxs,
                width,
                AppSpacing.none,
              ),
              child: Text(
                TasksStrings.recordsHistoryHint,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (groups.isEmpty)
            EmptyState(
              icon: Icons.history,
              title: _onlyFailures
                  ? TasksStrings.recordsNoFailuresTitle
                  : TasksStrings.recordsEmptyTitle,
              message: _onlyFailures
                  ? TasksStrings.recordsNoFailuresMessage
                  : TasksStrings.recordsEmptyMessage,
            )
          else
            for (final group in groups)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  width,
                  AppSpacing.md,
                  width,
                  AppSpacing.none,
                ),
                child: TaskAccountRecordCard(group: group),
              ),
        ],
      ],
    );
  }

  Widget _statusScroll(Widget child) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: NavBarScope.scrollPaddingOf(context),
          sliver: SliverFillRemaining(hasScrollBody: false, child: child),
        ),
      ],
    );
  }

  static String _messageWith(String? detail, String fallback) {
    if (detail == null || detail.isEmpty) return fallback;
    return '$detail\n$fallback';
  }

  // ============================ 运行 ============================

  Future<void> _run() async {
    final result = await ref.read(tasksControllerProvider.notifier).run();
    if (!mounted) return;
    if (result.requiresRiskConsent) {
      _maybeShowRiskDialog();
      return;
    }
    _show(result);
  }

  void _maybeShowRiskDialog() {
    if (!mounted || _riskDialogOpen) return;
    final state = ref.read(tasksControllerProvider);
    if (state.riskConfirmed) return;
    if (state.status != TasksStatus.data && state.status != TasksStatus.empty) {
      return;
    }
    _riskDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _riskDialogOpen = false;
        return;
      }
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => TaskRiskDialog(
          onConfirm: () => unawaited(_confirmRisk(dialogContext)),
        ),
      );
      _riskDialogOpen = false;
    });
  }

  Future<void> _confirmRisk(BuildContext dialogContext) async {
    if (_confirmingRisk) return;
    _confirmingRisk = true;
    try {
      final result = await ref
          .read(tasksControllerProvider.notifier)
          .confirmRisk();
      if (!mounted) return;
      if (!result.isError) {
        if (dialogContext.mounted) Navigator.of(dialogContext).pop();
        return;
      }
      _show(result);
    } finally {
      _confirmingRisk = false;
    }
  }

  // ============================ 积分未开通引导 ============================

  Future<void> _openPointsSheet() async {
    final accounts = await ref.read(accountRepositoryProvider).listAccounts();
    if (!mounted) return;
    final account = accounts.valueOrNull
        ?.where((item) => item.isCurrent)
        .firstOrNull;
    if (account == null) {
      _show(const TasksActionResult(message: TasksStrings.addAccountFirst));
      return;
    }
    final action = await showPointsActivationSheet(context);
    if (!mounted || action == null) return;
    switch (action) {
      case PointsActivationAction.activate:
        await _activatePoints(account.accountId);
        break;
      case PointsActivationAction.openOfficial:
        await _openOfficial(account.accountId);
        break;
      case PointsActivationAction.recheck:
        await ref.read(tasksControllerProvider.notifier).refresh();
        if (!mounted) return;
        if (ref.read(tasksControllerProvider).pointsBlockedAccounts == 0) {
          _show(
            const TasksActionResult(message: AppStrings.pointsEnabledToast),
          );
          return;
        }
        final relogin = await showCommonDialog(
          context,
          title: AppStrings.pointsStillDisabledTitle,
          message: AppStrings.pointsStillDisabledMessage,
          confirmText: AppStrings.pointsRelogin,
          cancelText: AppStrings.pointsLater,
        );
        if (!mounted) return;
        if (relogin == true) {
          widget.onOpenMe?.call();
        } else {
          await PointsPromptStore.dismiss(account.accountId);
        }
        break;
      case PointsActivationAction.later:
        await PointsPromptStore.dismiss(account.accountId);
        break;
    }
  }

  Future<void> _activatePoints(String accountId) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            SizedBox(
              width: AppSpacing.giant,
              height: AppSpacing.giant,
              child: CircularProgressIndicator(
                strokeWidth: AppSizes.progressStroke,
              ),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Text(AppStrings.pointsActivating)),
          ],
        ),
      ),
    );
    final result = await ref.read(scoreRepositoryProvider).activatePoints();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    if (result case Ok(:final value) when value.success) {
      await PointsPromptStore.dismiss(accountId);
      await ref.read(tasksControllerProvider.notifier).refresh();
      if (!mounted) return;
      _show(
        TasksActionResult(
          message: value.message.isEmpty
              ? AppStrings.pointsEnabledToast
              : value.message,
        ),
      );
      return;
    }
    final message = switch (result) {
      Ok(:final value) =>
        value.message.isEmpty
            ? AppStrings.pointsOpenOfficialFailed
            : value.message,
      Err(:final error) => error.message,
    };
    final openOfficial = await showCommonDialog(
      context,
      title: AppStrings.pointsActivateFailedTitle,
      message: message,
      confirmText: AppStrings.pointsOpenOfficial,
      cancelText: AppStrings.pointsLater,
    );
    if (!mounted) return;
    if (openOfficial == true) {
      await _openOfficial(accountId);
    } else {
      await PointsPromptStore.dismiss(accountId);
    }
  }

  Future<void> _openOfficial(String accountId) async {
    await PointsPromptStore.dismiss(accountId);
    if (!mounted) return;
    final result = await ref.read(scoreRepositoryProvider).openOfficialApp();
    if (!mounted) return;
    if (result case Ok(:final value)) {
      if (!value) {
        _show(
          const TasksActionResult(message: AppStrings.pointsOpenOfficialFailed),
        );
      }
    } else {
      _show(
        const TasksActionResult(message: AppStrings.pointsOpenOfficialFailed),
      );
    }
  }

  Future<void> _clearRecords() async {
    final confirmed = await showCommonDialog(
      context,
      title: TasksStrings.recordsClearTitle,
      message: TasksStrings.recordsClearMessage,
      confirmText: TasksStrings.recordsClearConfirm,
      cancelText: AppStrings.cancel,
      destructive: true,
    );
    if (!mounted || confirmed != true) return;
    final result = await ref
        .read(tasksControllerProvider.notifier)
        .clearRecords();
    if (!mounted) return;
    _show(result);
  }

  void _show(TasksActionResult result) {
    if (result.message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
  }
}
