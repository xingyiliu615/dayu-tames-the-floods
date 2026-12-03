// 应用外壳：官方 M3E 导航栏（窄屏）/ M3E 导航轨（宽屏）、animations 包 FadeThrough 页签转场、
// 返回键回首页；同时负责启动/回前台时按策略检查更新（频率判断在 Kotlin）。
//
// F4.5：删除 F3 自绘悬浮底栏与自写 TabFadeThrough，改用
// `M3ENavigationBar` / `M3ENavigationRail` 与官方 `PageTransitionSwitcher` +
// `FadeThroughTransition`；页面底部间距由官方底栏自身的 Scaffold inset 负责。
import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/native_entry.dart';
import 'package:water_widget/app/native_entry_source.dart';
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

  /// 同级页签切换用官方 FadeThrough（animations 包）；系统「移除动画」时为 0ms。
  Widget _pages() {
    final page = switch (_tab) {
      AppTab.home => HomePage(onOpenMe: () => _select(AppTab.me)),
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
    return Scaffold(
      body: RepaintBoundary(child: _pages()),
      bottomNavigationBar: M3ENavigationBar(
        selectedIndex: _tab.index,
        onDestinationSelected: (index) => _select(AppTab.values[index]),
        destinations: [
          for (final item in _navItems)
            M3ENavigationBarDestination(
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
