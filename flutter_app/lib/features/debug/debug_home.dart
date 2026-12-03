// debug 专用入口：组件画廊 + Bridge Playground + 主题快速切换。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/bridge_playground.dart';
import 'package:water_widget/features/debug/component_gallery.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/theme.dart';
import 'package:water_widget/widgets/widgets.dart';

class DebugHome extends ConsumerWidget {
  const DebugHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeControllerProvider);
    final controller = ref.read(themeControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('调试入口')),
      body: ListView(
        padding: AppSpacing.pageOf(context),
        children: [
          CommonCard(
            semanticLabel: AppStrings.galleryTitle,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ComponentGallery(),
              ),
            ),
            child: InfoHeader(
              title: AppStrings.galleryTitle,
              icon: Icons.palette_outlined,
              padding: EdgeInsets.zero,
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          CommonCard(
            semanticLabel: 'Bridge Playground',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BridgePlayground(),
              ),
            ),
            child: const InfoHeader(
              title: 'Bridge Playground',
              icon: Icons.cable_outlined,
              padding: EdgeInsets.zero,
              trailing: Icon(Icons.chevron_right),
            ),
          ),
          const SectionTitle(title: '外观'),
          ListItemGroup(
            semanticLabel: '外观设置',
            children: [
              for (final mode in AppThemeMode.values)
                ListItem(
                  title: _modeLabel(mode),
                  selected: settings.mode == mode,
                  showChevron: false,
                  trailing: settings.mode == mode
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => controller.setMode(mode),
                ),
              SwitchListItem(
                title: '动态取色',
                subtitle: 'Android 12+ 跟随系统壁纸',
                value: settings.dynamicColor,
                onChanged: controller.setDynamicColor,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  static String _modeLabel(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => '跟随系统',
        AppThemeMode.light => '浅色',
        AppThemeMode.dark => '深色',
        AppThemeMode.black => '纯黑',
      };
}
