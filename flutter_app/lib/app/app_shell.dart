// 应用外壳：底部 M3 NavigationBar（宽屏 NavigationRail）+ 返回键回首页。
// 同时负责启动/回前台时按策略检查更新（频率判断在 Kotlin）。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/home/home_page.dart';
import 'package:water_widget/features/me/me_page.dart';
import 'package:water_widget/features/me/update_controller.dart';
import 'package:water_widget/features/tasks/tasks_page.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

enum AppTab { home, tasks, me }

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  AppTab _tab = AppTab.home;
  DateTime? _lastAutoCheck;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _autoCheckUpdate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 沿用原 ConfigActivity.onResume 的自动检查时机；频率判断在 Kotlin。
    if (state == AppLifecycleState.resumed) {
      _autoCheckUpdate();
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
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    final pages = <Widget>[
      HomePage(onOpenMe: () => _select(AppTab.me)),
      TasksPage(
        isActive: _tab == AppTab.tasks,
        onOpenMe: () => _select(AppTab.me),
      ),
      const MePage(),
    ];
    final body = IndexedStack(
      index: _tab.index,
      children: [
        // 隐藏的页面不跑动画（骨架屏等），避免后台 Ticker 持续调度与耗电。
        for (var index = 0; index < pages.length; index++)
          TickerMode(enabled: _tab.index == index, child: pages[index]),
      ],
    );

    return PopScope(
      // 在任务/我的页返回时先回到首页，而不是直接退出应用。
      canPop: _tab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _select(AppTab.home);
      },
      child: isWide ? _buildWide(body) : _buildCompact(body),
    );
  }

  Widget _buildCompact(Widget body) {
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab.index,
        onDestinationSelected: (index) => _select(AppTab.values[index]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: AppStrings.navHome,
          ),
          NavigationDestination(
            icon: Icon(Icons.task_alt_outlined),
            selectedIcon: Icon(Icons.task_alt),
            label: AppStrings.navTasks,
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outlined),
            selectedIcon: Icon(Icons.person),
            label: AppStrings.navMe,
          ),
        ],
      ),
    );
  }

  Widget _buildWide(Widget body) {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: _tab.index,
              onDestinationSelected: (index) => _select(AppTab.values[index]),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: Text(AppStrings.navHome),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.task_alt_outlined),
                  selectedIcon: Icon(Icons.task_alt),
                  label: Text(AppStrings.navTasks),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outlined),
                  selectedIcon: Icon(Icons.person),
                  label: Text(AppStrings.navMe),
                ),
              ],
            ),
            const VerticalDivider(width: AppSizes.dividerThickness),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
