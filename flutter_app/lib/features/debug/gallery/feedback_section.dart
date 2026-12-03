// F4.5 验收页 · 反馈与进度：波浪进度（确定/不确定）、Loading indicator、
// 刷新指示器、Snackbar、对话框。
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/gallery/gallery_widgets.dart';
import 'package:water_widget/l10n/strings_gallery.dart';
import 'package:water_widget/theme/app_tokens.dart';

class FeedbackSection extends StatelessWidget {
  const FeedbackSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GallerySection(
      title: GalleryStrings.sectionFeedback,
      source: GalleryStrings.sourceM3E,
      children: [
        const GalleryDemo(
          label: GalleryStrings.wavyDeterminate,
          child: M3EProgressIndicator.linearWavy(
            value: 0.6,
            semanticsLabel: GalleryStrings.wavyDeterminate,
            semanticsValue: '60%',
          ),
        ),
        const GalleryDemo(
          label: GalleryStrings.wavyIndeterminate,
          child: M3EProgressIndicator.linearWavy(
            semanticsLabel: GalleryStrings.wavyIndeterminate,
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.wavyCircular,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: const M3EProgressIndicator.circularWavy(
              value: 0.4,
              size: AppSpacing.xxl,
              semanticsLabel: GalleryStrings.wavyCircular,
              semanticsValue: '40%',
            ),
          ),
        ),
        const GalleryDemo(
          label: GalleryStrings.loadingIndicator,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3ELoadingIndicator(size: AppSpacing.xxl),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.refresh,
          child: SizedBox(
            height: 220,
            child: M3ERefreshIndicator(
              onRefresh: () async {
                await Future<void>.delayed(const Duration(seconds: 1));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text(GalleryStrings.refreshDone)),
                );
              },
              child: ListView(
                children: const [
                  ListTile(title: Text(GalleryStrings.refreshItem)),
                  ListTile(title: Text(GalleryStrings.refreshItem)),
                  ListTile(title: Text(GalleryStrings.refreshItem)),
                  ListTile(title: Text(GalleryStrings.refreshItem)),
                ],
              ),
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.snackbar,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text(GalleryStrings.snackbarText)),
                );
              },
              label: const Text(GalleryStrings.snackbarAction),
              style: M3EButtonStyle.tonal,
            ),
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.dialog,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EButton(
              onPressed: () => _showDialog(context),
              label: const Text(GalleryStrings.dialogAction),
              style: M3EButtonStyle.tonal,
            ),
          ),
        ),
        Text(
          GalleryStrings.intro,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Future<void> _showDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => M3EDialog(
        title: GalleryStrings.dialogTitle,
        content: const Text(GalleryStrings.dialogBody),
        actions: [
          M3EButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            label: const Text(GalleryStrings.dialogCancel),
            style: M3EButtonStyle.text,
          ),
          M3EButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            label: const Text(GalleryStrings.dialogConfirm),
          ),
        ],
      ),
    );
  }
}
