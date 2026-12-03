// 登录页：短信登录全流程（手机号 → 图形验证码 → 短信 → 登录）。
//
// 业务规则与网络调用在 LoginApi；本页只负责表单、焦点、倒计时与提示。
// 刷新图形验证码成功后焦点回到图形码输入框（沿用原 LoginScreen 行为）。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/features/login/login_controller.dart';
import 'package:water_widget/features/login/login_state.dart';
import 'package:water_widget/features/login/widgets/login_form.dart';
import 'package:water_widget/features/login/widgets/login_header.dart';
import 'package:water_widget/l10n/strings_login.dart';
import 'package:water_widget/theme/app_tokens.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({
    super.key,
    this.initialPlatform = LoginPlatformEnum.app,
    this.maskedPhone = '',
  });

  /// 用水登录 / 积分登录（重新登录入口按各自通道预设）。
  final LoginPlatformEnum initialPlatform;

  /// 重新登录时的脱敏手机号；为空表示添加新账号。
  final String maskedPhone;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  late final LoginArgs _args;
  late final _provider = loginControllerProvider(_args);
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _graphFocus = FocusNode();
  final FocusNode _smsFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _args = (platform: widget.initialPlatform, maskedPhone: widget.maskedPhone);
  }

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

    // 图形码刷新成功后把焦点移回图形码输入框（原 LoginScreen 的 LaunchedEffect 行为）。
    ref.listen<LoginState>(_provider, (previous, next) {
      if (previous != null && next.captchaRevision > previous.captchaRevision) {
        _graphFocus.requestFocus();
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.formMaxWidth),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.widthOf(context),
                AppSpacing.lg,
                AppSpacing.widthOf(context),
                AppSpacing.huge,
              ),
              children: [
                LoginHeader(
                  state: state,
                  maskedPhone: widget.maskedPhone,
                  onPlatformChanged: controller.setPlatform,
                ),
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
        ),
      ),
    );
  }

  String get _title {
    if (widget.maskedPhone.isEmpty) return LoginStrings.title;
    return widget.initialPlatform == LoginPlatformEnum.app
        ? LoginStrings.reloginWaterTitle
        : LoginStrings.reloginPointsTitle;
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
    Navigator.of(context).pop(true);
  }

  void _showMessage(String message, bool success) {
    // 失败文案已同时显示在表单内；SnackBar 只用于成功反馈，避免重复打断。
    if (!success || message.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
