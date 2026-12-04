// 首页：额度卡 + 消费统计 + 设备列表。四种状态 + 登录失效；只用下拉刷新。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/nav_bar_scope.dart';
import 'package:dayu_zhishui/app/app_routes.dart';
import 'package:dayu_zhishui/app/app_top_bar.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/home/home_controller.dart';
import 'package:dayu_zhishui/features/home/home_state.dart';
import 'package:dayu_zhishui/features/home/widgets/home_device_section.dart';
import 'package:dayu_zhishui/features/home/widgets/home_metrics_section.dart';
import 'package:dayu_zhishui/features/home/widgets/home_quota_card.dart';
import 'package:dayu_zhishui/features/home/widgets/home_skeleton.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/theme/app_haptics.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, required this.onOpenMe});

  /// 切换到「我的」页（登录失效 / 未登录 / 需完成用水登录时使用）。
  final VoidCallback onOpenMe;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with WidgetsBindingObserver {
  DateTime? _lastResumeRefresh;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(homeControllerProvider.notifier).ensureLoaded();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 对应原 ConfigActivity.onResume：回到前台时静默刷新额度/统计/设备（不显示刷新按钮）。
    if (state != AppLifecycleState.resumed) return;
    if (!ref.read(homeControllerProvider).hasData) return;
    final now = DateTime.now();
    final last = _lastResumeRefresh;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      return;
    }
    _lastResumeRefresh = now;
    unawaited(ref.read(homeControllerProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeControllerProvider);
    final controller = ref.read(homeControllerProvider.notifier);

    return Scaffold(
      appBar: AppTopBar.largeFlexible(title: AppStrings.homeTitle),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: M3ERefreshIndicator(
            onRefresh: controller.refresh,
            child: switch (state.status) {
              HomeStatus.loading => const HomeSkeleton(),
              HomeStatus.error => _statusScroll(
                EmptyState(
                  isError: true,
                  icon: Icons.cloud_off,
                  title: AppStrings.loadFailedTitle,
                  message: _messageWith(
                    state.error?.message,
                    AppStrings.loadFailedMessage,
                  ),
                  action: FilledButton(
                    onPressed: controller.load,
                    child: const Text(AppStrings.retry),
                  ),
                ),
              ),
              HomeStatus.empty => _statusScroll(
                EmptyState(
                  icon: Icons.lock_outline,
                  title: AppStrings.notLoggedInTitle,
                  message: AppStrings.notLoggedInMessage,
                  action: FilledButton(
                    onPressed: widget.onOpenMe,
                    child: const Text(AppStrings.goToMe),
                  ),
                ),
              ),
              HomeStatus.authExpired => _statusScroll(
                EmptyState(
                  isError: true,
                  icon: Icons.lock_reset_outlined,
                  title: AppStrings.loginExpiredTitle,
                  message: _messageWith(
                    state.error?.message,
                    '${AppStrings.loginExpiredMessage}\n${AppStrings.loginExpiredRefresh}',
                  ),
                  action: FilledButton(
                    onPressed: widget.onOpenMe,
                    child: const Text(AppStrings.goToMe),
                  ),
                ),
              ),
              HomeStatus.data => _dataView(state, controller),
            },
          ),
        ),
      ),
    );
  }

  Widget _dataView(HomeState state, HomeController controller) {
    final width = AppSpacing.widthOf(context);
    final dashboard = state.dashboard!;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // F3：底部内边距随悬浮底栏变化，最后一项不会被底栏遮挡。
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: NavBarScope.scrollBottomOf(context),
      ),
      children: [
        if (state.hasRefreshError) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width),
            child: InlineErrorNotice(
              title: AppStrings.refreshFailed,
              message: state.error?.message ?? '',
              onRetry: controller.refresh,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (state.otherAccountRunning) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width),
            child: Text(
              AppStrings.deviceOtherAccountRunning,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Padding(
          padding: EdgeInsets.symmetric(horizontal: width),
          child: HomeQuotaCard(
            dashboard: dashboard,
            maskedAccount: state.maskedAccount,
            onTap: _openQuotaDetail,
          ),
        ),
        HomeMetricsSection(
          usage: dashboard.usage,
          onOpenRecords: () => AppRoutes.openConsumption(context),
        ),
        HomeDeviceSection(
          state: state,
          onAddDevice: _openAddDevice,
          onScanDevice: () => _openAddDevice(scan: true),
          onStart: _start,
          onStop: _stop,
          onSetDefault: _setDefault,
          onRename: _rename,
          onDelete: _delete,
          onGoToMe: widget.onOpenMe,
          onRetrySync: controller.refresh,
        ),
      ],
    );
  }

  Widget _statusScroll(Widget child) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: NavBarScope.scrollPaddingOf(context),
          sliver: SliverFillRemaining(hasScrollBody: false, child: child),
        ),
      ],
    );
  }

  static String _messageWith(String? detail, String fallback) {
    if (detail == null || detail.isEmpty) return fallback;
    return '$detail\n$fallback';
  }

  // ============================ 设备操作 ============================

  Future<void> _openQuotaDetail() async {
    await AppRoutes.openQuotaDetail(context, onOpenAccounts: widget.onOpenMe);
    if (!mounted) return;
    // 充值/兑换完成后返回首页，刷新额度与统计。
    await ref.read(homeControllerProvider.notifier).refresh();
  }

  Future<void> _openAddDevice({bool scan = false}) async {
    final outcome = await AppRoutes.openAddDevice(context, startWithScan: scan);
    if (!mounted || outcome == null) return;
    // 添加成功后返回首页并刷新设备列表（原生 AccountStore 已写入）。
    await ref.read(homeControllerProvider.notifier).refresh();
    if (!mounted) return;
    _showMessage(outcome.message);
  }

  Future<void> _start(DeviceInfo device) async {
    final result = await ref
        .read(homeControllerProvider.notifier)
        .startDevice(device.id);
    if (!mounted) return;
    _feedback(result);
    _showResult(result);
  }

  Future<void> _stop(DeviceInfo device) async {
    final result = await ref
        .read(homeControllerProvider.notifier)
        .stopDevice(device.id);
    if (!mounted) return;
    _feedback(result);
    _showResult(result);
  }

  /// F4：启动/停止成功或失败给一次轻触觉；被忽略的空结果不震动。
  void _feedback(HomeActionResult result) {
    if (result.message.isEmpty) return;
    unawaited(result.isError ? AppHaptics.failure() : AppHaptics.success());
  }

  Future<void> _setDefault(DeviceInfo device) async {
    final result = await ref
        .read(homeControllerProvider.notifier)
        .setDefaultDevice(device);
    if (!mounted) return;
    _showResult(result);
  }

  Future<void> _rename(DeviceInfo device) async {
    final content = TextEditingController(text: device.name);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => CommonDialog(
        title: AppStrings.deviceRenameTitle,
        content: TextField(
          controller: content,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: AppStrings.deviceRenameField,
            hintText: AppStrings.deviceRenameHint,
          ),
          onSubmitted: (_) => Navigator.of(dialogContext).pop(true),
        ),
        confirmText: AppStrings.save,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    final alias = content.text;
    content.dispose();
    if (confirmed != true) return;
    final result = await ref
        .read(homeControllerProvider.notifier)
        .renameDevice(device, alias);
    if (!mounted) return;
    _showResult(result);
  }

  Future<void> _delete(DeviceInfo device) async {
    final state = ref.read(homeControllerProvider);
    if (state.isRunning(device.id) || state.isBusy(device.id)) {
      _showMessage(AppStrings.deviceDeleteWhileRunning);
      return;
    }
    final confirmed = await showCommonDialog(
      context,
      title: AppStrings.deviceDeleteTitle,
      message: AppStrings.deviceDeleteMessage,
      confirmText: AppStrings.deviceMenuDelete,
      destructive: true,
    );
    if (confirmed != true) return;
    final result = await ref
        .read(homeControllerProvider.notifier)
        .deleteDevice(device);
    if (!mounted) return;
    _showResult(result);
  }

  // ============================ 提示 ============================

  void _showResult(HomeActionResult result) {
    if (result.message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final forceEnd = result.canForceEnd
        ? SnackBarAction(
            label: result.retryDeviceId.isNotEmpty
                ? AppStrings.deviceForceEndRetry
                : AppStrings.deviceForceEnd,
            onPressed: () => _forceEnd(result.retryDeviceId),
          )
        : null;
    messenger.showSnackBar(
      SnackBar(
        content: Text(result.message),
        action: forceEnd ?? (result.canUndo
            ? SnackBarAction(
                label: AppStrings.undo,
                onPressed: () => _undo(messenger),
              )
            : null),
      ),
    );
  }

  /// 设备可能已停止但本机会话仍占着：只结束本机监测，不向设备发停止指令。
  Future<void> _forceEnd(String retryDeviceId) async {
    final confirmed = await showCommonDialog(
      context,
      title: AppStrings.deviceForceEndTitle,
      message: AppStrings.deviceForceEndMessage,
      confirmText: retryDeviceId.isNotEmpty
          ? AppStrings.deviceForceEndRetry
          : AppStrings.deviceForceEnd,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final result = await ref
        .read(homeControllerProvider.notifier)
        .forceEndMonitoring(retryDeviceId: retryDeviceId);
    if (!mounted) return;
    _feedback(result);
    _showResult(result);
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _undo(ScaffoldMessengerState messenger) async {
    final result = await ref.read(homeControllerProvider.notifier).undoDelete();
    if (result.message.isEmpty) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(result.message)));
  }
}
