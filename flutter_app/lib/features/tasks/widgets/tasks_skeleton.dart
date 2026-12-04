// 任务页加载态：单个居中的 M3E Loading indicator（F4.5：删除多行骨架块）。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/nav_bar_scope.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class TasksSkeleton extends StatelessWidget {
  const TasksSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(bottom: NavBarScope.scrollBottomOf(context)),
      children: const [LoadingSkeleton(height: 240)],
    );
  }
}
