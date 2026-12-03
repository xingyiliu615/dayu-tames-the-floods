// 任务页加载骨架：与真实布局同构（状态卡 + 分区标题 + 运行记录卡）。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/nav_bar_scope.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class TasksSkeleton extends StatelessWidget {
  const TasksSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // F3：与真实列表一致，底部给悬浮底栏留出内边距。
      padding: EdgeInsets.only(
        top: AppSpacing.sm,
        bottom: NavBarScope.scrollBottomOf(context),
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
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LoadingSkeleton(width: 96, height: 16),
                        SizedBox(height: AppSpacing.md),
                        LoadingSkeleton(width: 64, height: 36),
                        SizedBox(height: AppSpacing.lg),
                        LoadingSkeleton(width: double.infinity, height: 48),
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
                  child: const LoadingSkeleton(width: 88, height: 16),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: width),
                  child: Column(
                    children: [
                      for (var index = 0; index < 2; index++) ...[
                        if (index > 0) const SizedBox(height: AppSpacing.md),
                        const CommonCard(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              LoadingSkeleton(width: 120, height: 16),
                              SizedBox(height: AppSpacing.sm),
                              LoadingSkeleton(width: 72, height: 12),
                              SizedBox(height: AppSpacing.md),
                              LoadingSkeleton(width: 240, height: 12),
                              SizedBox(height: AppSpacing.sm),
                              LoadingSkeleton(width: 200, height: 12),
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
