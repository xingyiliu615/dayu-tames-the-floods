// 关于：版本、开源地址（系统浏览器）、许可证与免责声明。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/me/update_controller.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_me.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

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
    final width = AppSpacing.widthOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text(MeStrings.aboutTitle)),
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
                      child: Container(
                        width: AppSpacing.giant,
                        height: AppSpacing.giant,
                        decoration: ShapeDecoration(
                          color: scheme.primaryContainer,
                          shape: const RoundedSuperellipseBorder(
                            borderRadius: AppRadius.lg,
                          ),
                        ),
                        child: Icon(
                          Icons.water_drop,
                          color: scheme.onPrimaryContainer,
                          size: AppSizes.iconLg,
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
                                ? MeStrings.updateVersionLabel(state.version)
                                : MeStrings.updateVersionLabel('—'),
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

  void _showLinkError(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text('${MeStrings.aboutLinkFailed}$message')),
    );
  }
}
