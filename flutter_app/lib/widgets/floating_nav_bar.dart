// 悬浮底栏：大圆角、与屏幕左右和底部手势区留出间距、三个目的地、标签始终显示。
//
// 视觉与交互参考 PiliPlus `lib/common/widgets/floating_navigation_bar.dart`（GPL-3.0）。
// **未复制其代码**：该文件头声明派生自 Flutter `NavigationBar`（BSD-3-Clause），尺寸
// （64 高 / 86×56 指示器）、指示器实现与默认色都与本项目 spec 不同；本项目只沿用其
// 「整条悬浮 + 超椭圆大圆角 + 指示器横向拉伸淡入」的视觉思路，用 M3 `NavigationBar`
// 加外层内边距/圆角自行实现（见 docs/THIRD_PARTY_REUSE.md、docs/PROGRESS.md）。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

/// 一个底部导航目的地。图标在 outlined / filled 之间切换，标签始终显示。
class FloatingNavDestination {
  const FloatingNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final Widget icon;
  final Widget selectedIcon;
  final String label;
}

/// 悬浮底栏。
///
/// 无障碍直接复用 M3 `NavigationBar` 的语义：`role: tab`、选中状态，以及
/// `MaterialLocalizations.tabLabel` 生成的「第 x 个，共 N 个」（zh_CN 下为中文）。
/// 不再额外包一层 Semantics，避免出现两条重复/互斥的位置说明。
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<FloatingNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      // SafeArea 已吃掉系统手势区；这里再留出与页面水平边距一致的 16dp。
      // 栏体以外保持透明、可看到下方内容；只有栏体有底色（surfaceContainer 系，
      // 见 AppTheme.navigationBarTheme）。不使用模糊/毛玻璃，也不随滚动隐藏。
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.floatingNavMargin),
        // 大圆角：M3 `NavigationBar` 没有 shape 参数，用连续圆角（超椭圆）裁剪栏体，
        // 四角之外透出页面内容形成「悬浮」观感；不使用模糊/毛玻璃。
        child: ClipPath(
          clipper: const ShapeBorderClipper(shape: AppShape.floatingNav),
          child: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            height: AppSpacing.floatingNavHeight,
            // 指示器 200ms 滑到新目的地；点击立即生效，不等动画结束。
            animationDuration: AppDurations.mid,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final destination in destinations)
                NavigationDestination(
                  icon: destination.icon,
                  selectedIcon: destination.selectedIcon,
                  label: destination.label,
                  tooltip: '',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
