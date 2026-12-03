// 应用外壳：悬浮底栏（窄屏）+ NavigationRail（宽屏）、FadeThrough 页签转场、返回键回首页。
// 同时负责启动/回前台时按策略检查更新（频率判断在 Kotlin）。
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/native_entry.dart';
import 'package:water_widget/app/native_entry_source.dart';
import 'package:water_widget/app/nav_bar_scope.dart';
import 'package:water_widget/app/tab_fade_through.dart';
import 'package:water_widget/features/home/home_page.dart';
import 'package:water_widget/features/me/me_page.dart';
import 'package:water_widget/features/me/update_controller.dart';
import 'package:water_widget/features/tasks/tasks_page.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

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

// 应用外壳（F3：悬浮底栏）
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
    // 沿用原 ConfigActivity.onResume 的自动检查时机；频率判断在 Kotlin。
    if (state == AppLifecycleState.resumed) {
      _autoCheckUpdate();
      // 原生推送失败时参数会暂存在 MainActivity，回前台再取一次兜底。
      unawaited(_consumeInitialEntry());
    }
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
    final open = await showCommonDialog(
      context,
      title: MeStrings.updateAvailableTitleOf(result.availableVersion),
      content: _notes(result.notes),
      confirmText: MeStrings.updateGoDownload,
      cancelText: MeStrings.updateLater,
    );
    if (open != true || !mounted) return;
    final outcome = await ref
        .read(updateControllerProvider.notifier)
        .openUrl(result.url);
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

  /// 三个页签：始终保留在树上（动画/State 不丢、切换不重新请求）；
  /// 非当前页用 TickerMode 关闭，隐藏页的骨架屏等动画不跑，避免后台 Ticker 耗电。
  ///
  /// 转场用 M3 的 FadeThrough（同级目的地推荐），时长 [AppDurations.page]（300ms）；
  /// 系统「移除动画」时为 0ms 直接切换。不使用左右滑的 PageView，避免与页面内手势冲突；
  /// 预测性返回仍由 MaterialPageRoute + PredictiveBackPageTransitionsBuilder 负责。
  Widget _pages() {
    final pages = <Widget>[
      HomePage(onOpenMe: () => _select(AppTab.me)),
      TasksPage(
        isActive: _tab == AppTab.tasks,
        onOpenMe: () => _select(AppTab.me),
      ),
      const MePage(),
    ];
    return TabFadeThrough(
      index: _tab.index,
      duration: AppDurations.page,
      disableAnimations: MediaQuery.disableAnimationsOf(context),
      fillColor: Theme.of(context).colorScheme.surface,
      childBuilder: (context, visible) => IndexedStack(
        index: visible,
        children: [
          for (var index = 0; index < pages.length; index++)
            TickerMode(
              enabled: visible == index && visible == _tab.index,
              child: pages[index],
            ),
        ],
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    final media = MediaQuery.of(context);
    // 底栏占位 = 栏高 + 外边距 + 安全区，再加 8dp 让内容停在栏上沿之上。
    final pageBottom = AppSpacing.floatingNavPageBottom(context);

    return Scaffold(
      // 内容延伸到悬浮底栏之下，底部系统栏也保持透明（内容可见、不被遮挡）。
      extendBody: true,
      // 页面自行处理顶/左/右安全区；底部安全区改由悬浮底栏承担。这里回填算好的
      // 页面底部内边距（栏高 + 外边距 + 安全区 + 8dp），与底栏实际占位一致，
      // 页面列表再按同一值留白，最后一项就停在栏上沿之上。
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
      // 悬浮底栏上方的 SnackBar 改为浮起，避免盖住列表最后一行（SnackBar 主题在 AppTheme）。
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: _tab.index,
        onDestinationSelected: (index) => _select(AppTab.values[index]),
        destinations: [
          for (final item in _navItems)
            FloatingNavDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selectedIcon),
              label: item.label,
            ),
        ],
      ),
    );
  }

  Widget _buildWide(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: _tab.index,
              onDestinationSelected: (index) => _select(AppTab.values[index]),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final item in _navItems)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: Text(item.label),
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
