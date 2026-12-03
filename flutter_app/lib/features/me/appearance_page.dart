// 外观：种子色（BottomSheet 色板）、动态取色、深色模式三档、纯黑。
//
// 设置写入 ThemeController（shared_preferences 的 flutter.theme.*），不触碰旧 appearance_settings。
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/theme.dart';
import 'package:water_widget/widgets/widgets.dart';

class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeControllerProvider);
    final controller = ref.read(themeControllerProvider.notifier);

    return Scaffold(
      appBar: AppTopBar.mediumFlexible(title: MeStrings.appearanceTitle, automaticallyImplyLeading: true),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentMaxWidth,
          ),
          child: DynamicColorBuilder(
            builder: (lightDynamic, darkDynamic) {
              final dynamicAvailable =
                  lightDynamic != null || darkDynamic != null;
              final width = AppSpacing.widthOf(context);
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  width,
                  AppSpacing.lg,
                  width,
                  AppSpacing.xxxl,
                ),
                children: [
                  ListItemGroup(
                    semanticLabel: MeStrings.appearanceSeedColor,
                    children: [
                      ListItem(
                        title: MeStrings.appearanceSeedColor,
                        subtitle: _seedSubtitle(settings, dynamicAvailable),
                        leading: const Icon(Icons.palette_outlined),
                        trailing: _SeedDot(color: settings.seedColor),
                        onTap: () => _pickSeedColor(context, ref),
                      ),
                      SwitchListItem(
                        title: MeStrings.appearanceDynamicColor,
                        subtitle: dynamicAvailable
                            ? MeStrings.appearanceDynamicColorSubtitle
                            : MeStrings.appearanceDynamicUnsupported,
                        value: dynamicAvailable && settings.dynamicColor,
                        onChanged: dynamicAvailable
                            ? controller.setDynamicColor
                            : null,
                      ),
                    ],
                  ),
                  const SectionTitle(
                    title: MeStrings.appearanceDarkMode,
                    padding: EdgeInsets.only(
                      top: AppSpacing.xxl,
                      bottom: AppSpacing.sm,
                    ),
                  ),
                  ListItemGroup(
                    semanticLabel: MeStrings.appearanceDarkMode,
                    children: [
                      ..._modeItems(context, controller, settings),
                      SwitchListItem(
                        title: MeStrings.appearanceBlack,
                        subtitle:
                            '${MeStrings.appearanceBlackSubtitle}；'
                            '${MeStrings.appearanceBlackDisabled}',
                        value: settings.mode == AppThemeMode.black,
                        onChanged: (enabled) => controller.setMode(
                          enabled ? AppThemeMode.black : AppThemeMode.dark,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _modeItems(
    BuildContext context,
    ThemeController controller,
    ThemeSettings settings,
  ) {
    final current = settings.mode == AppThemeMode.black
        ? AppThemeMode.dark
        : settings.mode;
    const modes = [AppThemeMode.system, AppThemeMode.light, AppThemeMode.dark];
    return [
      Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: M3EButtonGroup(
          type: M3EButtonGroupType.connected,
          selectedIndex: modes.indexOf(current),
          onSelectedIndexChanged: (index) =>
              controller.setMode(modes[index ?? 0]),
          actions: [
            for (final mode in modes)
              M3EButtonGroupAction(
                semanticLabel: _modeLabel(mode),
                label: Text(_modeLabel(mode)),
              ),
          ],
        ),
      ),
    ];
  }

  String _seedSubtitle(ThemeSettings settings, bool dynamicAvailable) {
    if (dynamicAvailable && settings.dynamicColor) {
      return MeStrings.appearanceDynamicActive;
    }
    final index = AppColors.seeds.indexOf(settings.seedColor);
    return MeStrings.seedColorName(
      index < 0 ? AppColors.seeds.length - 1 : index,
    );
  }

  static String _modeLabel(AppThemeMode mode) => switch (mode) {
    AppThemeMode.system => MeStrings.appearanceSystem,
    AppThemeMode.light => MeStrings.appearanceLight,
    AppThemeMode.dark || AppThemeMode.black => MeStrings.appearanceDark,
  };

  Future<void> _pickSeedColor(BuildContext context, WidgetRef ref) {
    return CommonBottomSheet.show<void>(
      context,
      title: MeStrings.appearanceSeedSheetTitle,
      initialSize: 0.42,
      snapSizes: const [0.42, 0.7],
      child: Consumer(
        builder: (context, sheetRef, _) {
          final settings = sheetRef.watch(themeControllerProvider);
          final controller = sheetRef.read(themeControllerProvider.notifier);
          return Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              for (var index = 0; index < AppColors.seeds.length; index++)
                _SeedOption(
                  name: MeStrings.seedColorName(index),
                  color: AppColors.seeds[index],
                  selected: settings.seedColor == AppColors.seeds[index],
                  onTap: () {
                    controller.setSeedColor(AppColors.seeds[index]);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SeedDot extends StatelessWidget {
  const _SeedDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.icon,
      height: AppSizes.icon,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    );
  }
}

class _SeedOption extends StatelessWidget {
  const _SeedOption({
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final checkColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : Colors.black;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: selected ? '$name，${MeStrings.appearanceSeedSelected}' : name,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: AppSizes.seedOptionWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSpacing.giant,
                height: AppSpacing.giant,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? scheme.onSurface : scheme.outlineVariant,
                    width: selected ? AppSizes.focusRingWidth : 1,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check, size: AppSizes.icon, color: checkColor)
                    : null,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
