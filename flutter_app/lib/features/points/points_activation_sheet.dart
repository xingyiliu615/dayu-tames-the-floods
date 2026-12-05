// 首页与任务页共用的“积分未开通”底部引导弹窗。
//
// 只负责呈现与返回用户选择；激活、跳官方、重新检测等副作用由调用页处理，
// 避免把业务逻辑放进通用组件。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/common_bottom_sheet.dart';

enum PointsActivationAction { activate, openOfficial, recheck, later }

Future<PointsActivationAction?> showPointsActivationSheet(
  BuildContext context,
) {
  return CommonBottomSheet.show<PointsActivationAction>(
    context,
    title: AppStrings.pointsPromptTitle,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.sm,
          ),
          child: Text(
            AppStrings.pointsPromptMessage,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.auto_awesome),
          title: const Text(AppStrings.pointsActivate),
          subtitle: const Text(AppStrings.pointsActivateHint),
          onTap: () =>
              Navigator.of(context).pop(PointsActivationAction.activate),
        ),
        ListTile(
          leading: const Icon(Icons.open_in_new),
          title: const Text(AppStrings.pointsOpenOfficial),
          onTap: () =>
              Navigator.of(context).pop(PointsActivationAction.openOfficial),
        ),
        ListTile(
          leading: const Icon(Icons.refresh),
          title: const Text(AppStrings.pointsRecheck),
          onTap: () =>
              Navigator.of(context).pop(PointsActivationAction.recheck),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(PointsActivationAction.later),
          child: const Text(AppStrings.pointsLater),
        ),
      ],
    ),
  );
}
