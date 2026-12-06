import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/login_repository.dart';
import 'package:dayu_zhishui/features/login/login_page.dart';
import 'package:dayu_zhishui/features/login/login_scheme.dart';
import 'package:dayu_zhishui/l10n/strings_login.dart';
import 'package:dayu_zhishui/theme/app_theme.dart';

void main() {
  testWidgets('手机号步骤实时校验，未满足条件时确定按钮禁用', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(_confirmButton(tester).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('login-phone')), '23800138000');
    await tester.pump();
    expect(find.text(LoginStrings.phoneError), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login-phone')), '13800138000');
    await tester.pump();
    expect(find.text(LoginStrings.phoneError), findsNothing);
    expect(_confirmButton(tester).onPressed, isNotNull);
  });

  testWidgets('确认手机号后加载图形码并进入第二步，焦点落到图形码', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await _enterPhone(tester);

    await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-graph-code')), findsOneWidget);
    expect(find.text(LoginStrings.stepCaptchaTitle), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('login-graph-code')),
    );
    expect(field.focusNode?.hasFocus, isTrue);
  });

  testWidgets('刷新图形验证码后焦点回到图形码输入框', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await _enterPhone(tester);
    await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(LoginStrings.captchaRefresh));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.byKey(const Key('login-graph-code')),
    );
    expect(field.focusNode?.hasFocus, isTrue);
    expect(find.text(LoginStrings.captchaPlaceholder), findsNothing);
  });

  testWidgets('图形码确认后发送短信并进入第三步', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await _enterPhone(tester);
    await _goToCaptcha(tester);
    await _enterGraphCode(tester);

    await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-sms-code')), findsOneWidget);
    expect(find.text(LoginStrings.stepSmsTitle), findsOneWidget);
    expect(find.text(LoginStrings.smsSent), findsOneWidget);
    expect(find.textContaining(LoginStrings.resendSms), findsOneWidget);
  });

  testWidgets('完整短信登录成功后关闭登录页', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await _enterPhone(tester);
    await _goToCaptcha(tester);
    await _enterGraphCode(tester);
    await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login-sms-code')), '123456');
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilledButton, LoginStrings.confirmAndLogin),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsNothing);
    expect(find.text('登录成功'), findsOneWidget);
    expect(find.text('宿主页'), findsOneWidget);
  });

  testWidgets('返回上一步保留已输入的手机号', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await _enterPhone(tester);
    await _goToCaptcha(tester);

    await tester.tap(find.widgetWithText(TextButton, LoginStrings.backToPhone));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-phone')), findsOneWidget);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, '13800138000');
  });

  testWidgets('登录页只有一种登录入口，不出现用水/积分登录二分', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text(LoginStrings.subtitle), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('用水登录'), findsNothing);
    expect(find.text('积分登录'), findsNothing);
  });

  testWidgets('重新登录入口显示脱敏手机号与统一标题', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(maskedPhone: '138****8000'));
    await tester.pumpAndSettle();

    expect(find.text(LoginStrings.reloginTitle), findsOneWidget);
    expect(find.text(LoginStrings.reloginHint('138****8000')), findsOneWidget);
  });

  testWidgets('四个视觉方案都渲染手机号步骤', (tester) async {
    _setPhoneSize(tester);
    for (final scheme in LoginScheme.values) {
      await tester.pumpWidget(_app(scheme: scheme));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-phone')), findsOneWidget);
      expect(find.text(LoginStrings.stepPhoneTitle), findsOneWidget);
    }
  });

  testWidgets('A 方案左上角图标使用官方不规则形状', (tester) async {
    _setPhoneSize(tester);
    await tester.pumpWidget(_app(scheme: LoginScheme.flow));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-step-icon-shape')), findsOneWidget);
  });
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _enterPhone(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('login-phone')), '13800138000');
  await tester.pump();
}

Future<void> _goToCaptcha(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
  await tester.pumpAndSettle();
}

Future<void> _enterGraphCode(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('login-graph-code')), '1234');
  await tester.pump();
}

FilledButton _confirmButton(WidgetTester tester) {
  return tester.widget<FilledButton>(find.byType(FilledButton));
}

Widget _app({
  String maskedPhone = '',
  LoginRepository? repository,
  LoginScheme? scheme,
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
        '/login': (_) => LoginPage(maskedPhone: maskedPhone, scheme: scheme),
      },
    ),
  );
}
