// 首页设备分区：标题 + 唯一添加入口（官方 FAB menu）+ 列表 / 空态 / 非致命提示。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/home/home_state.dart';
import 'package:dayu_zhishui/features/home/widgets/home_device_tile.dart';
import 'package:dayu_zhishui/features/home/widgets/home_notice.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class HomeDeviceSection extends StatelessWidget {
  const HomeDeviceSection({
    super.key,
    required this.state,
    required this.onAddDevice,
    required this.onScanDevice,
    required this.onStart,
    required this.onStop,
    required this.onSetDefault,
    required this.onRename,
    required this.onDelete,
    required this.onGoToMe,
    required this.onRetrySync,
  });

  final HomeState state;

  /// 手动输入（FAB menu「手动输入」）。
  final VoidCallback onAddDevice;

  /// 扫码添加（FAB menu「扫码添加」）。
  final VoidCallback onScanDevice;
  final void Function(DeviceInfo device) onStart;
  final void Function(DeviceInfo device) onStop;
  final void Function(DeviceInfo device) onSetDefault;
  final void Function(DeviceInfo device) onRename;
  final void Function(DeviceInfo device) onDelete;
  final VoidCallback onGoToMe;
  final VoidCallback onRetrySync;

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);
    final devices = state.devices;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: AppStrings.devicesSection,
          padding: EdgeInsets.fromLTRB(
            width,
            AppSpacing.xxl,
            width,
            AppSpacing.sm,
          ),
          trailing: M3EFabMenu(
            items: [
              M3EFabMenuItem(
                icon: const Icon(Icons.qr_code_scanner),
                label: AppStrings.addDeviceScan,
                onPressed: onScanDevice,
              ),
              M3EFabMenuItem(
                icon: const Icon(Icons.keyboard_alt_outlined),
                label: AppStrings.addDeviceManual,
                onPressed: onAddDevice,
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.deviceError != null) ...[
                InlineErrorNotice(
                  title: AppStrings.deviceSyncFailed,
                  message: state.deviceError!.message,
                  onRetry: onRetrySync,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (!state.hasAppToken) ...[
                HomeWaterLoginNotice(onGoToMe: onGoToMe),
                const SizedBox(height: AppSpacing.md),
              ],
              if (devices.isEmpty)
                const EmptyState(
                  icon: Icons.water_drop_outlined,
                  title: AppStrings.devicesEmptyTitle,
                  message: AppStrings.devicesEmptyMessage,
                )
              else
                // F4：设备增删用 AnimatedList（插入展开、移除收起），
                // 默认设备切换由 CommonCard 的隐式颜色/形状动画表达。
                AnimatedItemList<DeviceInfo>(
                  items: devices,
                  idOf: (device) => device.id,
                  spacing: AppSpacing.md,
                  itemBuilder: (context, device, animation) => HomeDeviceTile(
                    device: device,
                    state: state,
                    onStart: () => onStart(device),
                    onStop: () => onStop(device),
                    onSetDefault: () => onSetDefault(device),
                    onRename: () => onRename(device),
                    onDelete: () => onDelete(device),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
