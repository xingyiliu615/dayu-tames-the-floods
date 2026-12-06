// 应用更新：当前版本、更新源、检查、应用内下载/校验/安装与自动检查频率。
//
// 检查、版本比较、下载、SHA-256 与 APK 身份校验全部在 Kotlin；Dart 只展示状态。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dayu_zhishui/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/me/update_controller.dart';
import 'package:dayu_zhishui/features/me/update_prompt_store.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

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
      appBar: AppTopBar.mediumFlexible(
        title: MeStrings.updateTitle,
        automaticallyImplyLeading: true,
      ),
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
              const SectionTitle(
                title: MeStrings.updateSource,
                padding: EdgeInsets.only(
                  top: AppSpacing.xxl,
                  bottom: AppSpacing.sm,
                ),
              ),
              ListItemGroup(
                semanticLabel: MeStrings.updateSource,
                children: [
                  for (final source in UpdateSourceEnum.values)
                    ListItem(
                      title: _sourceLabel(source),
                      selected: state.source == source,
                      showChevron: false,
                      leading: Icon(
                        state.source == source
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: state.source == source
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      onTap: () => _setSource(controller, source),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                MeStrings.updateSourceHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (state.hasAvailable) ...[
                const SizedBox(height: AppSpacing.lg),
                _availableCard(state, controller, theme, scheme),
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

  Widget _availableCard(
    UpdateState state,
    UpdateController controller,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final phase = state.downloadPhase;
    final downloading = state.downloading;
    final ready = state.downloadReady;
    final failed = phase == 'failed';
    final installed = phase == 'installed';

    return CommonCard(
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
          if (downloading) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              MeStrings.updateDownloading,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            WavyProgressIndicator(
              value: state.downloadProgress / 100,
              semanticsValue: '${state.downloadProgress}%',
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => _cancel(controller),
              child: const Text(MeStrings.updateCancelDownload),
            ),
          ] else if (ready) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              MeStrings.updateDownloadReady,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              MeStrings.updateInstallHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                onPressed: () => _install(controller),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.onSecondaryContainer,
                  foregroundColor: scheme.secondaryContainer,
                ),
                child: const Text(MeStrings.updateInstall),
              ),
            ),
          ] else ...[
            if (failed) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${MeStrings.updateDownloadFailed}${state.downloadMessage}',
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
            if (installed) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                state.downloadMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => _openDownload(state.result),
                    child: const Text(MeStrings.updateReleasePage),
                  ),
                  FilledButton(
                    onPressed: () => _startDownload(controller),
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.onSecondaryContainer,
                      foregroundColor: scheme.secondaryContainer,
                    ),
                    child: Text(
                      failed
                          ? MeStrings.updateRetry
                          : MeStrings.updateDownloadAndInstall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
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
      final download = await showCommonDialog(
        context,
        title: MeStrings.updateAvailableTitleOf(result.availableVersion),
        content: _notes(result),
        confirmText: MeStrings.updateDownloadAndInstall,
        cancelText: MeStrings.updateLater,
      );
      if (download != true) {
        // 与自动检查共用同一条「稍后」冷却，避免回到首页又立刻弹出。
        await UpdatePromptStore.suppressForDay();
        return;
      }
      await _startDownload(controller);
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

  Future<void> _startDownload(UpdateController controller) async {
    final result = await controller.startDownload();
    if (!mounted) return;
    if (result.isError) _show(result.message);
  }

  Future<void> _cancel(UpdateController controller) async {
    final result = await controller.cancelDownload();
    if (!mounted) return;
    _show(result.message);
  }

  Future<void> _install(UpdateController controller) async {
    final result = await controller.install();
    if (!mounted) return;
    if (!result.isError) {
      _show(result.message);
      return;
    }
    final allow = await showCommonDialog(
      context,
      title: MeStrings.updateInstall,
      message: result.message,
      confirmText: MeStrings.updateOpenInstallSettings,
      cancelText: MeStrings.updateLater,
    );
    if (allow == true) await controller.openInstallSettings();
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

  Future<void> _setSource(
    UpdateController controller,
    UpdateSourceEnum source,
  ) async {
    final result = await controller.setSource(source);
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

  static String _sourceLabel(UpdateSourceEnum source) => switch (source) {
    UpdateSourceEnum.auto => MeStrings.updateSourceAuto,
    UpdateSourceEnum.github => MeStrings.updateSourceGithub,
    UpdateSourceEnum.gitee => MeStrings.updateSourceGitee,
  };
}
