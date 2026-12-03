import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/login_repository.dart';
import 'package:water_widget/features/login/login_page.dart';
import 'package:water_widget/features/login/widgets/login_form.dart';
import 'package:water_widget/l10n/strings_login.dart';
import 'package:water_widget/theme/app_theme.dart';

void main() {
  testWidgets('手机号实时校验，未满足条件时按钮禁用', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(_loginButton(tester).onPressed, isNull);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    expect(find.text(LoginStrings.phoneError), findsNothing);

    await tester.enterText(find.byKey(const Key('login-phone')), '23800138000');
    await tester.pump();

    expect(find.text(LoginStrings.phoneError), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login-phone')), '13800138000');
    await tester.pump();
    expect(find.text(LoginStrings.phoneError), findsNothing);
    final refresh = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip(LoginStrings.captchaRefresh),
        matching: find.byType(IconButton),
      ),
    );
    expect(refresh.onPressed, isNotNull);
  });

  testWidgets('刷新图形验证码后焦点回到图形码输入框', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.enterText(find.byKey(const Key('login-phone')), '13800138000');
    await tester.pump();

    await tester.tap(find.byTooltip(LoginStrings.captchaRefresh));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.byKey(const Key('login-graph-code')),
    );
    expect(field.focusNode?.hasFocus, isTrue);
    expect(find.text(LoginStrings.captchaPlaceholder), findsNothing);
  });

  testWidgets('发送短信成功后显示倒计时并禁止重复发送', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await _fillSmsReady(tester);

    await tester.tap(find.text(LoginStrings.sendSms));
    await tester.pumpAndSettle();

    expect(find.text(LoginStrings.smsSent), findsOneWidget);
    expect(find.textContaining(LoginStrings.resendSms), findsOneWidget);
    final send = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.textContaining(LoginStrings.resendSms),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(send.onPressed, isNull);

    // 卸载页面，释放倒计时。
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('完整短信登录成功后关闭登录页', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await _fillSmsReady(tester);
    await tester.tap(find.text(LoginStrings.sendSms));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login-sms-code')), '123456');
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilledButton, LoginStrings.waterAction),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginForm), findsNothing);
    expect(find.text('登录成功'), findsOneWidget);
    expect(find.text('宿主页'), findsOneWidget);
  });

  testWidgets('可切换到积分登录入口，动作文案随之变化', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text(LoginStrings.pointsTitle));
    await tester.pumpAndSettle();

    expect(find.text(LoginStrings.pointsAction), findsOneWidget);
    expect(find.text(LoginStrings.pointsDescription), findsOneWidget);
  });

  testWidgets('重新登录入口显示脱敏手机号与对应通道标题', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(
      _app(maskedPhone: '138****8000', platform: LoginPlatformEnum.alipay),
    );
    await tester.pumpAndSettle();

    expect(find.text(LoginStrings.reloginPointsTitle), findsOneWidget);
    expect(find.text(LoginStrings.reloginHint('138****8000')), findsOneWidget);
  });
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _fillSmsReady(WidgetTester tester) async {  await tester.enterText(find.byKey(const Key('login-phone')), '13800138000');
  await tester.pump();
  await tester.tap(find.byTooltip(LoginStrings.captchaRefresh));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('login-graph-code')), '1234');
  await tester.pump();
}

ButtonStyleButton _loginButton(WidgetTester tester) {
  // 登录页只有一个 FilledButton（登录按钮）。
  return tester.widget<FilledButton>(find.byType(FilledButton));
}

Widget _app({
  String maskedPhone = '',
  LoginPlatformEnum platform = LoginPlatformEnum.app,
  LoginRepository? repository,
}) {
  return ProviderScope(
    overrides: [
      loginRepositoryProvider.overrideWithValue(
        repository ?? FakeLoginRepository(FakeScenario.data),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      initialRoute: '/login',
      routes: {
        '/': (_) => const Scaffold(body: Center(child: Text('宿主页'))),
        '/login': (_) => LoginPage(
              initialPlatform: platform,
              maskedPhone: maskedPhone,
            ),
      },
    ),
  );
}
