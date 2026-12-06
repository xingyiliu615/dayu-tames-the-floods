// 任务页顶部状态卡：可运行账号数 + 全宽主按钮；运行中显示进度与逐账号状态。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/tasks/tasks_state.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_tasks.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/theme/app_typography.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class TaskStatusCard extends StatelessWidget {
  const TaskStatusCard({
    super.key,
    required this.state,
    required this.onRun,
    this.onOpenPoints,
  });

  final TasksState state;
  final VoidCallback onRun;

  /// 未开通积分时打开与首页相同的底部引导弹窗。
  final VoidCallback? onOpenPoints;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final content = scheme.onPrimaryContainer;
    final muted = content.withValues(alpha: 0.72);
    final text = theme.textTheme;
    final bodySmall = text.bodySmall!.copyWith(color: muted);
    final showGained =
        state.totalGained > 0 ||
        (state.result == TaskRunResultEnum.completed && !state.dailyComplete);
    final showNoGain =
        !showGained &&
        (state.isRunning ||
            (state.result != TaskRunResultEnum.none &&
                state.result != TaskRunResultEnum.completed));

    return CommonCard(
      color: scheme.primaryContainer,
      padding: const EdgeInsets.all(AppSpacing.lg),
      semanticLabel: '${TasksStrings.statusTitle}，${_subtitle(state)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // F4：成功/失败图标用轻微缩放 + 颜色过渡表达状态变化。
              AnimatedStatusIcon(
                icon: _statusIcon(state),
                background: scheme.primary,
                foreground: scheme.onPrimary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      TasksStrings.statusTitle,
                      style: text.titleMedium!.copyWith(
                        color: content,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(_subtitle(state), style: bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            TasksStrings.runnableAccountsLabel,
            style: text.labelMedium!.copyWith(color: muted),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${state.runnableAccounts}',
                style: AppTypography.tabular(
                  text.headlineMedium!.copyWith(
                    color: content,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(TasksStrings.runnableAccountsUnit, style: bodySmall),
            ],
          ),
          if (state.dailyKnown) ...[
            const SizedBox(height: AppSpacing.md),
            _dailyPoints(text, content),
          ] else if (state.totalAccounts > 0) ...[
            const SizedBox(height: AppSpacing.md),
            Text(TasksStrings.dailyPointsUnknown, style: bodySmall),
          ],
          if (state.pointsBlockedAccounts > 0 && onOpenPoints != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(TasksStrings.pointsBlockedHint, style: bodySmall),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton.icon(
              onPressed: state.isBusy ? null : onOpenPoints,
              style: OutlinedButton.styleFrom(
                foregroundColor: content,
                side: BorderSide(color: content.withValues(alpha: 0.4)),
              ),
              icon: const Icon(Icons.workspace_premium_outlined),
              label: const Text(TasksStrings.pointsBlockedAction),
            ),
          ],
          if (state.isRunning) ...[
            const SizedBox(height: AppSpacing.md),
            _laneProgress(text, content),
            // 有今日积分分母时，上面的确定进度条已经承担进度表达；只有分母未知
            // 才退回 M3 波浪不确定进度，避免同时出现两条进度线。
            if (!state.dailyKnown || state.dailyTotalPoints <= 0) ...[
              const SizedBox(height: AppSpacing.sm),
              WavyProgressIndicator(
                color: content,
                trackColor: content.withValues(alpha: 0.2),
                semanticsLabel: TasksStrings.progressSemantics,
                semanticsValue: AppStrings.progressIndeterminate,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(TasksStrings.rateLimitHint, style: bodySmall),
          ],
          if (showGained) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              TasksStrings.gainedSummary('${state.totalGained}'),
              style: text.titleSmall!.copyWith(
                color: content,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(TasksStrings.gainedNote, style: bodySmall),
          ] else if (showNoGain) ...[
            const SizedBox(height: AppSpacing.md),
            Text(TasksStrings.noGainYet, style: bodySmall),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            height: AppSpacing.giant,
            child: FilledButton(
              onPressed: state.canRunNow && !state.isBusy ? onRun : null,
              child: Text(_actionLabel(state)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dailyPoints(TextTheme text, Color content) {
    final total = state.dailyTotalPoints;
    // 运行中 overview 还是启动前快照；把本次已核验的新增分加上，进度条才会跟手。
    final liveEarned =
        state.dailyEarnedPoints + (state.isRunning ? state.totalGained : 0);
    final earned = liveEarned.clamp(0, total <= 0 ? 0 : total);
    final ratio = total <= 0
        ? (state.dailyComplete ? 1.0 : 0.0)
        : earned / total;
    final complete = state.dailyComplete;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              complete ? Icons.check_circle : Icons.savings_outlined,
              size: AppSizes.iconSm,
              color: content,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                TasksStrings.dailyPointsLabel,
                style: text.labelMedium!.copyWith(color: content),
              ),
            ),
            Flexible(
              child: Text(
                total > 0
                    ? TasksStrings.dailyPointsValue(earned, total)
                    : complete
                    ? TasksStrings.dailyComplete
                    : TasksStrings.dailyPointsEmpty,
                textAlign: TextAlign.end,
                style: AppTypography.tabular(
                  text.titleSmall!.copyWith(
                    color: content,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (total > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          LinearProgressIndicator(
            value: ratio,
            minHeight: AppSpacing.xs,
            borderRadius: BorderRadius.circular(AppSpacing.xs),
            color: content,
            backgroundColor: content.withValues(alpha: 0.2),
            semanticsLabel: TasksStrings.dailyPointsSemantics(earned, total),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            TasksStrings.dailyPointsTotalHint,
            style: text.bodySmall!.copyWith(
              color: content.withValues(alpha: 0.72),
            ),
          ),
          if (state.dailyAccountCount > 1) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              TasksStrings.dailyCompleteAccounts(
                state.dailyCompleteAccounts,
                state.dailyAccountCount,
              ),
              style: text.bodySmall!.copyWith(
                color: content.withValues(alpha: 0.72),
              ),
            ),
          ],
        ],
        if (complete) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            TasksStrings.dailyCompleteMessage,
            style: text.bodySmall!.copyWith(
              color: content.withValues(alpha: 0.72),
            ),
          ),
        ],
      ],
    );
  }

  Widget _laneProgress(TextTheme text, Color content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final lane in state.lanes)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  lane.accountLabel.isEmpty
                      ? TasksStrings.laneFallback
                      : lane.accountLabel,
                  style: text.titleSmall!.copyWith(
                    color: content,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  lane.currentTask,
                  style: text.bodyMedium!.copyWith(color: content),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static String _subtitle(TasksState state) {
    if (state.isRunning) return TasksStrings.runningSubtitle;
    if (state.dailyComplete) return TasksStrings.dailyComplete;
    return switch (state.result) {
      TaskRunResultEnum.completed => TasksStrings.completedSubtitle,
      TaskRunResultEnum.partial => TasksStrings.partialSubtitle,
      TaskRunResultEnum.cancelled => TasksStrings.cancelledSubtitle,
      TaskRunResultEnum.failed => TasksStrings.failedSubtitle,
      TaskRunResultEnum.none => state.summary,
    };
  }

  static IconData _statusIcon(TasksState state) {
    if (state.isRunning) return Icons.schedule;
    return switch (state.result) {
      TaskRunResultEnum.failed => Icons.error_outline,
      TaskRunResultEnum.partial ||
      TaskRunResultEnum.cancelled => Icons.info_outline,
      _ => Icons.check_circle_outline,
    };
  }

  static String _actionLabel(TasksState state) {
    if (state.starting) return TasksStrings.startingAction;
    if (state.isRunning) return TasksStrings.runningAction;
    if (state.dailyComplete) return TasksStrings.dailyCompleteAction;
    if (state.totalAccounts == 0) return TasksStrings.noAccountsAction;
    if (!state.canRun && state.pointsBlockedAccounts > 0) {
      return TasksStrings.needPointsAction;
    }
    if (!state.canRun) return TasksStrings.needLoginAction;
    return TasksStrings.runAction;
  }
}
