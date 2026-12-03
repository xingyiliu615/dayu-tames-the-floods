// 底部弹窗：官方 Material 3 `showModalBottomSheet`（系统拖拽手柄、默认形状/遮罩）。
//
// F4.5：删除自绘连续圆角、拖拽手柄与 DraggableScrollableSheet 多档吸附；
// `snapSizes` / `initialSize` 仅为兼容旧调用保留，内容高度由弹窗自身决定。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';

class CommonBottomSheet extends StatelessWidget {
  const CommonBottomSheet({
    super.key,
    required this.title,
    required this.child,
    this.snapSizes = const [
      AppSizes.sheetDefaultInitial,
      AppSizes.sheetDefaultMax,
    ],
    this.initialSize,
  });

  final String title;
  final Widget child;
  final List<double> snapSizes;
  final double? initialSize;

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required Widget child,
    List<double> snapSizes = const [
      AppSizes.sheetDefaultInitial,
      AppSizes.sheetDefaultMax,
    ],
    double? initialSize,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: true,
      builder: (_) => CommonBottomSheet(
        title: title,
        snapSizes: snapSizes,
        initialSize: initialSize,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.sm,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleLarge),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: AppStrings.close,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.only(
                    end: AppSpacing.lg,
                    bottom: AppSpacing.lg,
                  ),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
