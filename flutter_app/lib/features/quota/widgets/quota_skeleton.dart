// 额度详情加载态：单个居中的 M3E Loading indicator（F4.5：删除多行骨架块）。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/widgets/widgets.dart';

class QuotaSkeleton extends StatelessWidget {
  const QuotaSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoadingSkeleton(height: 240);
  }
}
