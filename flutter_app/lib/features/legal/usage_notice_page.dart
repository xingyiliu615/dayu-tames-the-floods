// 首次启动的使用须知页（全屏）。
//
// 流程：可滚动摘要 → 「查看完整条款 / 查看完整隐私说明」→ 底部「同意并继续」主按钮 +
// 「不同意并退出」次按钮。没有预先勾选的复选框：点「同意并继续」本身就是同意动作。
// 系统返回键、AppBar 返回箭头、侧滑返回都按「不同意」处理（弹出确认后关闭应用）。
//
// 本页在用户同意之前不会发起任何网络请求：它只读取本机同意记录与安装包内的文本资源。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dayu_zhishui/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/channel_app_exit.dart';
import 'package:dayu_zhishui/features/legal/legal_document_page.dart';
import 'package:dayu_zhishui/features/legal/legal_gate.dart';
import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/l10n/strings_legal.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class UsageNoticePage extends ConsumerStatefulWidget {
  const UsageNoticePage({super.key});

  @override
  ConsumerState<UsageNoticePage> createState() => _UsageNoticePageState();
}

class _UsageNoticePageState extends ConsumerState<UsageNoticePage> {
  final ScrollController _scroll = ScrollController();
  bool _leaving = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _agree() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    // 写入同意记录后由 LegalGate 切换到欢迎页；本页随即被移除。
    await ref.read(legalGateProvider.notifier).agreeOnNotice();
  }

  /// 不同意：二次确认后关闭应用。取消则留在本页继续阅读。
  Future<void> _disagree() async {
    if (_leaving) return;
    final exit = await showCommonDialog(
      context,
      title: LegalStrings.disagreeDialogTitle,
      message: LegalStrings.disagreeDialogMessage,
      confirmText: LegalStrings.disagreeDialogConfirm,
      cancelText: LegalStrings.disagreeDialogCancel,
      destructive: true,
    );
    if (exit != true || !mounted) return;
    setState(() => _leaving = true);
    await ref.read(appExitProvider).exit();
  }

  void _openDocument(LegalDocument document) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LegalDocumentPage(document: document, embedded: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final width = AppSpacing.widthOf(context);

    return PopScope(
      // 返回键 = 不同意：先确认，再关闭应用。
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _disagree();
      },
      child: Scaffold(
        appBar: AppTopBar.small(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: LegalStrings.disagree,
            onPressed: _disagree,
          ),
          title: LegalStrings.noticeLabel,
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.formMaxWidth,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Semantics(
                      container: true,
                      label: LegalStrings.noticeSemantics,
                      child: ListView(
                        controller: _scroll,
                        padding: EdgeInsets.fromLTRB(
                          width,
                          AppSpacing.lg,
                          width,
                          AppSpacing.lg,
                        ),
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              LegalStrings.noticeTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            LegalStrings.noticeSubtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          for (final item in _summaryItems) ...[
                            _SummaryCard(item: item),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _openDocument(LegalDocument.disclaimer),
                                icon: const Icon(
                                  Icons.description_outlined,
                                  size: AppSizes.icon,
                                ),
                                label: const Text(
                                  LegalStrings.viewFullDisclaimer,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _openDocument(LegalDocument.privacy),
                                icon: const Icon(
                                  Icons.privacy_tip_outlined,
                                  size: AppSizes.icon,
                                ),
                                label: const Text(LegalStrings.viewFullPrivacy),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  // 底部固定操作区：一页只有一个视觉最强的主操作。
                  _Actions(
                    width: width,
                    busy: _leaving,
                    onAgree: _agree,
                    onDisagree: _disagree,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryItem {
  const _SummaryItem(this.title, this.body);

  final String title;
  final String body;
}

const List<_SummaryItem> _summaryItems = [
  _SummaryItem(
    LegalStrings.summaryNonOfficial,
    LegalStrings.summaryNonOfficialBody,
  ),
  _SummaryItem(LegalStrings.summaryAccount, LegalStrings.summaryAccountBody),
  _SummaryItem(LegalStrings.summaryServer, LegalStrings.summaryServerBody),
  _SummaryItem(LegalStrings.summaryTasks, LegalStrings.summaryTasksBody),
  _SummaryItem(LegalStrings.summaryData, LegalStrings.summaryDataBody),
  _SummaryItem(LegalStrings.summaryNetwork, LegalStrings.summaryNetworkBody),
  _SummaryItem(LegalStrings.summaryAsIs, LegalStrings.summaryAsIsBody),
];

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.item});

  final _SummaryItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return CommonCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      // 读屏时标题与正文合并为一条，避免逐行碎片朗读。
      semanticLabel: '${item.title}。${item.body}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              item.body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.width,
    required this.busy,
    required this.onAgree,
    required this.onDisagree,
  });

  final double width;
  final bool busy;
  final VoidCallback onAgree;
  final VoidCallback onDisagree;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(width, AppSpacing.md, width, AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: busy ? null : onAgree,
            child: const Text(LegalStrings.agree),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: busy ? null : onDisagree,
            child: const Text(LegalStrings.disagree),
          ),
        ],
      ),
    );
  }
}
