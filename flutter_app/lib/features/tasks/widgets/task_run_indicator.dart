// 首页顶栏的任务运行指示：与原生任务状态同源，点击进入任务页。
//
// 只显示“运行中 + 已确认积分”，详细进度（今日 X/Y、逐账号状态）在任务页；
// 不参与任务调度，也不在静止页面创建计时器。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/tasks/task_activity.dart';
import 'package:dayu_zhishui/l10n/strings_tasks.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class TaskRunIndicator extends ConsumerWidget {
  const TaskRunIndicator({super.key, required this.onOpenTasks});

  final VoidCallback onOpenTasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(taskActivityProvider);
    if (!activity.running) return const SizedBox.shrink();
    final gained = activity.totalGained;
    final label = gained > 0
        ? TasksStrings.taskRunningTopBarGained(gained)
        : TasksStrings.taskRunningTopBar;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: IconButton.filledTonal(
        tooltip: label,
        onPressed: onOpenTasks,
        icon: Badge(
          isLabelVisible: gained > 0,
          label: Text('+$gained'),
          child: const Icon(Icons.task_alt),
        ),
      ),
    );
  }
}
