// 首页加载骨架：与真实布局同构，减少动画时静止（LoadingSkeleton 已处理）。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: AppSpacing.xxl,
      ),
      children: [
        Semantics(
          container: true,
          label: AppStrings.loading,
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: width),
                  child: const CommonCard(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LoadingSkeleton(width: 72, height: 12),
                        SizedBox(height: AppSpacing.md),
                        LoadingSkeleton(width: 180, height: 44),
                        SizedBox(height: AppSpacing.sm),
                        LoadingSkeleton(width: 240, height: 12),
                        SizedBox(height: AppSpacing.lg),
                        LoadingSkeleton(width: 120, height: 28),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xxl,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: const LoadingSkeleton(width: 96, height: 16),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: width),
                  child: Row(
                    children: [
                      for (var index = 0; index < 3; index++) ...[
                        if (index > 0) const SizedBox(width: AppSpacing.md),
                        const Expanded(
                          child: CommonCard(
                            padding: AppSpacing.metricPadding,
                            minHeight: AppSizes.metricMinHeight,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                LoadingSkeleton(width: 48, height: 12),
                                SizedBox(height: AppSpacing.md),
                                LoadingSkeleton(width: 72, height: 24),
                                SizedBox(height: AppSpacing.sm),
                                LoadingSkeleton(width: 56, height: 12),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xxl,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: const LoadingSkeleton(width: 64, height: 16),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: width),
                  child: Column(
                    children: [
                      for (var index = 0; index < 2; index++) ...[
                        if (index > 0) const SizedBox(height: AppSpacing.md),
                        const CommonCard(
                          padding: EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              LoadingSkeleton(width: 120, height: 16),
                              SizedBox(height: AppSpacing.sm),
                              LoadingSkeleton(width: 160, height: 12),
                              SizedBox(height: AppSpacing.lg),
                              LoadingSkeleton(width: 88, height: 48),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
