// 应用外壳：底部 M3 NavigationBar（宽屏 NavigationRail）+ 返回键回首页。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/home/home_page.dart';
import 'package:water_widget/features/me/me_page.dart';
import 'package:water_widget/features/tasks/tasks_page.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';

enum AppTab { home, tasks, me }

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppTab _tab = AppTab.home;

  void _select(AppTab tab) {
    if (_tab == tab) return;
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    final pages = <Widget>[
      HomePage(onOpenMe: () => _select(AppTab.me)),
      const TasksPage(),
      const MePage(),
    ];
    final body = IndexedStack(index: _tab.index, children: pages);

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
