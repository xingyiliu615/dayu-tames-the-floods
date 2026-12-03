// debug 组件画廊：三种明暗 × 三档字体，全部通用组件同屏可核对。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class ComponentGallery extends StatelessWidget {
  const ComponentGallery({super.key});

  static const _scales = [1.0, 1.5, 2.0];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.galleryTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(24),
          child: Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(AppStrings.gallerySubtitle),
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: AppSpacing.giant),
        children: [
          _VariantSection(
            title: AppStrings.galleryThemeLight,
            theme: AppTheme.light(),
            scales: _scales,
          ),
          _VariantSection(
            title: AppStrings.galleryThemeDark,
            theme: AppTheme.dark(),
            scales: _scales,
          ),
          _VariantSection(
            title: AppStrings.galleryThemeBlack,
            theme: AppTheme.dark(pureBlack: true),
            scales: _scales,
          ),
        ],
      ),
    );
  }
}

class _VariantSection extends StatelessWidget {
  const _VariantSection({
    required this.title,
    required this.theme,
    required this.scales,
  });

  final String title;
  final ThemeData theme;
  final List<double> scales;

  @override
  Widget build(BuildContext context) {
    final scheme = theme.colorScheme;
    return Theme(
      data: theme,
      child: Builder(
        builder: (context) => Container(
          color: scheme.surface,
          padding: const EdgeInsets.only(top: AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: AppSpacing.pageOf(context),
                child: Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
              for (final scale in scales)
                _ScaleBoard(
                  key: ValueKey('$title-$scale'),
                  scale: scale,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScaleBoard extends StatelessWidget {
  const _ScaleBoard({super.key, required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.linear(scale)),
      child: Builder(builder: (context) => _BoardContent(scale: scale)),
    );
  }
}

class _BoardContent extends StatelessWidget {
  const _BoardContent({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pagePadding = AppSpacing.pageOf(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xxxl),
      padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: pagePadding,
            child: Text(
              '${AppStrings.galleryScale} ${scale.toStringAsFixed(1)}×',
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Padding(
            padding: pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle(
                  title: AppStrings.galleryCards,
                  padding: EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.sm,
                  ),
                ),
                CommonCard(
                  semanticLabel: AppStrings.galleryCardLabel,
                  onTap: () {},
                  child: InfoHeader(
                    title: AppStrings.galleryCardLabel,
                    icon: Icons.water_drop_outlined,
                    padding: EdgeInsets.zero,
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                CommonCard(
                  selected: true,
                  semanticLabel: AppStrings.gallerySelectedCardLabel,
                  onTap: () {},
                  child: const Text(AppStrings.gallerySelectedCardLabel),
                ),
                const SizedBox(height: AppSpacing.md),
                CommonCard(
                  onTap: () {},
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.galleryMetricToday,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      AmountText(
                        amount: AppStrings.galleryAmount,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = (constraints.maxWidth - AppSpacing.md) / 2;
                    return Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        SizedBox(
                          width: itemWidth,
                          child: const MetricCard(
                            label: AppStrings.galleryMetricMonth,
                            value: AppStrings.galleryAmount,
                            unit: AppStrings.galleryUnitYuan,
                            icon: Icons.calendar_month_outlined,
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: const MetricCard(
                            label: AppStrings.galleryMetricYear,
                            value: '9,876.54',
                            unit: AppStrings.galleryUnitYuan,
                            icon: Icons.timeline,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SectionTitle(
                  title: AppStrings.galleryLists,
                  padding: EdgeInsets.only(
                    top: AppSpacing.xxl,
                    bottom: AppSpacing.sm,
                  ),
                ),
                ListItemGroup(
                  semanticLabel: '设备与开关',
                  children: [
                    ListItem(
                      title: AppStrings.galleryDevice,
                      subtitle: AppStrings.galleryDeviceSubtitle,
                      leading: const Icon(Icons.water_drop_outlined),
                      onTap: () {},
                      showChevron: true,
                    ),
                    ListItem(
                      title: AppStrings.galleryAccount,
                      subtitle: '当前账号',
                      leading: const Icon(Icons.person_outline),
                      onTap: () {},
                      selected: true,
                    ),
                    SwitchListItem(
                      title: AppStrings.gallerySwitch,
                      subtitle: AppStrings.gallerySwitchSubtitle,
                      value: true,
                      onChanged: (_) {},
                    ),
                  ],
                ),
                const SectionTitle(
                  title: AppStrings.galleryStatus,
                  padding: EdgeInsets.only(
                    top: AppSpacing.xxl,
                    bottom: AppSpacing.sm,
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: const [
                    StatusChip(
                      label: AppStrings.galleryStatusOnline,
                      tone: StatusTone.success,
                    ),
                    StatusChip(
                      label: AppStrings.galleryStatusRunning,
                      tone: StatusTone.primary,
                    ),
                    StatusChip(
                      label: AppStrings.galleryStatusWarning,
                      tone: StatusTone.warning,
                    ),
                    StatusChip(
                      label: AppStrings.galleryStatusError,
                      tone: StatusTone.error,
                    ),
                    StatusChip(label: AppStrings.galleryStatusNeutral),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                EmptyState(
                  title: AppStrings.emptyTitle,
                  message: AppStrings.galleryEmptyMessage,
                  action: FilledButton(
                    onPressed: () {},
                    child: const Text(AppStrings.retry),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const LoadingSkeleton(),
                const SizedBox(height: AppSpacing.sm),
                LayoutBuilder(
                  builder: (context, constraints) => LoadingSkeleton(
                    width: constraints.maxWidth * 0.6,
                  ),
                ),
                const SectionTitle(
                  title: AppStrings.gallerySheets,
                  padding: EdgeInsets.only(
                    top: AppSpacing.xxl,
                    bottom: AppSpacing.sm,
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    FilledButton(
                      onPressed: () => CommonBottomSheet.show<void>(
                        context,
                        title: AppStrings.gallerySheetTitle,
                        child: Text(AppStrings.gallerySheetBody),
                      ),
                      child: const Text(AppStrings.galleryOpenSheet),
                    ),
                    OutlinedButton(
                      onPressed: () => showCommonDialog(
                        context,
                        title: AppStrings.galleryDialogTitle,
                        message: AppStrings.galleryDialogMessage,
                        destructive: true,
                      ),
                      child: const Text(AppStrings.galleryOpenDialog),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
