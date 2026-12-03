// 设备卡片：名称/设备号、默认标记、启停主按钮、溢出菜单。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/home/home_state.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

enum DeviceMenuAction { setDefault, rename, delete }

class HomeDeviceTile extends StatelessWidget {
  const HomeDeviceTile({
    super.key,
    required this.device,
    required this.state,
    required this.onStart,
    required this.onStop,
    required this.onSetDefault,
    required this.onRename,
    required this.onDelete,
  });

  final DeviceInfo device;
  final HomeState state;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onSetDefault;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDefault = device.isControlCenterDevice;
    final running = state.isRunning(device.id);
    final starting = state.isStarting(device.id);
    final stopping = state.isStopping(device.id);
    final busy = starting || stopping;

    return CommonCard(
      selected: isDefault,
      showSelectedMark: false,
      padding: const EdgeInsets.all(AppSpacing.md),
      semanticLabel: [
        device.name,
        '${AppStrings.deviceIdPrefix} ${device.id}',
        if (isDefault) AppStrings.deviceDefault,
        running ? AppStrings.deviceRunning : AppStrings.deviceStart,
      ].join('，'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        size: AppSizes.icon,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          device.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (isDefault) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Semantics(
                          label: AppStrings.deviceDefault,
                          child: Icon(
                            Icons.push_pin,
                            size: AppSizes.iconSm,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              PopupMenuButton<DeviceMenuAction>(
                tooltip: AppStrings.deviceMenu,
                icon: const Icon(Icons.more_vert),
                onSelected: (action) {
                  switch (action) {
                    case DeviceMenuAction.setDefault:
                      onSetDefault();
                    case DeviceMenuAction.rename:
                      onRename();
                    case DeviceMenuAction.delete:
                      onDelete();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem<DeviceMenuAction>(
                    value: DeviceMenuAction.setDefault,
                    enabled: !isDefault,
                    child: Row(
                      children: [
                        Icon(
                          Icons.push_pin_outlined,
                          color: isDefault ? null : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        const Text(AppStrings.deviceMenuSetDefault),
                      ],
                    ),
                  ),
                  const PopupMenuItem<DeviceMenuAction>(
                    value: DeviceMenuAction.rename,
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined),
                        SizedBox(width: AppSpacing.md),
                        Text(AppStrings.deviceMenuRename),
                      ],
                    ),
                  ),
                  PopupMenuItem<DeviceMenuAction>(
                    value: DeviceMenuAction.delete,
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: scheme.error),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          AppStrings.deviceMenuDelete,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  // 运行中在设备号下方显示波浪进度（M3 Expressive）；行高由右侧
                  // 48dp 按钮决定，进度出现/消失不会挤动按钮（AGENTS §G）。
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        device.id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (running) ...[
                        const SizedBox(height: AppSpacing.xs),
                        WavyProgressIndicator(
                          color: scheme.primary,
                          trackColor: scheme.surfaceContainerHighest,
                          height: AppSpacing.sm,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              MorphActionButton(
                morphed: running,
                busy: busy,
                busyLabel: stopping
                    ? AppStrings.deviceStopping
                    : AppStrings.deviceStarting,
                idleLabel: AppStrings.deviceStart,
                morphedLabel: AppStrings.deviceStop,
                idleIcon: Icons.play_arrow_rounded,
                morphedIcon: Icons.stop_rounded,
                onPressed: busy ? null : (running ? onStop : onStart),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
