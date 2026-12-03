// F4.5 验收页 · 导航与顶栏：导航栏、导航轨、flexible 顶栏、浮动工具栏。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/gallery/gallery_widgets.dart';
import 'package:water_widget/l10n/strings_gallery.dart';
import 'package:water_widget/theme/app_tokens.dart';

class NavigationSection extends StatefulWidget {
  const NavigationSection({super.key});

  @override
  State<NavigationSection> createState() => _NavigationSectionState();
}

class _NavigationSectionState extends State<NavigationSection> {
  int _tab = 0;
  int _rail = 0;

  static const List<M3ENavigationBarDestination> _barDestinations = [
    M3ENavigationBarDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: GalleryStrings.navHome,
    ),
    M3ENavigationBarDestination(
      icon: Icon(Icons.task_alt_outlined),
      selectedIcon: Icon(Icons.task_alt),
      label: GalleryStrings.navTasks,
    ),
    M3ENavigationBarDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: GalleryStrings.navMe,
    ),
  ];

  static const List<M3ENavigationRailDestination> _railDestinations = [
    M3ENavigationRailDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: GalleryStrings.navHome,
    ),
    M3ENavigationRailDestination(
      icon: Icon(Icons.task_alt_outlined),
      selectedIcon: Icon(Icons.task_alt),
      label: GalleryStrings.navTasks,
    ),
    M3ENavigationRailDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: GalleryStrings.navMe,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return GallerySection(
      title: GalleryStrings.sectionNavigation,
      source: GalleryStrings.sourceM3E,
      children: [
        GalleryDemo(
          label: GalleryStrings.navBar,
          surface: true,
          child: M3ENavigationBar(
            destinations: _barDestinations,
            selectedIndex: _tab,
            onDestinationSelected: (index) => setState(() => _tab = index),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.rail,
          surface: true,
          child: SizedBox(
            height: 320,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: M3ENavigationRail(
                sections: const [
                  M3ENavigationRailSection(destinations: _railDestinations),
                ],
                selectedIndex: _rail,
                onDestinationSelected: (index) =>
                    setState(() => _rail = index),
              ),
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.appBarSmall,
          surface: true,
          child: SizedBox(
            height: 64,
            child: ClipRect(
              child: M3EAppBar.top(
                titleText: GalleryStrings.appBarSmallTitle,
                safeArea: false,
              ),
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.appBarMedium,
          surface: true,
          child: SizedBox(
            height: 176,
            child: ClipRect(
              child: M3EAppBar.top(
                titleText: GalleryStrings.appBarMediumTitle,
                variant: M3EAppBarVariant.mediumFlexible,
                safeArea: false,
              ),
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.appBarLarge,
          surface: true,
          child: SizedBox(
            height: 200,
            child: ClipRect(
              child: M3EAppBar.top(
                titleText: GalleryStrings.appBarLargeTitle,
                variant: M3EAppBarVariant.largeFlexible,
                safeArea: false,
              ),
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.toolbar,
          surface: true,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: M3EToolbar.floating(
              titleText: GalleryStrings.toolbarTitle,
              actions: [
                M3EToolbarAction(
                  icon: Icons.settings_outlined,
                  onPressed: () {},
                  tooltip: GalleryStrings.toolbarTitle,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}


