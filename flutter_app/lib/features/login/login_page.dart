// 登录页：手机号 → 图形验证码 → 短信验证码三级步骤。
//
// 业务规则与网络调用在 LoginApi；本页只负责步骤导航、焦点、倒计时与提示。
// 四个 MD3 视觉方案共用同一套步骤内容；发布版默认方案 A，调试版可在顶栏切换预览。
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/app/app_top_bar.dart';
import 'package:dayu_zhishui/features/login/login_controller.dart';
import 'package:dayu_zhishui/features/login/login_scheme.dart';
import 'package:dayu_zhishui/features/login/login_scheme_view.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/features/login/widgets/login_step_fields.dart';
import 'package:dayu_zhishui/features/login/widgets/login_step_head.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({
    super.key,
    this.maskedPhone = '',
    this.scheme,
    this.showSchemeMenu = kDebugMode,
  });

  /// 重新登录时的脱敏手机号；为空表示添加新账号。
  final String maskedPhone;

  /// 仅用于设计预览/测试；为空时使用 [kLoginScheme]。
  final LoginScheme? scheme;

  /// 调试版是否显示方案切换菜单；发布版始终隐藏。
  final bool showSchemeMenu;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  late final _provider = loginControllerProvider(widget.maskedPhone);
  late LoginScheme _scheme = widget.scheme ?? kLoginScheme;
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _graphFocus = FocusNode();
  final FocusNode _smsFocus = FocusNode();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _graphController = TextEditingController();
  final TextEditingController _smsController = TextEditingController();

  @override
  void dispose() {
    _phoneFocus.dispose();
    _graphFocus.dispose();
    _smsFocus.dispose();
    _phoneController.dispose();
    _graphController.dispose();
    _smsController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LoginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final scheme = widget.scheme;
    if (scheme != null && scheme != _scheme) _scheme = scheme;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final controller = ref.read(_provider.notifier);

    ref.listen<LoginState>(_provider, (previous, next) {
      if (previous != null && next.captchaRevision > previous.captchaRevision) {
        _graphFocus.requestFocus();
      }
      if (previous?.step != next.step) {
        _focusStep(next.step);
      }
    });

    final data = LoginSchemeData(
      state: state,
      fields: LoginStepFields(
        state: state,
        phoneFocus: _phoneFocus,
        graphFocus: _graphFocus,
        smsFocus: _smsFocus,
        phoneController: _phoneController,
        graphController: _graphController,
        smsController: _smsController,
        onPhoneChanged: controller.setPhone,
        onGraphChanged: controller.setGraphCode,
        onSmsChanged: controller.setSmsCode,
        onLoadCaptcha: _loadCaptcha,
        onSendSms: _sendSms,
        onConfirm: _confirm,
      ),
      actions: LoginStepActions(
        state: state,
        onConfirm: _confirm,
        onBack: _onBack,
      ),
      error: state.errorText == null
          ? null
          : LoginErrorText(message: state.errorText!),
      onStepSelected: _selectStep,
    );

    return PopScope(
      canPop: state.step == LoginStep.phone,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        controller.backStep();
      },
      child: Scaffold(
        appBar: AppTopBar.small(
          title: _title,
          leading: BackButton(onPressed: _onBack),
          actions: widget.showSchemeMenu ? [_schemeMenu()] : null,
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              if (widget.maskedPhone.isNotEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.widthOf(context),
                    AppSpacing.md,
                    AppSpacing.widthOf(context),
                    AppSpacing.none,
                  ),
                  child: Text(
                    LoginStrings.reloginHint(widget.maskedPhone),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpacing.formMaxWidth,
                    ),
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : Durations.short4,
                      child: KeyedSubtree(
                        key: ValueKey('${_scheme.name}-${state.step.name}'),
                        child: LoginSchemeView(scheme: _scheme, data: data),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuButton<LoginScheme> _schemeMenu() {
    return PopupMenuButton<LoginScheme>(
      tooltip: LoginStrings.schemePreview,
      icon: const Icon(Icons.palette_outlined),
      initialValue: _scheme,
      onSelected: (scheme) {
        setState(() => _scheme = scheme);
        _focusStep(ref.read(_provider).step);
      },
      itemBuilder: (context) => [
        for (final scheme in LoginScheme.values)
          PopupMenuItem<LoginScheme>(
            value: scheme,
            child: Text(loginSchemeLabel(scheme)),
          ),
      ],
    );
  }

  String get _title => widget.maskedPhone.isEmpty
      ? LoginStrings.title
      : LoginStrings.reloginTitle;

  void _focusStep(LoginStep step) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final node = switch (step) {
        LoginStep.phone => _phoneFocus,
        LoginStep.captcha => _graphFocus,
        LoginStep.sms => _smsFocus,
      };
      node.requestFocus();
    });
  }

  Future<void> _confirm() async {
    final controller = ref.read(_provider.notifier);
    final step = ref.read(_provider).step;
    final result = switch (step) {
      LoginStep.phone => await controller.confirmPhone(),
      LoginStep.captcha => await controller.confirmCaptcha(),
      LoginStep.sms => await controller.confirmSms(),
    };
    if (!mounted || result == null) return;
    if (!result.success) {
      // 失败文案已在表单内联显示；仅当没有可显示的字段错误时用 SnackBar 补充。
      if (ref.read(_provider).errorText == null) _showMessage(result.message);
      return;
    }
    if (step == LoginStep.captcha) _showMessage(result.message);
    if (step == LoginStep.sms) {
      _showMessage(result.message);
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _loadCaptcha() async {
    final result = await ref.read(_provider.notifier).loadCaptcha();
    if (!mounted || result == null) return;
    if (!result.success) _showMessage(result.message);
  }

  Future<void> _sendSms() async {
    final result = await ref.read(_provider.notifier).sendSms();
    if (!mounted || result == null) return;
    if (result.success) {
      _smsFocus.requestFocus();
      _showMessage(result.message);
    } else if (ref.read(_provider).errorText == null) {
      _showMessage(result.message);
    }
  }

  void _selectStep(LoginStep step) {
    ref.read(_provider.notifier).goToStep(step);
  }

  void _onBack() {
    if (ref.read(_provider).step == LoginStep.phone) {
      Navigator.of(context).pop(false);
      return;
    }
    ref.read(_provider.notifier).backStep();
  }

  void _showMessage(String message) {
    if (message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
