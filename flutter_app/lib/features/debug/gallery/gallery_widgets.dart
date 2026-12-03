// F4.5 验收页的通用外壳：分组标题 + 来源标注 + 单项说明。
// 只做布局，不定义任何视觉 token；颜色/字号全部来自当前 Theme。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

/// 一个组件分组：标题、来源、若干演示项。
class GallerySection extends StatelessWidget {
  const GallerySection({
    super.key,
    required this.title,
    required this.source,
    required this.children,
  });

  final String title;
  final String source;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.filled(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              source,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// 一个演示项：说明文字 + 组件本体。
class GalleryDemo extends StatelessWidget {
  const GalleryDemo({
    super.key,
    required this.label,
    required this.child,
    this.surface = false,
  });

  final String label;
  final Widget child;

  /// 为 true 时给演示区加一层 surfaceContainer 背景（顶栏/工具栏等需要承载面的组件）。
  final bool surface;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Padding(
      padding: EdgeInsets.all(surface ? AppSpacing.md : AppSpacing.none),
      child: child,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (surface)
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: AppRadius.lg,
              ),
              child: SizedBox(width: double.infinity, child: content),
            )
          else
            content,
        ],
      ),
    );
  }
}
