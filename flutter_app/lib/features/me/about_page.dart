// 关于：版本、开源地址（系统浏览器）、法律信息（使用须知/隐私说明/开源许可/撤回同意）
// 与免责声明。
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dayu_zhishui/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/channel_app_exit.dart';
import 'package:dayu_zhishui/features/debug/gallery/m3_gallery_page.dart';
import 'package:dayu_zhishui/l10n/strings_gallery.dart';
import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/features/legal/legal_document_page.dart';
import 'package:dayu_zhishui/features/legal/legal_gate.dart';
import 'package:dayu_zhishui/features/legal/license_page.dart';
import 'package:dayu_zhishui/features/me/update_controller.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_legal.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';
import 'package:dayu_zhishui/theme/app_color_scheme.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

class AboutPage extends ConsumerStatefulWidget {
  const AboutPage({super.key});

  @override
  ConsumerState<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends ConsumerState<AboutPage> {
  @override
  void initState() {
    super.initState();
    ref.read(updateControllerProvider.notifier).ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(updateControllerProvider);
    final gate = ref.watch(legalGateProvider);
    final width = AppSpacing.widthOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppTopBar.mediumFlexible(title: MeStrings.aboutTitle, automaticallyImplyLeading: true),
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
              CommonCard(
                child: Row(
                  children: [
                    ExcludeSemantics(
                      // F6：Logo 徽章与底部悬浮栏使用同一个 StadiumBorder，
                      // 圆角形状完全一致；纸色底与 Logo 的纸底同色。
                      child: Container(
                        width: AppSizes.logoBadge,
                        height: AppSizes.logoBadge,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        clipBehavior: Clip.antiAlias,
                        decoration: ShapeDecoration(
                          color: AppColors.logoPaper,
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: AppColors.seed.withValues(alpha: 0.35),
                              width: AppSizes.dividerThickness,
                            ),
                          ),
                        ),
                        child: Image.asset(
                          'assets/logo/logo-mark.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.appName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            state.hasVersion
                                ? MeStrings.aboutVersionLine(state.version)
                                : MeStrings.aboutVersionLine('—'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ListItemGroup(
                semanticLabel: MeStrings.aboutTitle,
                children: [
                  ListItem(
                    title: MeStrings.aboutProject,
                    subtitle: MeStrings.aboutProjectValue,
                    leading: const Icon(Icons.link),
                    showChevron: true,
                    onTap: _openProject,
                  ),
                  ListItem(
                    title: MeStrings.aboutLicense,
                    subtitle: MeStrings.aboutLicenseValue,
                    leading: const Icon(Icons.description_outlined),
                  ),
                  ListItem(
                    title: MeStrings.aboutSupport,
                    subtitle: MeStrings.aboutSupportValue,
                    leading: const Icon(Icons.favorite_outline),
                    showChevron: true,
                    onTap: _openSupport,
                  ),
                  ListItem(
                    title: MeStrings.aboutContact,
                    subtitle: MeStrings.aboutContactValue,
                    leading: const Icon(Icons.support_agent),
                    showChevron: true,
                    onTap: _openContact,
                  ),
                ],
              ),
              const SectionTitle(
                title: LegalStrings.aboutLegalSection,
                padding: EdgeInsets.only(
                  top: AppSpacing.xxl,
                  bottom: AppSpacing.sm,
                ),
              ),
              ListItemGroup(
                semanticLabel: LegalStrings.aboutLegalSection,
                children: [
                  ListItem(
                    title: LegalStrings.aboutNotice,
                    subtitle: LegalStrings.aboutNotice,
                    leading: const Icon(Icons.gavel_outlined),
                    showChevron: true,
                    onTap: () => _openDocument(LegalDocument.disclaimer),
                  ),
                  ListItem(
                    title: LegalStrings.aboutPrivacy,
                    subtitle: LegalStrings.aboutPrivacy,
                    leading: const Icon(Icons.privacy_tip_outlined),
                    showChevron: true,
                    onTap: () => _openDocument(LegalDocument.privacy),
                  ),
                  ListItem(
                    title: LegalStrings.aboutLicenses,
                    subtitle: LegalStrings.aboutLicensesValue,
                    leading: const Icon(Icons.code),
                    showChevron: true,
                    onTap: () => openAppLicenses(
                      context,
                      version: state.hasVersion ? state.version : null,
                    ),
                  ),
                  ListItem(
                    title: LegalStrings.aboutLicenseSources,
                    subtitle: LegalStrings.aboutLicenseSourcesValue,
                    leading: const Icon(Icons.article_outlined),
                    showChevron: true,
                    onTap: () => _openDocument(LegalDocument.licenses),
                  ),
                  ListItem(
                    title: _consentTitle(gate.consent),
                    subtitle: _consentSubtitle(gate),
                    leading: const Icon(Icons.verified_user_outlined),
                  ),
                  ListItem(
                    title: LegalStrings.aboutWithdraw,
                    subtitle: LegalStrings.aboutWithdraw,
                    leading: const Icon(Icons.logout),
                    showChevron: true,
                    enabled: gate.canWithdraw,
                    onTap: () => _withdrawConsent(gate.canWithdraw),
                  ),
                ],
              ),
              const SectionTitle(
                title: MeStrings.aboutDisclaimerTitle,
                padding: EdgeInsets.only(
                  top: AppSpacing.xxl,
                  bottom: AppSpacing.sm,
                ),
              ),
              CommonCard(
                child: Text(
                  MeStrings.aboutDisclaimer,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              // F4.5：debug 构建的组件画廊入口（放在页尾，避免改变上面法律分组的顺序）；
              // release 下 kDebugMode 为常量，整项被裁剪。
              if (kDebugMode) ...[
                const SizedBox(height: AppSpacing.lg),
                ListItemGroup(
                  semanticLabel: GalleryStrings.entry,
                  children: [
                    ListItem(
                      title: GalleryStrings.entry,
                      subtitle: GalleryStrings.sourceM3E,
                      leading: const Icon(Icons.widgets_outlined),
                      showChevron: true,
                      onTap: _openGallery,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openProject() async {
    final outcome = await ref
        .read(updateControllerProvider.notifier)
        .openUrl(MeStrings.aboutProjectUrl);
    if (!mounted || !outcome.isError) return;
    _showLinkError(outcome.message);
  }

  Future<void> _openSupport() async {
    final outcome = await ref
        .read(updateControllerProvider.notifier)
        .openUrl(MeStrings.aboutSupportUrl);
    if (!mounted || !outcome.isError) return;
    _showLinkError(outcome.message);
  }

  /// 权利方通知与问题反馈：统一走仓库 Issues，不在应用内公开个人邮箱。
  Future<void> _openContact() async {
    final outcome = await ref
        .read(updateControllerProvider.notifier)
        .openUrl(MeStrings.aboutContactUrl);
    if (!mounted || !outcome.isError) return;
    _showLinkError(outcome.message);
  }

  /// F4.5：debug 组件画廊。
  void _openGallery() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const M3GalleryPage()),
    );
  }

  void _showLinkError(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('${MeStrings.aboutLinkFailed}$message')),
    );
  }

  /// 「使用须知 / 隐私说明 / 开源许可」都打开同一个阅读页（版本与更新日期在页首）。
  void _openDocument(LegalDocument document) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LegalDocumentPage(document: document),
      ),
    );
  }

  String _consentTitle(LegalConsent? consent) {
    if (consent == null) return LegalStrings.aboutConsentMissing;
    return '${LegalStrings.aboutConsentStatus}${consent.version}';
  }

  String _consentSubtitle(LegalGateState gate) {
    final consent = gate.consent;
    if (consent == null) return LegalStrings.aboutWithdraw;
    final at = LegalStrings.consentAt(consent.agreedAt);
    if (consent.isCurrent) {
      return '${LegalStrings.aboutConsentAtPrefix}$at';
    }
    // 记录比当前版本旧（例如用户拒绝了新版本更新后重新同意）：如实提示版本已变化。
    return '${LegalStrings.aboutConsentAtPrefix}$at · 当前版本 v$kLegalVersion';
  }

  /// 撤回同意：清除本机记录并退出应用（账号与设备数据不删除）。
  Future<void> _withdrawConsent(bool enabled) async {
    if (!enabled) return;
    final confirmed = await showCommonDialog(
      context,
      title: LegalStrings.aboutWithdrawTitle,
      message: LegalStrings.aboutWithdrawMessage,
      confirmText: LegalStrings.aboutWithdrawConfirm,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await ref.read(legalGateProvider.notifier).withdraw();
    if (!mounted) return;
    await ref.read(appExitProvider).exit();
  }
}
