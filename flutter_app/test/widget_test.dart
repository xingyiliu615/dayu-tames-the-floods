import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/app/app.dart';
import 'package:dayu_zhishui/app/native_entry_source.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_state_repository.dart';
import 'package:dayu_zhishui/data/repositories/login_status_repository.dart';
import 'package:dayu_zhishui/data/repositories/settings_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';
import 'package:dayu_zhishui/data/repositories/update_repository.dart';
import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/theme/theme.dart';

import 'support/fake_native_entry_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// 写入本机同意记录（版本一致时启动直接进入应用）。
  ///
  /// 键名规则：setMockInitialValues 会补 flutter. 前缀、加载时去掉，因此预置
  /// "legal.consent_version" 后 ConsentStore 的 "flutter.legal.consent_version" 即可读到。
  void seedConsent() {
    SharedPreferences.setMockInitialValues({
      'legal.consent_version': kLegalVersion,
      'legal.consent_at': DateTime(2026, 12, 3).millisecondsSinceEpoch,
    });
  }

  Future<void> pumpApp(WidgetTester tester) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          nativeEntrySourceProvider.overrideWithValue(FakeNativeEntrySource()),
          accountRepositoryProvider.overrideWithValue(
            FakeAccountRepository(FakeScenario.data),
          ),
          deviceRepositoryProvider.overrideWithValue(
            FakeDeviceRepository(FakeScenario.data),
          ),
          deviceStateRepositoryProvider.overrideWithValue(
            FakeDeviceStateRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            FakeSettingsRepository(FakeScenario.data),
          ),
          loginStatusRepositoryProvider.overrideWithValue(
            FakeLoginStatusRepository(),
          ),
          taskRepositoryProvider.overrideWithValue(
            FakeTaskRepository(FakeScenario.data),
          ),
          taskRunRepositoryProvider.overrideWithValue(FakeTaskRunRepository()),
          updateRepositoryProvider.overrideWithValue(
            FakeUpdateRepository(FakeScenario.data),
          ),
        ],
        child: const WaterWidgetApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('启动进入应用外壳（首页 + 三个导航目的地）', (WidgetTester tester) async {
    seedConsent();
    await pumpApp(tester);

    expect(find.text(AppStrings.homeTitle), findsOneWidget);
    expect(find.text(AppStrings.navHome), findsOneWidget);
    expect(find.text(AppStrings.navTasks), findsOneWidget);
    expect(find.text(AppStrings.navMe), findsOneWidget);
  });

  testWidgets('没有同意记录时启动停在同意页，不构建应用外壳', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpApp(tester);

    expect(find.text(AppStrings.homeTitle), findsNothing);
    expect(find.text(AppStrings.navHome), findsNothing);
  });
}
