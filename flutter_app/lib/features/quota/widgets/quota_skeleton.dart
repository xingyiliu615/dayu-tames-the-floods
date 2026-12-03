import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class QuotaSkeleton extends StatelessWidget {
  const QuotaSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        LoadingSkeleton(height: AppSizes.metricMinHeight, radius: AppCorner.md),
        SizedBox(height: AppSpacing.lg),
        LoadingSkeleton(height: AppSizes.cardMinHeight, radius: AppCorner.md),
        SizedBox(height: AppSpacing.md),
        LoadingSkeleton(height: AppSizes.cardMinHeight, radius: AppCorner.md),
        SizedBox(height: AppSpacing.md),
        LoadingSkeleton(height: AppSizes.cardMinHeight, radius: AppCorner.md),
      ],
    );
  }
}
