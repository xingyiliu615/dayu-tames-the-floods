import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:water_widget/app/app.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/repositories/account_repository.dart';
import 'package:water_widget/data/repositories/device_repository.dart';
import 'package:water_widget/data/repositories/device_state_repository.dart';
import 'package:water_widget/data/repositories/login_status_repository.dart';
import 'package:water_widget/data/repositories/settings_repository.dart';
import 'package:water_widget/data/repositories/task_repository.dart';
import 'package:water_widget/data/repositories/task_run_repository.dart';
import 'package:water_widget/data/repositories/update_repository.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/theme/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('启动进入应用外壳（首页 + 三个导航目的地）', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          accountRepositoryProvider
              .overrideWithValue(FakeAccountRepository(FakeScenario.data)),
          deviceRepositoryProvider
              .overrideWithValue(FakeDeviceRepository(FakeScenario.data)),
          deviceStateRepositoryProvider
              .overrideWithValue(FakeDeviceStateRepository()),
          settingsRepositoryProvider
              .overrideWithValue(FakeSettingsRepository(FakeScenario.data)),
          loginStatusRepositoryProvider
              .overrideWithValue(FakeLoginStatusRepository()),
          taskRepositoryProvider
              .overrideWithValue(FakeTaskRepository(FakeScenario.data)),
          taskRunRepositoryProvider
              .overrideWithValue(FakeTaskRunRepository()),
          updateRepositoryProvider
              .overrideWithValue(FakeUpdateRepository(FakeScenario.data)),
        ],
        child: const WaterWidgetApp(),
      ),
    );
    await tester.pump();

    expect(find.text(AppStrings.homeTitle), findsOneWidget);
    expect(find.text(AppStrings.navHome), findsOneWidget);
    expect(find.text(AppStrings.navTasks), findsOneWidget);
    expect(find.text(AppStrings.navMe), findsOneWidget);
  });
}
