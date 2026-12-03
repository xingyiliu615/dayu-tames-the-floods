// 自动任务：开启/关闭、每日执行时间、精确闹钟授权、忽略电池优化。
//
// 与旧版 AutoTaskSettings.kt 对齐：开关直接写 AutoTasks 并重新调度；时间用系统时间选择器；
// 未授予精确闹钟权限时显示「待授权」和授权按钮；从系统设置返回后重新读取状态。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/me/auto_task_controller.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class AutoTaskPage extends ConsumerStatefulWidget {
  const AutoTaskPage({super.key});

  @override
  ConsumerState<AutoTaskPage> createState() => _AutoTaskPageState();
}

class _AutoTaskPageState extends ConsumerState<AutoTaskPage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(autoTaskControllerProvider.notifier).ensureLoaded();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 对应旧版 AutoTaskSettings 的 DisposableEffect(ON_RESUME)：从系统设置返回后刷新授权状态。
    if (state == AppLifecycleState.resumed) {
      ref.read(autoTaskControllerProvider.notifier).reloadQuietly();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(autoTaskControllerProvider);
    final controller = ref.read(autoTaskControllerProvider.notifier);

    return Scaffold(
      appBar: AppTopBar.mediumFlexible(title: MeStrings.autoTaskTitle, automaticallyImplyLeading: true),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.formMaxWidth),
          child: switch (state.status) {
            AutoTaskStatus.loading => _loading(),
            AutoTaskStatus.error => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                EmptyState(
                  isError: true,
                  icon: Icons.cloud_off,
                  title: MeStrings.autoTaskLoadFailed,
                  message:
                      state.error?.message ??
                      MeStrings.autoTaskLoadFailedMessage,
                  action: FilledButton(
                    onPressed: controller.load,
                    child: const Text(AppStrings.retry),
                  ),
                ),
              ],
            ),
            AutoTaskStatus.data => _content(state, controller),
          },
        ),
      ),
    );
  }

  Widget _loading() {
    return ListView(
      padding: AppSpacing.pageOf(context),
      children: const [
        SizedBox(height: AppSpacing.lg),
        LoadingSkeleton(height: 72),
        SizedBox(height: AppSpacing.lg),
        LoadingSkeleton(height: 72),
        SizedBox(height: AppSpacing.lg),
        LoadingSkeleton(height: 56),
      ],
    );
  }

  Widget _content(AutoTaskState state, AutoTaskController controller) {
    final width = AppSpacing.widthOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        width,
        AppSpacing.lg,
        width,
        AppSpacing.xxxl,
      ),
      children: [
        CommonCard(
          child: Text(
            MeStrings.autoTaskDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ListItemGroup(
          semanticLabel: MeStrings.autoTaskTitle,
          children: [
            SwitchListItem(
              title: MeStrings.autoTaskEnable,
              subtitle: _statusText(state),
              leading: const Icon(Icons.schedule_outlined),
              value: state.enabled,
              onChanged: state.busy ? null : controller.setEnabled,
            ),
            ListItem(
              title: MeStrings.autoTaskTime,
              subtitle: MeStrings.autoTaskEveryDay(state.timeText),
              leading: const Icon(Icons.timer_outlined),
              trailing: Text(state.timeText),
              showChevron: true,
              enabled: state.enabled && !state.busy,
              onTap: state.enabled && !state.busy
                  ? () => _pickTime(state)
                  : null,
            ),
          ],
        ),
        if (state.needsExactAlarmPermission) ...[
          const SizedBox(height: AppSpacing.lg),
          CommonCard(
            color: scheme.secondaryContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  MeStrings.autoTaskExactAlarmNeeded,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton(
                    onPressed: () async {
                      final result = await controller.openExactAlarmSettings();
                      if (!mounted) return;
                      _show(result.message);
                    },
                    child: const Text(MeStrings.autoTaskAllowExactAlarm),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        ListItemGroup(
          semanticLabel: MeStrings.autoTaskBattery,
          children: [
            ListItem(
              title: state.ignoringBatteryOptimizations
                  ? MeStrings.autoTaskBatteryDone
                  : MeStrings.autoTaskBattery,
              subtitle: MeStrings.autoTaskBatteryHint,
              leading: const Icon(Icons.battery_saver_outlined),
              showChevron: !state.ignoringBatteryOptimizations,
              enabled: !state.ignoringBatteryOptimizations && !state.busy,
              onTap: state.ignoringBatteryOptimizations || state.busy
                  ? null
                  : () async {
                      final result = await controller
                          .openBatteryOptimizationSettings();
                      if (!mounted) return;
                      _show(result.message);
                    },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          MeStrings.autoTaskExplanation,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  String _statusText(AutoTaskState state) {
    if (!state.enabled) return MeStrings.autoTaskOff;
    if (state.needsExactAlarmPermission) return MeStrings.autoTaskPendingAuth;
    return MeStrings.autoTaskEveryDay(state.timeText);
  }

  Future<void> _pickTime(AutoTaskState state) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: state.hour, minute: state.minute),
      helpText: MeStrings.autoTaskTime,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !mounted) return;
    final result = await ref
        .read(autoTaskControllerProvider.notifier)
        .setTime(picked.hour, picked.minute);
    if (!mounted) return;
    _show(result.message);
  }

  void _show(String message) {
    if (message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
