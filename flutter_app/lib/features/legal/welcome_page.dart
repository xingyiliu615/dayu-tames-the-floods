// 欢迎 / 登录引导页：首次同意使用须知后展示。
//
// P14：不再内嵌一份登录表单，改为进入统一的登录三级步骤页，避免两套表单行为漂移。
// 仍保留明显的「暂不登录，先看看」入口：跳过后直接进入未登录状态的首页，之后不再反复弹出。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/legal/legal_document_page.dart';
import 'package:dayu_zhishui/features/legal/legal_gate.dart';
import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/features/login/login_page.dart';
import 'package:dayu_zhishui/l10n/strings_legal.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final width = AppSpacing.widthOf(context);

    return PopScope(
      // 本页是启动流程的一环：返回键不退出应用，也不跳过（跳过必须由用户明确选择）。
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.formMaxWidth,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        width,
                        AppSpacing.xxl,
                        width,
                        AppSpacing.lg,
                      ),
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            LegalStrings.welcomeTitle,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          LegalStrings.welcomeBody,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        CommonCard(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Icon(
                                Icons.account_circle_outlined,
                                size: AppSpacing.giant,
                                color: scheme.primary,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                LegalStrings.welcomeLoginTitle,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                LegalStrings.welcomeLoginBody,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              FilledButton.icon(
                                onPressed: () => _openLogin(context, ref),
                                icon: const Icon(Icons.login),
                                label: const Text(LegalStrings.welcomeLoginCta),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 「暂不登录，先看看」固定在底部：不随内容滚动，始终可见、可点。
                  _SkipActions(
                    width: width,
                    onSkip: () =>
                        ref.read(legalGateProvider.notifier).enterApp(),
                    onPrivacy: () => _openPrivacy(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openLogin(BuildContext context, WidgetRef ref) async {
    final loggedIn = await Navigator.of(context)
        .push<bool>(MaterialPageRoute<bool>(builder: (_) => const LoginPage()));
    if (!context.mounted || loggedIn != true) return;
    // 登录成功同样进入应用外壳；账号已由原生 AccountStore 写入。
    ref.read(legalGateProvider.notifier).enterApp();
  }

  void _openPrivacy(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const LegalDocumentPage(
          document: LegalDocument.privacy,
          embedded: true,
        ),
      ),
    );
  }
}

/// 底部固定的跳过区：跳过按钮 > 说明 > 隐私说明入口（阅读隐私说明不阻断跳过）。
class _SkipActions extends StatelessWidget {
  const _SkipActions({
    required this.width,
    required this.onSkip,
    required this.onPrivacy,
  });

  final double width;
  final VoidCallback onSkip;
  final VoidCallback onPrivacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(width, AppSpacing.md, width, AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: onSkip,
            icon: const Icon(Icons.visibility_outlined, size: AppSizes.icon),
            label: const Text(LegalStrings.welcomeLater),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            LegalStrings.welcomeLaterMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            onPressed: onPrivacy,
            icon: const Icon(Icons.privacy_tip_outlined, size: AppSizes.icon),
            label: const Text(LegalStrings.welcomePrivacyLink),
          ),
        ],
      ),
    );
  }
}
