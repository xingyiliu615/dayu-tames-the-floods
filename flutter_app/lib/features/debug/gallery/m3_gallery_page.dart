// F4.5 验收页入口：debug 构建可见（release 下 kDebugMode 为常量，整段被裁剪）。
// 内容按来源分组：官方 SDK / animations / material_3_expressive。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/debug/gallery/actions_section.dart';
import 'package:dayu_zhishui/features/debug/gallery/containers_section.dart';
import 'package:dayu_zhishui/features/debug/gallery/feedback_section.dart';
import 'package:dayu_zhishui/features/debug/gallery/motion_section.dart';
import 'package:dayu_zhishui/features/debug/gallery/navigation_section.dart';
import 'package:dayu_zhishui/l10n/strings_gallery.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class M3GalleryPage extends StatelessWidget {
  const M3GalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final width = AppSpacing.widthOf(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(GalleryStrings.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.formMaxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              width,
              AppSpacing.lg,
              width,
              AppSpacing.xxxl,
            ),
            children: [
              Text(
                GalleryStrings.intro,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const ActionsSection(),
              const FeedbackSection(),
              const NavigationSection(),
              const ContainersSection(),
              const MotionSection(),
            ],
          ),
        ),
      ),
    );
  }
}
