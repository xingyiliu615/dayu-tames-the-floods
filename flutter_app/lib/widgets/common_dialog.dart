// 统一确认对话框：M3 AlertDialog + 连续圆角 + 危险操作错误色。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/app_tokens.dart';

class CommonDialog extends StatelessWidget {
  const CommonDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    this.confirmText = AppStrings.confirm,
    this.cancelText = AppStrings.cancel,
    this.onConfirm,
    this.destructive = false,
    this.showCancel = true,
    this.confirmEnabled = true,
  });

  final String title;
  final String? message;
  final Widget? content;
  final String confirmText;
  final String cancelText;
  final VoidCallback? onConfirm;
  final bool destructive;
  final bool showCancel;
  final bool confirmEnabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final confirmButton = FilledButton(
      onPressed: confirmEnabled
          ? (onConfirm ?? () => Navigator.of(context).pop(true))
          : null,
      style: destructive
          ? FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            )
          : null,
      child: Text(confirmText),
    );

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.dialogWidth),
        child: AlertDialog(
          title: Text(title),
          content:
              content ??
              (message == null
                  ? null
                  : Text(
                      message!,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    )),
          actions: [
            if (showCancel)
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(cancelText),
              ),
            confirmButton,
          ],
        ),
      ),
    );
  }
}

/// 返回 true 表示确认；false / null 表示取消。
Future<bool?> showCommonDialog(
  BuildContext context, {
  required String title,
  String? message,
  Widget? content,
  String confirmText = AppStrings.confirm,
  String cancelText = AppStrings.cancel,
  bool destructive = false,
  bool showCancel = true,
  bool confirmEnabled = true,
  bool barrierDismissible = true,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) => CommonDialog(
      title: title,
      message: message,
      content: content,
      confirmText: confirmText,
      cancelText: cancelText,
      destructive: destructive,
      showCancel: showCancel,
      confirmEnabled: confirmEnabled,
      onConfirm: () => Navigator.of(dialogContext).pop(true),
    ),
  );
}
