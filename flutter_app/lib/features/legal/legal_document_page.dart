// 法律文档阅读页：展示 assets/legal/*.md 的完整正文（版本 + 更新日期 + Markdown 正文）。
//
// 使用须知页的「查看完整条款/隐私说明」、「关于」页的「使用须知/隐私说明/开源许可」
// 都跳到这一页，保证只有一个阅读页面与一套排版。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:water_widget/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/legal/consent_store.dart';
import 'package:water_widget/features/legal/legal_markdown.dart';
import 'package:water_widget/features/legal/legal_text_loader.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_legal.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

class LegalDocumentPage extends ConsumerWidget {
  const LegalDocumentPage({
    super.key,
    required this.document,
    this.title,
    this.embedded = false,
  });

  final LegalDocument document;

  /// 顶栏标题（不含版本）；为空时使用文档的默认名称。
  final String? title;

  /// 未同意阶段（使用须知页内）显示「关闭」而非返回箭头。
  final bool embedded;

  static String defaultTitle(LegalDocument document) => switch (document) {
    LegalDocument.disclaimer => LegalStrings.disclaimerTitle,
    LegalDocument.privacy => LegalStrings.privacyTitle,
    LegalDocument.licenses => LegalStrings.licensesTitle,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = ref.watch(legalDocumentProvider(document));
    final name = title ?? defaultTitle(document);

    return Scaffold(
      appBar: AppTopBar.mediumFlexible(
        title: name,
        automaticallyImplyLeading: !embedded,
        leading: embedded
            ? IconButton(
                icon: const Icon(Icons.close),
                tooltip: AppStrings.close,
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.contentMaxWidth,
            ),
            child: switch (text) {
              AsyncData(:final value) => _body(context, ref, name, value),
              AsyncError(:final error) => _error(context, ref, error),
              _ => ListView(
                padding: EdgeInsets.all(AppSpacing.lg),
                children: const [
                  LoadingSkeleton(),
                  SizedBox(height: AppSpacing.md),
                  LoadingSkeleton(),
                  SizedBox(height: AppSpacing.md),
                  LoadingSkeleton(),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    String name,
    LegalDocumentText value,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final width = AppSpacing.widthOf(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        width,
        AppSpacing.lg,
        width,
        AppSpacing.xxxl,
      ),
      children: [
        // 文档标题与版本：让用户知道当前读的是哪一版。
        Semantics(
          header: true,
          child: Text(
            LegalStrings.docTitle(name, value.version),
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (value.updatedAt.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${LegalStrings.docUpdatedPrefix}${value.updatedAt}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        CommonCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: LegalMarkdown(data: value.body),
        ),
      ],
    );
  }

  Widget _error(BuildContext context, WidgetRef ref, Object error) {
    return EmptyState(
      isError: true,
      icon: Icons.description_outlined,
      title: LegalStrings.loadFailed,
      message: LegalStrings.loadFailedMessage,
      action: FilledButton(
        onPressed: () => ref.invalidate(legalDocumentProvider(document)),
        child: const Text(AppStrings.retry),
      ),
    );
  }
}
