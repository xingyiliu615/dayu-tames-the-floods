// 添加设备：扫码 + 手动输入；解析/重复判断/写入全部在原生。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/device_add/add_device_controller.dart';
import 'package:water_widget/features/device_add/add_device_state.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_device_add.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class AddDevicePage extends ConsumerStatefulWidget {
  const AddDevicePage({super.key, this.startWithScan = false});

  /// 从首页 FAB menu 的「扫码添加」进入时，首帧后自动打开扫码。
  final bool startWithScan;

  @override
  ConsumerState<AddDevicePage> createState() => _AddDevicePageState();
}

class _AddDevicePageState extends ConsumerState<AddDevicePage> {
  final TextEditingController _input = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(addDeviceControllerProvider.notifier).ensureLoaded();
        if (widget.startWithScan) {
          unawaited(_scan());
        }
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addDeviceControllerProvider);
    final controller = ref.read(addDeviceControllerProvider.notifier);
    final width = AppSpacing.widthOf(context);

    return Scaffold(
      appBar: AppTopBar.small(title: DeviceAddStrings.title, automaticallyImplyLeading: true),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.contentMaxWidth,
            ),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                width,
                AppSpacing.sm,
                width,
                AppSpacing.xxl,
              ),
              children: [
                _header(context),
                const SizedBox(height: AppSpacing.lg),
                if (state.deviceLoadFailed) ...[
                  InlineErrorNotice(
                    title: DeviceAddStrings.syncFailed,
                    message: state.deviceLoadError.isEmpty
                        ? DeviceAddStrings.offlineHint
                        : state.deviceLoadError,
                    onRetry: controller.loadDevices,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                CommonCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _input,
                        enabled: !state.busy,
                        textInputAction: TextInputAction.done,
                        keyboardType: TextInputType.text,
                        decoration: const InputDecoration(
                          labelText: DeviceAddStrings.fieldLabel,
                          helperText: DeviceAddStrings.fieldHelper,
                        ),
                        onChanged: _onChanged,
                        onSubmitted: (_) => _save(state),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _preview(context, state),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: state.busy ? null : _scan,
                        icon: state.scanning
                            ? const SizedBox(
                                width: AppSizes.iconSm,
                                height: AppSizes.iconSm,
                                child: CircularProgressIndicator(
                                  strokeWidth: AppSizes.progressStroke,
                                ),
                              )
                            : const Icon(Icons.qr_code_scanner),
                        label: Text(
                          state.scanning
                              ? DeviceAddStrings.scanOpening
                              : DeviceAddStrings.scan,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: state.busy ? null : () => _save(state),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(
                      state.saving
                          ? DeviceAddStrings.saving
                          : DeviceAddStrings.save,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: const Text(DeviceAddStrings.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    return CommonCard(
      color: theme.colorScheme.primaryContainer,
      child: Row(
        children: [
          Icon(
            Icons.add_circle_outline,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DeviceAddStrings.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  DeviceAddStrings.subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _preview(BuildContext context, AddDeviceState state) {
    if (state.duplicate) {
      return const StatusChip(
        label: DeviceAddStrings.duplicatePreview,
        tone: StatusTone.warning,
      );
    }
    if (state.previewError.isNotEmpty) {
      return Text(
        state.previewError,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.error),
      );
    }
    if (state.previewDeviceId.isNotEmpty) {
      return Text(
        DeviceAddStrings.preview(state.previewDeviceId),
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
    }
    return const SizedBox.shrink();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      unawaited(ref.read(addDeviceControllerProvider.notifier).inspect(value));
    });
  }

  Future<void> _scan() async {
    final outcome = await ref.read(addDeviceControllerProvider.notifier).scan();
    if (!mounted) return;
    if (outcome.permissionDenied) {
      await _showPermissionGuide(outcome.error);
      return;
    }
    if (outcome.cancelled) return;
    if (outcome.error.isNotEmpty) {
      _showMessage(DeviceAddStrings.scanFailedTitle, outcome.error);
      return;
    }
    if (outcome.deviceId.isEmpty) return;
    _input.text = outcome.deviceId;
    _input.selection = TextSelection.collapsed(offset: _input.text.length);
    _showMessage(DeviceAddStrings.scanned, outcome.deviceId);
    unawaited(
      ref.read(addDeviceControllerProvider.notifier).inspect(outcome.deviceId),
    );
  }

  Future<void> _showPermissionGuide(String nativeMessage) async {
    final choice = await CommonBottomSheet.show<String>(
      context,
      title: DeviceAddStrings.permissionTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            nativeMessage.isEmpty
                ? DeviceAddStrings.permissionMessage
                : '$nativeMessage\n${DeviceAddStrings.permissionMessage}',
          ),
          const SizedBox(height: AppSpacing.md),
          ListItem(
            title: DeviceAddStrings.permissionSettings,
            leading: const Icon(Icons.settings_outlined),
            onTap: () => Navigator.of(context).pop('settings'),
          ),
          ListItem(
            title: DeviceAddStrings.permissionRetry,
            leading: const Icon(Icons.refresh),
            onTap: () => Navigator.of(context).pop('retry'),
          ),
          ListItem(
            title: DeviceAddStrings.permissionManual,
            leading: const Icon(Icons.keyboard_outlined),
            onTap: () => Navigator.of(context).pop('manual'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'settings':
        await ref.read(addDeviceControllerProvider.notifier).openAppSettings();
      case 'retry':
        await _scan();
      case 'manual':
      default:
        break;
    }
  }

  Future<void> _save(AddDeviceState state) async {
    final outcome = await ref
        .read(addDeviceControllerProvider.notifier)
        .save(_input.text);
    if (!mounted) return;
    if (outcome.isSuccess) {
      Navigator.of(context)
          .pop(AddDeviceOutcome(message: outcome.message, added: true));
      return;
    }
    _showMessage(
      outcome.status == AddDeviceSaveStatus.invalid
          ? DeviceAddStrings.invalidTitle
          : AppStrings.loadFailedTitle,
      outcome.message,
    );
  }

  void _showMessage(String title, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(message.isEmpty ? title : '$title：$message')),
    );
  }
}
