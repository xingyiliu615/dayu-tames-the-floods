// 登录页：短信登录全流程（手机号 → 图形验证码 → 短信 → 登录）。
//
// 只有一个「登录」入口；页面模式由入参决定：
// - platform=app：用水登录，写 appToken（设备、钱包）；
// - platform=alipay：积分验证，1,5 通道写 token（积分读取与积分任务需要）。
// 业务规则与网络调用在 LoginApi；本页只负责表单、焦点、倒计时与提示。
// 刷新图形验证码成功后焦点回到图形码输入框（沿用原 LoginScreen 行为）。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dayu_zhishui/app/app_top_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/features/login/login_controller.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/features/login/widgets/login_form.dart';
import 'package:dayu_zhishui/features/login/widgets/login_header.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_tokens.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({
    super.key,
    this.maskedPhone = '',
    this.platform = LoginPlatformEnum.app,
  });

  /// 重新登录时的脱敏手机号；为空表示添加新账号。
  final String maskedPhone;

  /// app=用水登录；alipay=积分验证（1,5 通道）。
  final LoginPlatformEnum platform;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  late final _provider = loginControllerProvider((
    maskedPhone: widget.maskedPhone,
    platform: widget.platform,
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

    // 图形码刷新成功后把焦点移回图形码输入框（原 LoginScreen 的 LaunchedEffect 行为）。
    ref.listen<LoginState>(_provider, (previous, next) {
      if (previous != null && next.captchaRevision > previous.captchaRevision) {
        _graphFocus.requestFocus();
      }
    });

    return Scaffold(
      appBar: AppTopBar.small(title: _title, automaticallyImplyLeading: true),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.formMaxWidth,
            ),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.widthOf(context),
                AppSpacing.lg,
                AppSpacing.widthOf(context),
                AppSpacing.huge,
              ),
              children: [
                LoginHeader(state: state, maskedPhone: widget.maskedPhone),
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
    if (widget.platform == LoginPlatformEnum.alipay) {
      return LoginStrings.verifyTitle;
    }
    return widget.maskedPhone.isEmpty
        ? LoginStrings.title
        : LoginStrings.reloginTitle;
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
