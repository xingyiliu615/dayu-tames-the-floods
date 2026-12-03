// 任务页占位：会话 6 实现（状态卡、风险确认、运行记录）。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.navTasks)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.only(
            top: AppSpacing.huge,
            bottom: AppSpacing.xxl,
          ),
          children: const [
            EmptyState(
              icon: Icons.task_alt_outlined,
              title: AppStrings.tasksPlaceholderTitle,
              message: AppStrings.tasksPlaceholderMessage,
            ),
          ],
        ),
      ),
    );
  }
}
