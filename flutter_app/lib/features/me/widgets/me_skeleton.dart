// 我的页骨架屏：当前账号卡 + 两个账号卡 + 设置分组。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/nav_bar_scope.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class MeSkeleton extends StatelessWidget {
  const MeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);
    return Semantics(
      label: AppStrings.loading,
      child: ExcludeSemantics(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: AppSpacing.lg,
            bottom: NavBarScope.scrollBottomOf(context),
          ),
          children: [
            _card(width, height: 112, lines: const [180, 120, 220]),
            const SizedBox(height: AppSpacing.xxl),
            _card(width, height: 148, lines: const [140, 96, 200, 200]),
            const SizedBox(height: AppSpacing.md),
            _card(width, height: 148, lines: const [140, 96, 200, 200]),
            const SizedBox(height: AppSpacing.xxl),
            _card(width, height: 200, lines: const [120, 240, 240, 240]),
          ],
        ),
      ),
    );
  }

  Widget _card(
    double width, {
    required double height,
    required List<double> lines,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: width),
      child: CommonCard(
        child: SizedBox(
          height: height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < lines.length; index++) ...[
                if (index > 0) const SizedBox(height: AppSpacing.md),
                LoadingSkeleton(
                  width: lines[index],
                  height: index == 0 ? 16 : 12,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
