// 关于页的「法律信息」分组：三个文本入口、同意记录、撤回同意（清除记录 + 退出）。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/app/app_exit.dart';
import 'package:dayu_zhishui/app/channel_app_exit.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/update_repository.dart';
import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/features/me/about_page.dart';
import 'package:dayu_zhishui/l10n/strings_legal.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';
import 'package:dayu_zhishui/theme/theme.dart';

class _RecordingExit implements AppExit {
  int calls = 0;

  @override
  Future<void> exit() async {
    calls++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late _RecordingExit exit;

  /// 已同意（当前版本）的状态：直接进入「关于」页，撤回同意按钮可用。
  Future<void> pumpAgreed(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'legal.consent_version': kLegalVersion,
      'legal.consent_at': DateTime(2026, 12, 3, 20, 30).millisecondsSinceEpoch,
    });
    prefs = await SharedPreferences.getInstance();
    exit = _RecordingExit();
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appExitProvider.overrideWithValue(exit),
          updateRepositoryProvider.overrideWithValue(
            FakeUpdateRepository(FakeScenario.data),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AboutPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// 关于页是列表页：目标项可能在视口外，先滚到可见。
  /// 用 `ListView` 自己的滚动内层（纵向）而不是外部任意 Scrollable。
  /// 逐次拖动直到目标进入 widget 树，再做 ensureVisible；同文案可能同时出现在
  /// 标题/副标题，所以只对已构建的 finder 取 `.first`。
  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    final list = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    for (var i = 0; i < 60 && target.evaluate().isEmpty; i++) {
      await tester.drag(list.first, const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    if (target.evaluate().isEmpty) return;
    await tester.ensureVisible(target.first);
    await tester.pumpAndSettle();
  }

  testWidgets('关于页有使用须知、隐私说明、开源许可三个入口', (tester) async {
    await pumpAgreed(tester);

    await scrollTo(tester, find.text(LegalStrings.aboutLicenses));
    expect(find.text(LegalStrings.aboutLegalSection), findsOneWidget);
    // ListItem 的标题与副标题同文案，因此各出现 2 次（标题 + 副标题）。
    expect(find.text(LegalStrings.aboutNotice), findsWidgets);
    expect(find.text(LegalStrings.aboutPrivacy), findsWidgets);
    expect(find.text(LegalStrings.aboutLicenses), findsWidgets);
  });

  testWidgets('关于页展示应用 Logo 与权利方联系入口', (tester) async {
    await pumpAgreed(tester);
    expect(find.byType(Image), findsOneWidget);
    await scrollTo(tester, find.text(MeStrings.aboutContact));
    expect(find.text(MeStrings.aboutContact), findsOneWidget);
    expect(find.text(MeStrings.aboutContactValue), findsOneWidget);
  });

  testWidgets('点「隐私说明」打开阅读页，标题带版本号', (tester) async {
    await pumpAgreed(tester);
    await scrollTo(tester, find.text(LegalStrings.aboutPrivacy));

    await tester.tap(find.text(LegalStrings.aboutPrivacy).first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        LegalStrings.docTitle(LegalStrings.privacyTitle, kLegalVersion),
      ),
      findsWidgets,
    );
    expect(find.textContaining('本应用在本机保存哪些数据'), findsOneWidget);
  });

  testWidgets('点「开源许可」打开 Flutter 许可证页', (tester) async {
    await pumpAgreed(tester);
    await scrollTo(tester, find.text(LegalStrings.aboutLicenses));

    await tester.tap(find.text(LegalStrings.aboutLicenses).first);
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('点「许可与来源」打开完整许可说明', (tester) async {
    await pumpAgreed(tester);
    await scrollTo(tester, find.text(LegalStrings.aboutLicenseSources));

    await tester.tap(find.text(LegalStrings.aboutLicenseSources).first);
    await tester.pumpAndSettle();

    expect(
      find.textContaining(LegalStrings.licensesTitle),
      findsWidgets,
    );
    expect(find.textContaining('上游'), findsWidgets);
  });

  testWidgets('显示已同意的条款版本与时间', (tester) async {
    await pumpAgreed(tester);
    await scrollTo(
      tester,
      find.textContaining(LegalStrings.aboutConsentStatus),
    );

    expect(
      find.text('${LegalStrings.aboutConsentStatus}$kLegalVersion'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        LegalStrings.consentAt(DateTime(2026, 12, 3, 20, 30)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('撤回同意：二次确认后清除记录并退出', (tester) async {
    await pumpAgreed(tester);
    await scrollTo(tester, find.text(LegalStrings.aboutWithdraw));

    await tester.tap(find.text(LegalStrings.aboutWithdraw).first);
    await tester.pumpAndSettle();
    expect(find.text(LegalStrings.aboutWithdrawTitle), findsOneWidget);

    await tester.tap(find.text(LegalStrings.aboutWithdrawConfirm));
    await tester.pumpAndSettle();

    expect(exit.calls, 1);
    // 删除后的值在 shared_preferences 读取时会返回 null；这里同时接受���下层键仍在但读不到的情况。
    expect(ConsentStore(prefs).read(), isNull);
    expect(ConsentStore(prefs).needsConsent(), isTrue);
  });

  testWidgets('撤回同意点取消不退出、记录保留', (tester) async {
    await pumpAgreed(tester);
    await scrollTo(tester, find.text(LegalStrings.aboutWithdraw));

    await tester.tap(find.text(LegalStrings.aboutWithdraw).first);
    await tester.pumpAndSettle();
    // 取消按钮文案为 AppStrings.cancel（「取消」）。
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    expect(exit.calls, 0);
    expect(ConsentStore(prefs).read()?.version, kLegalVersion);
  });

  testWidgets('字体 200% 下关于页法律分组不溢出', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpAgreed(tester);
    await scrollTo(tester, find.text(LegalStrings.aboutWithdraw));

    expect(tester.takeException(), isNull);
  });
}
