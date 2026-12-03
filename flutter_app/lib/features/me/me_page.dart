// 我的：当前账号卡 + 账号管理（唯一切换入口）+ 设置分组；debug 构建保留调试入口。
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/debug/debug_home.dart';
import 'package:water_widget/features/login/login_page.dart';
import 'package:water_widget/features/me/appearance_page.dart';
import 'package:water_widget/features/me/about_page.dart';
import 'package:water_widget/features/me/me_controller.dart';
import 'package:water_widget/features/me/me_state.dart';
import 'package:water_widget/features/me/update_controller.dart';
import 'package:water_widget/features/me/update_page.dart';
import 'package:water_widget/features/me/water_usage_page.dart';
import 'package:water_widget/features/me/widgets/account_tile.dart';
import 'package:water_widget/features/me/widgets/current_account_card.dart';
import 'package:water_widget/features/me/widgets/me_settings_section.dart';
import 'package:water_widget/features/me/widgets/me_skeleton.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class MePage extends ConsumerStatefulWidget {
  const MePage({super.key});

  @override
  ConsumerState<MePage> createState() => _MePageState();
}

class _MePageState extends ConsumerState<MePage> {
  @override
  void initState() {
    super.initState();
    ref.read(meControllerProvider.notifier).ensureLoaded();
    ref.read(updateControllerProvider.notifier).ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(meControllerProvider);
    final update = ref.watch(updateControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(MeStrings.meTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: switch (state.status) {
              MeStatus.loading => const MeSkeleton(),
              MeStatus.error => _statusScroll(
                  EmptyState(
                    isError: true,
                    icon: Icons.cloud_off,
                    title: MeStrings.meLoadFailed,
                    message: state.error?.message ?? MeStrings.meLoadFailedMessage,
                    action: FilledButton(
                      onPressed: () =>
                          ref.read(meControllerProvider.notifier).load(),
                      child: const Text(AppStrings.retry),
                    ),
                  ),
                ),
              MeStatus.empty || MeStatus.data =>
                _content(state, update.subtitle),
            },
          ),
        ),
      ),
    );
  }

  Widget _statusScroll(Widget child) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }

  Widget _content(MeState state, String updateSubtitle) {
    final width = AppSpacing.widthOf(context);
    final controller = ref.read(meControllerProvider.notifier);
    final accounts = state.accounts;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: AppSpacing.xxl,
      ),
      children: [
        if (state.hasRefreshError) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width),
            child: InlineErrorNotice(
              title: MeStrings.meRefreshFailed,
              message: state.error?.message ?? '',
              onRetry: controller.refresh,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width),
          child: CurrentAccountCard(account: state.currentAccount),
        ),
        SectionTitle(
          title: MeStrings.accountSection,
          padding: EdgeInsets.fromLTRB(
            width,
            AppSpacing.xxl,
            width,
            AppSpacing.sm,
          ),
          trailing: accounts.isEmpty
              ? null
              : TextButton.icon(
                  onPressed: () => _openLogin(),
                  icon: const Icon(Icons.add, size: AppSizes.icon),
                  label: const Text(MeStrings.accountAdd),
                ),
        ),
        if (accounts.isEmpty)
          EmptyState(
            icon: Icons.person_add_alt_1_outlined,
            title: MeStrings.accountEmptyTitle,
            message: MeStrings.accountEmptyMessage,
            action: FilledButton(
              onPressed: () => _openLogin(),
              child: const Text(MeStrings.accountAdd),
            ),
          )
        else ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width),
            child: Text(
              MeStrings.accountSectionHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          for (final account in accounts)
            Padding(
              padding: EdgeInsets.fromLTRB(
                width,
                AppSpacing.md,
                width,
                AppSpacing.none,
              ),
              child: AccountTile(
                account: account,
                busy: state.isBusy(account.accountId),
                checking: state.isChecking(account.accountId),
                onSelect: () => _switchAccount(account),
                onRelogin: (app) => _relogin(account, app: app),
                onCheckStatus: () => _checkStatus(account),
                onCopy: (app) => _copy(account, app: app),
                onDelete: () => _delete(account),
              ),
            ),
        ],
        MeSettingsSection(
          waterUsage: state.waterUsage,
          updateSubtitle: updateSubtitle,
          onAppearance: () => _push(const AppearancePage()),
          onWater: _openWaterUsage,
          onUpdate: () => _push(const UpdatePage()),
          onAbout: () => _push(const AboutPage()),
        ),
        if (kDebugMode) _debugEntry(width),
      ],
    );
  }

  Widget _debugEntry(double width) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: AppStrings.debugSection,
          padding: EdgeInsets.fromLTRB(
            width,
            AppSpacing.xxl,
            width,
            AppSpacing.sm,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width),
          child: CommonCard(
            semanticLabel: AppStrings.openDebugTools,
            onTap: () => _push(const DebugHome()),
            child: const InfoHeader(
              title: AppStrings.openDebugTools,
              icon: Icons.bug_report_outlined,
              padding: EdgeInsets.zero,
              trailing: Icon(Icons.chevron_right),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(meControllerProvider.notifier).refresh(),
      ref.read(updateControllerProvider.notifier).load(),
    ]);
  }

  Future<void> _openLogin({
    LoginPlatformEnum platform = LoginPlatformEnum.app,
    String maskedPhone = '',
  }) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => LoginPage(
          initialPlatform: platform,
          maskedPhone: maskedPhone,
        ),
      ),
    );
    if (!mounted || changed != true) return;
    await ref.read(meControllerProvider.notifier).reloadForAccountChange();
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  Future<void> _openWaterUsage() async {
    await _push(const WaterUsagePage());
    if (!mounted) return;
    await ref.read(meControllerProvider.notifier).reloadWaterUsage();
  }

  Future<void> _switchAccount(AccountSummary account) async {
    final result =
        await ref.read(meControllerProvider.notifier).switchAccount(account);
    if (!mounted) return;
    _show(result);
  }

  Future<void> _relogin(AccountSummary account, {required bool app}) async {
    await _openLogin(
      platform: app ? LoginPlatformEnum.app : LoginPlatformEnum.alipay,
      maskedPhone: account.maskedPhone,
    );
  }

  Future<void> _checkStatus(AccountSummary account) async {
    final result = await ref
        .read(meControllerProvider.notifier)
        .checkLoginStatus(account.accountId);
    if (!mounted) return;
    _show(result);
  }

  Future<void> _copy(AccountSummary account, {required bool app}) async {
    final confirmed = await showCommonDialog(
      context,
      title: MeStrings.accountCopyTitle,
      message: MeStrings.accountCopyMessage,
      confirmText: MeStrings.accountCopyConfirm,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final result = await ref
        .read(meControllerProvider.notifier)
        .copyToken(account.accountId, app: app);
    if (!mounted) return;
    _show(result);
  }

  Future<void> _delete(AccountSummary account) async {
    final confirmed = await showCommonDialog(
      context,
      title: MeStrings.accountDeleteTitle,
      message: '${MeStrings.accountDeleteMessage}\n${account.maskedPhone}',
      confirmText: MeStrings.accountDelete,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final result =
        await ref.read(meControllerProvider.notifier).deleteAccount(account);
    if (!mounted) return;
    _show(result);
  }

  void _show(MeActionResult result) {
    if (result.message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
  }
}
