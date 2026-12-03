// 应用更新：当前版本、手动检查、更新内容与「前往下载」、自动检查频率。
//
// 检查与版本比较在 Kotlin；应用内不下载 APK，下载与安装由系统浏览器完成（沿用原有流程）。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/me/update_controller.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class UpdatePage extends ConsumerStatefulWidget {
  const UpdatePage({super.key});

  @override
  ConsumerState<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends ConsumerState<UpdatePage> {
  @override
  void initState() {
    super.initState();
    ref.read(updateControllerProvider.notifier).ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(updateControllerProvider);
    final controller = ref.read(updateControllerProvider.notifier);
    final width = AppSpacing.widthOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppTopBar.mediumFlexible(title: MeStrings.updateTitle, automaticallyImplyLeading: true),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.formMaxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              width,
              AppSpacing.lg,
              width,
              AppSpacing.xxxl,
            ),
            children: [
              ListItemGroup(
                semanticLabel: MeStrings.updateTitle,
                children: [
                  ListItem(
                    title: state.hasVersion
                        ? MeStrings.updateVersionLabel(state.version)
                        : MeStrings.updateVersionLabel('—'),
                    subtitle: state.subtitle,
                    leading: const Icon(Icons.verified_outlined),
                  ),
                  ListItem(
                    title: MeStrings.updateCheck,
                    subtitle: state.checking
                        ? MeStrings.updateChecking
                        : MeStrings.updateExternal,
                    leading: const Icon(Icons.refresh),
                    enabled: !state.checking,
                    trailing: state.checking
                        ? const SizedBox(
                            width: AppSizes.icon,
                            height: AppSizes.icon,
                            child: CircularProgressIndicator(
                              strokeWidth: AppSizes.progressStroke,
                            ),
                          )
                        : null,
                    onTap: state.checking ? null : () => _check(controller),
                  ),
                ],
              ),
              if (state.hasAvailable) ...[
                const SizedBox(height: AppSpacing.lg),
                CommonCard(
                  color: scheme.secondaryContainer,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        MeStrings.updateAvailableTitleOf(
                          state.result?.availableVersion ?? '',
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        (state.result?.notes.isNotEmpty ?? false)
                            ? state.result!.notes
                            : MeStrings.updateNotesFallback,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton(
                          onPressed: () => _openDownload(state.result),
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.onSecondaryContainer,
                            foregroundColor: scheme.secondaryContainer,
                          ),
                          child: const Text(MeStrings.updateGoDownload),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SectionTitle(
                title: MeStrings.updatePolicy,
                padding: EdgeInsets.only(
                  top: AppSpacing.xxl,
                  bottom: AppSpacing.sm,
                ),
              ),
              ListItemGroup(
                semanticLabel: MeStrings.updatePolicy,
                children: [
                  for (final policy in AutoUpdateCheckEnum.values)
                    ListItem(
                      title: _policyLabel(policy),
                      selected: state.policy == policy,
                      showChevron: false,
                      leading: Icon(
                        state.policy == policy
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: state.policy == policy
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      trailing: state.policy == policy
                          ? Icon(Icons.check, color: scheme.primary)
                          : null,
                      onTap: () => _setPolicy(controller, policy),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                MeStrings.updatePolicySheetMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                MeStrings.updateExternal,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _check(UpdateController controller) async {
    final result = await controller.check();
    if (!mounted) return;
    if (result == null) {
      _show(ref.read(updateControllerProvider).statusText);
      return;
    }
    if (result.availableVersion.isNotEmpty) {
      final open = await showCommonDialog(
        context,
        title: MeStrings.updateAvailableTitleOf(result.availableVersion),
        content: _notes(result),
        confirmText: MeStrings.updateGoDownload,
        cancelText: MeStrings.updateLater,
      );
      if (open == true) await _openDownload(result);
      return;
    }
    await showCommonDialog(
      context,
      title: MeStrings.updateNoUpdateTitle,
      message: result.message.isNotEmpty
          ? result.message
          : MeStrings.updateLatest,
      confirmText: MeStrings.updateKnow,
      showCancel: false,
    );
  }

  Widget _notes(UpdateCheckResult result) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: AppSizes.dialogScrollMax),
      child: SingleChildScrollView(
        child: Text(
          result.notes.isNotEmpty
              ? result.notes
              : MeStrings.updateNotesFallback,
        ),
      ),
    );
  }

  Future<void> _openDownload(UpdateCheckResult? result) async {
    if (result == null || result.url.isEmpty) return;
    final outcome = await ref
        .read(updateControllerProvider.notifier)
        .openUrl(result.url);
    if (!mounted) return;
    if (outcome.isError) _show(outcome.message);
  }

  Future<void> _setPolicy(
    UpdateController controller,
    AutoUpdateCheckEnum policy,
  ) async {
    final result = await controller.setPolicy(policy);
    if (!mounted) return;
    _show(result.message);
  }

  void _show(String message) {
    if (message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  static String _policyLabel(AutoUpdateCheckEnum policy) => switch (policy) {
    AutoUpdateCheckEnum.off => MeStrings.updatePolicyOff,
    AutoUpdateCheckEnum.onOpen => MeStrings.updatePolicyOnOpen,
    AutoUpdateCheckEnum.daily => MeStrings.updatePolicyDaily,
    AutoUpdateCheckEnum.weekly => MeStrings.updatePolicyWeekly,
  };
}
