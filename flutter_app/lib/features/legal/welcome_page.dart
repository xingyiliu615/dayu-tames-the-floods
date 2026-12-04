// 欢迎 / 登录引导页：首次同意使用须知后展示。
//
// 复用正式登录页的短信表单（手机号 → 图形验证码 → 短信验证码），并提供明显的
// 「暂不登录，先看看」入口：跳过后直接进入未登录状态的首页，之后不再反复弹出；
// 用户仍可通过各页空状态或「我的」页登录。登录与跳过互不绑定。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/legal/legal_document_page.dart';
import 'package:dayu_zhishui/features/legal/legal_gate.dart';
import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/features/login/login_controller.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/features/login/widgets/login_form.dart';
import 'package:dayu_zhishui/features/login/widgets/login_header.dart';
import 'package:dayu_zhishui/l10n/strings_legal.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage> {
  // 欢迎页只做「添加新账号」，用水登录（app 通道），没有重新登录的脱敏手机号。
  late final _provider = loginControllerProvider((
    maskedPhone: '',
    platform: LoginPlatformEnum.app,
  ));
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _graphFocus = FocusNode();
  final FocusNode _smsFocus = FocusNode();

  @override
  void dispose() {
    _phoneFocus.dispose();
    _graphFocus.dispose();
    _smsFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final controller = ref.read(_provider.notifier);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final width = AppSpacing.widthOf(context);

    // 与登录页一致：刷新图形码成功后焦点回到图形码输入框。
    ref.listen<LoginState>(_provider, (previous, next) {
      if (previous != null && next.captchaRevision > previous.captchaRevision) {
        _graphFocus.requestFocus();
      }
    });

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
                        LoginHeader(state: state, maskedPhone: ''),
                        const SizedBox(height: AppSpacing.lg),
                        LoginForm(
                          state: state,
                          phoneFocus: _phoneFocus,
                          graphFocus: _graphFocus,
                          smsFocus: _smsFocus,
                          onPhoneChanged: controller.setPhone,
                          onGraphChanged: controller.setGraphCode,
                          onSmsChanged: controller.setSmsCode,
                          onLoadCaptcha: _loadCaptcha,
                          onSendSms: _sendSms,
                          onLogin: _login,
                        ),
                      ],
                    ),
                  ),
                  // 「暂不登录，先看看」固定在底部：不随表单滚动，始终可见、可点。
                  _SkipActions(
                    width: width,
                    onSkip: _skip,
                    onPrivacy: _openPrivacy,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _skip() => ref.read(legalGateProvider.notifier).enterApp();

  void _openPrivacy() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const LegalDocumentPage(
          document: LegalDocument.privacy,
          embedded: true,
        ),
      ),
    );
  }

  Future<void> _loadCaptcha() async {
    final result = await ref.read(_provider.notifier).loadCaptcha();
    if (!mounted || result == null) return;
    _showMessage(result.message, result.success);
  }

  Future<void> _sendSms() async {
    final result = await ref.read(_provider.notifier).sendSms();
    if (!mounted || result == null) return;
    _showMessage(result.message, result.success);
    if (result.success) _smsFocus.requestFocus();
  }

  Future<void> _login() async {
    final result = await ref.read(_provider.notifier).login();
    if (!mounted || result == null) return;
    if (!result.success) {
      _showMessage(result.message, false);
      return;
    }
    _showMessage(result.message, true);
    // 登录成功同样进入应用外壳；账号已由原生 AccountStore 写入。
    ref.read(legalGateProvider.notifier).enterApp();
  }

  void _showMessage(String message, bool success) {
    // 失败文案已内联在表单里；SnackBar 只用于成功反馈，避免重复打断。
    if (!success || message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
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
