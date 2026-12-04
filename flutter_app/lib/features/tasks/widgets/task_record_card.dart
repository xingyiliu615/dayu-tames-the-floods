// 运行记录：按账号分组，每条显示时间、结果图标+文字与已核验的积分变化。
//
// 结果与积分数值全部来自核心（经 bridge 结构化），这里只负责呈现与展开/收起。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/l10n/strings_tasks.dart';
import 'package:dayu_zhishui/theme/app_color_scheme.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/theme/app_typography.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

/// 一个账号的运行记录分组（[records] 最新在前）。
@immutable
class TaskRecordGroup {
  const TaskRecordGroup({required this.accountLabel, required this.records});

  final String accountLabel;
  final List<TaskRunRecord> records;
}

/// 按脱敏账号分组并按核心时间线倒序（最新在前）；空账号名归入「整体运行」。
List<TaskRecordGroup> groupTaskRecords(List<TaskRunRecord> records) {
  final groups = <String, List<TaskRunRecord>>{};
  for (final record in records) {
    groups
        .putIfAbsent(record.accountLabel, () => <TaskRunRecord>[])
        .add(record);
  }
  final labels = groups.keys.toList()..sort((a, b) => a.compareTo(b));
  return <TaskRecordGroup>[
    for (final label in labels)
      TaskRecordGroup(
        accountLabel: label,
        records: groups[label]!.reversed.toList(growable: false),
      ),
  ];
}

class TaskAccountRecordCard extends StatefulWidget {
  const TaskAccountRecordCard({super.key, required this.group});

  final TaskRecordGroup group;

  @override
  State<TaskAccountRecordCard> createState() => _TaskAccountRecordCardState();
}

class _TaskAccountRecordCardState extends State<TaskAccountRecordCard> {
  static const int _collapsedCount = 3;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final group = widget.group;
    final visible = _expanded
        ? group.records
        : group.records.take(_collapsedCount).toList(growable: false);
    final title = group.accountLabel.isEmpty
        ? TasksStrings.overallGroup
        : group.accountLabel;

    return CommonCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      semanticLabel: '$title，${TasksStrings.groupCount(group.records.length)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: text.titleSmall!.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            TasksStrings.groupCount(group.records.length),
            style: text.bodySmall!.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var index = 0; index < visible.length; index++) ...[
            if (index > 0)
              Divider(
                height: AppSpacing.xs,
                thickness: AppSizes.dividerThickness,
                color: scheme.outlineVariant.withValues(alpha: 0.55),
              ),
            TaskRecordRow(record: visible[index]),
          ],
          if (group.records.length > _collapsedCount)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded
                      ? TasksStrings.collapseRecords
                      : TasksStrings.expandRecords(group.records.length),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TaskRecordRow extends StatelessWidget {
  const TaskRecordRow({super.key, required this.record});

  final TaskRunRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final status = AppStatusColors.of(context);
    final (icon, tone, iconLabel) = switch (record) {
      TaskRunRecord(failure: true) => (
        Icons.error_outline,
        scheme.error,
        TasksStrings.recordFailure,
      ),
      TaskRunRecord(verified: true) => (
        Icons.check_circle_outline,
        status.success,
        TasksStrings.recordVerified,
      ),
      _ => (
        Icons.info_outline,
        scheme.onSurfaceVariant,
        TasksStrings.recordInfo,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxs),
            child: Icon(
              icon,
              size: AppSizes.icon,
              color: tone,
              semanticLabel: iconLabel,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  record.text,
                  style: text.bodySmall!.copyWith(color: scheme.onSurface),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      record.time,
                      style: AppTypography.tabular(
                        text.labelSmall!.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (record.verified)
                      StatusChip(
                        label: TasksStrings.verifiedChip('${record.gained}'),
                        tone: StatusTone.success,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
