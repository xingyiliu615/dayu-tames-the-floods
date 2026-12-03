// 水量显示与兑换比例：显示开关、金额↔水量统一比例、恢复默认、说明。
//
// 数值校验与保存全部由 SettingsApi 完成（沿用 WaterUsageSettings），错误文案原样展示。
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/me/water_usage_controller.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class WaterUsagePage extends ConsumerStatefulWidget {
  const WaterUsagePage({super.key});

  @override
  ConsumerState<WaterUsagePage> createState() => _WaterUsagePageState();
}

class _WaterUsagePageState extends ConsumerState<WaterUsagePage> {
  @override
  void initState() {
    super.initState();
    ref.read(waterUsageControllerProvider.notifier).ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(waterUsageControllerProvider);
    final controller = ref.read(waterUsageControllerProvider.notifier);

    return Scaffold(
      appBar: AppTopBar.small(title: MeStrings.waterTitle, automaticallyImplyLeading: true),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.formMaxWidth),
          child: switch (state.status) {
            WaterUsageStatus.loading => _loading(),
            WaterUsageStatus.error => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                EmptyState(
                  isError: true,
                  icon: Icons.cloud_off,
                  title: MeStrings.meLoadFailed,
                  message:
                      state.error?.message ?? MeStrings.meLoadFailedMessage,
                  action: FilledButton(
                    onPressed: controller.load,
                    child: const Text(AppStrings.retry),
                  ),
                ),
              ],
            ),
            WaterUsageStatus.data => _form(state, controller),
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
        LoadingSkeleton(height: 56),
        SizedBox(height: AppSpacing.lg),
        LoadingSkeleton(height: 120),
        SizedBox(height: AppSpacing.lg),
        LoadingSkeleton(height: 56),
      ],
    );
  }

  Widget _form(WaterUsageState state, WaterUsageController controller) {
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
        ListItemGroup(
          semanticLabel: MeStrings.waterVisible,
          children: [
            SwitchListItem(
              title: MeStrings.waterVisible,
              subtitle: MeStrings.waterVisibleSubtitle,
              leading: const Icon(Icons.water_drop_outlined),
              value: state.visible,
              onChanged: controller.setVisible,
            ),
          ],
        ),
        const SectionTitle(
          title: MeStrings.waterRatioSection,
          padding: EdgeInsets.only(top: AppSpacing.xxl, bottom: AppSpacing.sm),
        ),
        CommonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: ValueKey<String>('water-amount-${state.formRevision}'),
                initialValue: state.amountYuan,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: const InputDecoration(
                  labelText: MeStrings.waterAmountLabel,
                  hintText: MeStrings.waterAmountHint,
                ),
                onChanged: controller.setAmount,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: ValueKey<String>('water-volume-${state.formRevision}'),
                initialValue: state.volumeMl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: const InputDecoration(
                  labelText: MeStrings.waterVolumeLabel,
                  hintText: MeStrings.waterVolumeHint,
                ),
                onChanged: controller.setVolume,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: state.saving ? null : controller.restoreDefaults,
                  child: const Text(MeStrings.waterRestoreDefault),
                ),
              ),
              Text(
                MeStrings.waterDefaultHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          MeStrings.waterExplanation,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (state.saveError != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            child: Text(
              state.saveError!,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Semantics(
          button: true,
          enabled: !state.saving,
          label: AppStrings.save,
          child: ExcludeSemantics(
            child: FilledButton(
              onPressed: state.saving ? null : () => _save(controller),
              child: state.saving
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: AppSizes.icon,
                          height: AppSizes.icon,
                          child: CircularProgressIndicator(
                            strokeWidth: AppSizes.progressStroke,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(AppStrings.loading),
                      ],
                    )
                  : const Text(AppStrings.save),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _save(WaterUsageController controller) async {
    final result = await controller.save();
    if (!mounted) return;
    if (!result.isError) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(result.message)));
      Navigator.of(context).pop(true);
    }
  }
}
