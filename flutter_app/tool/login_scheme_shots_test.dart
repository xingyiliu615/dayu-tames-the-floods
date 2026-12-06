// 本地设计稿渲染工具（不属于 test/ 默认套件，不会在 CI 运行）。
//
// 用法（Windows，需系统自带中文字体）：
//   flutter test tool/login_scheme_shots_test.dart
// 输出：docs/screenshots/login-designs/*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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

const Size _phone = Size(400, 900);
const String _fontPath = r'C:\Windows\Fonts\NotoSansSC-VF.ttf';
const String _iconFontPath =
    r'C:\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf';
const Key _shotKey = Key('shot');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final text = File(_fontPath).readAsBytesSync();
    final textLoader = FontLoader('Noto Sans SC')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(text)));
    await textLoader.load();
    final icons = File(_iconFontPath).readAsBytesSync();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(icons)));
    await iconLoader.load();
  });

  for (final scheme in LoginScheme.values) {
    testWidgets(
      'shot ${scheme.name} step 1',
      (tester) async {
        await _pump(tester, scheme);
        await tester.enterText(
          find.byKey(const Key('login-phone')),
          '13800138000',
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await _capture(tester, '${scheme.name}-step1');
      },
      timeout: const Timeout(Duration(seconds: 60)),
    );
  }

  testWidgets('shot flow step 2', (tester) async {
    await _pump(tester, LoginScheme.flow);
    await tester.enterText(find.byKey(const Key('login-phone')), '13800138000');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 5));
    await _capture(tester, 'flow-step2');
  });

  testWidgets('shot flow step 3', (tester) async {
    await _pump(tester, LoginScheme.flow);
    await tester.enterText(find.byKey(const Key('login-phone')), '13800138000');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byKey(const Key('login-graph-code')), '1234');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, LoginStrings.confirm));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byKey(const Key('login-sms-code')), '123456');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    _hideSnackBar(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await _capture(tester, 'flow-step3');
  });
}

void _hideSnackBar(WidgetTester tester) {
  final context = tester.element(find.byType(LoginPage));
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
}

Future<void> _pump(WidgetTester tester, LoginScheme scheme) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        loginRepositoryProvider.overrideWithValue(
          FakeLoginRepository(FakeScenario.data),
        ),
      ],
      child: RepaintBoundary(
        key: _shotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _theme(),
          home: LoginPage(scheme: scheme, showSchemeMenu: false),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

ThemeData _theme() {
  final base = AppTheme.light();
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Noto Sans SC'),
  );
}

Future<void> _capture(WidgetTester tester, String name) async {
  final directory = Directory('../docs/screenshots/login-designs')
    ..createSync(recursive: true);
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shotKey),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  File('${directory.path}/$name.png').writeAsBytesSync(bytes!);
}
