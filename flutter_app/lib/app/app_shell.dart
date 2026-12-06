// 应用外壳：悬浮大圆角底栏（窄屏，官方组件组合）/ M3E 导航轨（宽屏）、
// animations 包 FadeThrough 页签转场、返回键回首页；同时负责启动/回前台时按策略检查更新。
//
// F4.5（NAV_STYLE=floating）：底栏 = SafeArea + Padding(16) + Material(StadiumBorder,
// surfaceContainer) + 官方 NavigationBar（透明背景），不使用 ClipPath/模糊；
// 页面底部间距由 NavBarScope 统一提供。
import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/feature_flags.dart';
import 'package:dayu_zhishui/app/day_change.dart';
import 'package:dayu_zhishui/app/native_entry.dart';
import 'package:dayu_zhishui/app/native_entry_source.dart';
import 'package:dayu_zhishui/app/nav_bar_scope.dart';
import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/features/home/home_page.dart';
import 'package:dayu_zhishui/features/me/me_page.dart';
import 'package:dayu_zhishui/features/me/update_controller.dart';
import 'package:dayu_zhishui/features/me/update_prompt_store.dart';
import 'package:dayu_zhishui/features/tasks/task_activity.dart';
import 'package:dayu_zhishui/features/tasks/tasks_page.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

enum AppTab { home, tasks, me }

/// 导航项静态定义（图标在 outlined / filled 间切换，标签始终显示）。
class _NavItem {
  const _NavItem(this.icon, this.selectedIcon, this.label);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

const List<_NavItem> _navItems = [
  _NavItem(Icons.home_outlined, Icons.home, AppStrings.navHome),
  _NavItem(Icons.task_alt_outlined, Icons.task_alt, AppStrings.navTasks),
  _NavItem(Icons.person_outlined, Icons.person, AppStrings.navMe),
];

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  AppTab _tab = AppTab.home;
  DateTime? _lastAutoCheck;
  NativeEntrySource? _nativeEntries;
  StreamSubscription<NativeEntry>? _nativeEntrySub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 会话 8：通知 / 磁贴 / 小部件点击进入的路由参数（冷启动取一次，热启动走事件流）。
    _nativeEntries = ref.read(nativeEntrySourceProvider);
    _nativeEntrySub = _nativeEntries!.entries.listen(_applyNativeEntry);
    unawaited(_consumeInitialEntry());
    // 应用级任务同步：不依赖任务页是否打开，结束时也能刷新首页额度/统计。
    ref.read(taskActivityProvider.notifier).ensureStarted();
    unawaited(_checkDayChange());
    // 用户要求在应用打开时请求通知权限；实时更新/动态岛没有运行时权限，
    // 由系统通知设置控制（见「我的 → 通知与实时更新」）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_requestNotificationPermission());
    });
    _autoCheckUpdate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_nativeEntrySub?.cancel());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    ref.read(taskActivityProvider.notifier).setForeground(resumed);
    // 沿用原 ConfigActivity.onResume 的自动检查时机；频率判断在 Kotlin。
    if (resumed) {
      unawaited(_checkDayChange());
      _autoCheckUpdate();
      // 原生推送失败时参数会暂存在 MainActivity，回前台再取一次兜底。
      unawaited(_consumeInitialEntry());
    }
  }

  /// 跨天时让“今日积分/额度/统计”重新向服务端拉取；运行记录仍按日期保留。
  Future<void> _checkDayChange() async {
    final changed = await DayChangeStore.hasDayChanged();
    if (!mounted || !changed) return;
    ref.read(accountRevisionProvider.notifier).bump();
    unawaited(ref.read(taskActivityProvider.notifier).refresh());
  }

  /// 请求 Android 13+ 通知运行时权限；原生已做已授权/请求中短路。
  Future<void> _requestNotificationPermission() async {
    await ref
        .read(settingsRepositoryProvider)
        .requestNotificationPermission();
  }

  Future<void> _consumeInitialEntry() async {
    final entry = await _nativeEntries?.takeInitialEntry();
    if (!mounted || entry == null) return;
    _applyNativeEntry(entry);
  }

  /// 落到对应页签；保持在壳内（对应旧 ConfigActivity 的 CLEAR_TOP），并按需提示出水恢复原因。
  void _applyNativeEntry(NativeEntry entry) {
    if (!mounted) return;
    final tab = switch (entry.target) {
      NativeEntryTarget.home => AppTab.home,
      NativeEntryTarget.tasks => AppTab.tasks,
      NativeEntryTarget.me => AppTab.me,
    };
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
    if (_tab != tab) {
      setState(() => _tab = tab);
    }
    if (entry.waterRecovery) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.waterRecoveryHint)),
      );
    }
  }

  /// 启动与回前台可能连续触发，短时间内只检查一次，避免重复弹窗。
  void _autoCheckUpdate() {
    // R1：F9 前暂停应用内更新检查（见 app/feature_flags.dart）。
    if (!kAppUpdateCheckEnabled) return;
    final now = DateTime.now();
    final last = _lastAutoCheck;
    if (last != null && now.difference(last) < const Duration(seconds: 5)) {
      return;
    }
    _lastAutoCheck = now;
    unawaited(_runAutoCheck());
  }

  Future<void> _runAutoCheck() async {
    final result = await ref
        .read(updateControllerProvider.notifier)
        .checkIfDue();
    if (!mounted || result == null || result.availableVersion.isEmpty) return;
    // 「稍后」后 24 小时内不再自动打扰；检查结果仍会更新到「我的 → 应用更新」。
    if (!await UpdatePromptStore.shouldPrompt()) return;
    if (!mounted) return;
    final open = await showCommonDialog(
      context,
      title: MeStrings.updateAvailableTitleOf(result.availableVersion),
      content: _notes(result.notes),
      confirmText: MeStrings.updateDownloadAndInstall,
      cancelText: MeStrings.updateLater,
    );
    if (open != true) {
      await UpdatePromptStore.suppressForDay();
      return;
    }
    if (!mounted) return;
    final outcome = await ref
        .read(updateControllerProvider.notifier)
        .startDownload();
    if (!mounted || !outcome.isError) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(outcome.message)));
  }

  Widget _notes(String notes) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: AppSizes.dialogScrollMax),
      child: SingleChildScrollView(
        child: Text(notes.isNotEmpty ? notes : MeStrings.updateNotesFallback),
      ),
    );
  }

  void _select(AppTab tab) {
    if (_tab == tab) return;
    // 触觉：selectionClick（遵守系统触觉设置；键盘/读屏激活同样生效）。
    unawaited(HapticFeedback.selectionClick());
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;

    return PopScope(
      // 在任务/我的页返回时先回到首页，而不是直接退出应用。
      canPop: _tab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _select(AppTab.home);
      },
      child: isWide ? _buildWide(context) : _buildCompact(context),
    );
  }

  /// 同级页签切换用官方 FadeThrough（animations 包）；系统「移除动画」时为 0ms。
  Widget _pages() {
    final page = switch (_tab) {
      AppTab.home => HomePage(
        onOpenMe: () => _select(AppTab.me),
        onOpenTasks: () => _select(AppTab.tasks),
      ),
      AppTab.tasks => TasksPage(
        isActive: true,
        onOpenMe: () => _select(AppTab.me),
      ),
      AppTab.me => const MePage(),
    };
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return PageTransitionSwitcher(
      duration: disableAnimations ? Duration.zero : Durations.medium2,
      transitionBuilder: (child, primary, secondary) => FadeThroughTransition(
        animation: primary,
        secondaryAnimation: secondary,
        fillColor: Theme.of(context).colorScheme.surface,
        child: child,
      ),
      child: KeyedSubtree(key: ValueKey<AppTab>(_tab), child: page),
    );
  }

  Widget _buildCompact(BuildContext context) {
    final media = MediaQuery.of(context);
    // 内容底部留白 = 系统手势区 + 底栏下外边距 + 栏高 + 8dp 间隙，
    // 与悬浮底栏实际占位一致（最后一屏内容不会被遮挡）。
    final pageBottom =
        media.padding.bottom +
        AppSpacing.lg +
        AppSizes.navigationBarHeight +
        AppSpacing.sm;

    return Scaffold(
      // 内容延伸到悬浮底栏之下；系统栏保持透明。
      extendBody: true,
      body: MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(bottom: pageBottom),
          viewPadding: media.viewPadding.copyWith(bottom: pageBottom),
        ),
        child: NavBarScope(
          pageBottom: pageBottom,
          scrollBottom: pageBottom,
          child: RepaintBoundary(child: _pages()),
        ),
      ),
      bottomNavigationBar: _floatingBar(context),
    );
  }

  /// 悬浮大圆角底栏：官方组件组合（Padding + Material + NavigationBar），
  /// 不使用 ClipPath/模糊；形状为官方 `StadiumBorder`，底色取 ColorScheme。
  Widget _floatingBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      // 左右与底部留出外边距，栏体不贴屏幕边缘/手势区。
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Material(
          // MD3：Navigation bar 容器 = surfaceContainer；页面卡片 = surfaceContainerHigh。
          // 加一圈 outlineVariant 细描边，让悬浮底栏与页面/卡片各有一档层级。
          color: scheme.surfaceContainer,
          shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            selectedIndex: _tab.index,
            onDestinationSelected: (index) => _select(AppTab.values[index]),
            destinations: [
              for (final item in _navItems)
                NavigationDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selectedIcon),
                  label: item.label,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWide(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            M3ENavigationRail(
              selectedIndex: _tab.index,
              onDestinationSelected: (index) => _select(AppTab.values[index]),
              sections: [
                M3ENavigationRailSection(
                  destinations: [
                    for (final item in _navItems)
                      M3ENavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: item.label,
                      ),
                  ],
                ),
              ],
            ),
            const VerticalDivider(width: AppSizes.dividerThickness),
            Expanded(child: RepaintBoundary(child: _pages())),
          ],
        ),
      ),
    );
  }
}
