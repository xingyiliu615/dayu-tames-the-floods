// 多档吸附底部弹窗：拖拽手柄 + 吸附档位 + 统一圆角/遮罩。
// Portions derived from FlClash (GPL-3.0) `prism_ui/lib/snap_sheet.dart`
// and `sheet_header.dart`. See NOTICE.
import 'dart:math' as math;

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
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor:
          Theme.of(context).colorScheme.scrim.withValues(alpha: AppOpacity.scrim),
      builder: (sheetContext) => CommonBottomSheet(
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
    final scheme = theme.colorScheme;
    final sizes = [...snapSizes]..sort();
    assert(sizes.isNotEmpty, 'snapSizes 不能为空');
    assert(
      sizes.every((size) => size > 0 && size <= 1),
      'snapSizes 必须在 (0, 1] 内',
    );
    final initial = initialSize ?? sizes.first;
    final minSize = math.min(sizes.first, initial);
    final maxSize = math.max(sizes.last, initial);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: initial,
        minChildSize: minSize,
        maxChildSize: maxSize,
        snap: sizes.length > 1,
        snapSizes: sizes,
        builder: (context, controller) {
          return DecoratedBox(
            decoration: ShapeDecoration(
              color: scheme.surfaceContainer,
              shape: const RoundedSuperellipseBorder(
                borderRadius: AppRadius.sheetTop,
              ),
            ),
            child: Column(
              children: [
                _DragHandle(color: scheme.onSurfaceVariant),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.sm,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        tooltip: AppStrings.close,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: ListView(
                    controller: controller,
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      0,
                      AppSpacing.xl,
                      AppSpacing.xxl + bottomInset,
                    ),
                    children: [child],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.sheetDragHint,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSizes.sheetHandleTop),
        child: Center(
          child: Container(
            width: AppSizes.sheetHandleWidth,
            height: AppSizes.sheetHandleHeight,
            decoration: ShapeDecoration(
              color: color,
              shape: const RoundedSuperellipseBorder(
                borderRadius: AppRadius.full,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
