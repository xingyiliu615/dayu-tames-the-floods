import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/app_shell.dart';
import 'package:water_widget/app/native_entry.dart';
import 'package:water_widget/app/native_entry_source.dart';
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
import 'package:water_widget/l10n/strings_tasks.dart';
import 'package:water_widget/theme/app_theme.dart';

import '../support/fake_native_entry_source.dart';

/// 点按悬浮底栏的目的地：取该目的地在底栏中的 1/3 区域中心。
/// 图标/文字被 `IgnorePointer` 包住（只负责显示），直接点它们不会命中点击目标。
Future<void> _tapNav(WidgetTester tester, String label) async {
  final bar = tester.getRect(find.byType(NavigationBar));
  final index = switch (label) {
    AppStrings.navHome => 0,
    AppStrings.navTasks => 1,
    _ => 2,
  };
  final cellWidth = bar.width / 3;
  await tester.tapAt(
    Offset(bar.left + cellWidth * (index + 0.5), bar.center.dy),
  );
}

void main() {
  testWidgets('窄屏使用 NavigationBar 并切换三个页面', (tester) async {
    _setSize(tester, const Size(400, 900));
    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await _tapNav(tester, AppStrings.navTasks);
    await tester.pumpAndSettle();
    expect(find.text(TasksStrings.statusTitle), findsOneWidget);

    await _tapNav(tester, AppStrings.navMe);
    await tester.pumpAndSettle();
    expect(find.text('默认账户'), findsWidgets);
    expect(find.text('138****8000'), findsWidgets);
  });

  testWidgets('宽屏使用 NavigationRail', (tester) async {
    _setSize(tester, const Size(960, 900));
    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text(AppStrings.navMe));
    await tester.pumpAndSettle();
    expect(find.text('默认账户'), findsWidgets);
  });

  testWidgets('在任务页按返回先回到首页', (tester) async {
    _setSize(tester, const Size(400, 900));
    await tester.pumpWidget(_app());
    await tester.pump();

    await _tapNav(tester, AppStrings.navTasks);
    await tester.pumpAndSettle();
    expect(find.text(TasksStrings.statusTitle), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.homeTitle), findsOneWidget);
    expect(find.text(TasksStrings.statusTitle), findsNothing);
  });

  testWidgets('字体放大 200% 外壳与首页不溢出', (tester) async {
    _setSize(tester, const Size(400, 900));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.homeTitle), findsOneWidget);
  });

  testWidgets('冷启动路由参数直接落到目标页签', (tester) async {
    _setSize(tester, const Size(400, 900));
    final entries = FakeNativeEntrySource(
      initial: const NativeEntry(target: NativeEntryTarget.tasks),
    );
    addTearDown(entries.dispose);
    await tester.pumpWidget(_app(nativeEntries: entries));
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.statusTitle), findsOneWidget);
    expect(find.text(AppStrings.homeTitle), findsNothing);
  });

  testWidgets('热启动路由参数回到外壳并提示出水恢复', (tester) async {
    _setSize(tester, const Size(400, 900));
    final entries = FakeNativeEntrySource();
    addTearDown(entries.dispose);
    await tester.pumpWidget(_app(nativeEntries: entries));
    await tester.pumpAndSettle();

    // 先压入一个二级页，模拟用户停留在额度详情/消费记录等页面。
    final context = tester.element(find.byType(AppShell));
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('二级页')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('二级页'), findsOneWidget);

    entries.emit(
      const NativeEntry(target: NativeEntryTarget.home, waterRecovery: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('二级页'), findsNothing);
    expect(find.text(AppStrings.homeTitle), findsOneWidget);
    expect(find.text(AppStrings.waterRecoveryHint), findsOneWidget);
  });

  testWidgets('未知路由兜底首页', (tester) async {
    _setSize(tester, const Size(400, 900));
    final entries = FakeNativeEntrySource();
    addTearDown(entries.dispose);
    await tester.pumpWidget(_app(nativeEntries: entries));
    await tester.pumpAndSettle();

    await _tapNav(tester, AppStrings.navMe);
    await tester.pumpAndSettle();

    final entry = NativeEntry.fromMap({'route': 'not-a-page'});
    expect(entry, isNotNull);
    entries.emit(entry!);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.homeTitle), findsOneWidget);
  });
}

Widget _app({NativeEntrySource? nativeEntries}) {
  return ProviderScope(
    overrides: [
      nativeEntrySourceProvider.overrideWithValue(
        nativeEntries ?? FakeNativeEntrySource(),
      ),
      accountRepositoryProvider
          .overrideWithValue(FakeAccountRepository(FakeScenario.data)),
      deviceRepositoryProvider.overrideWithValue(
        FakeDeviceRepository(FakeScenario.data, stateful: true),
      ),
      deviceStateRepositoryProvider
          .overrideWithValue(FakeDeviceStateRepository()),
      settingsRepositoryProvider
          .overrideWithValue(FakeSettingsRepository(FakeScenario.data)),
      loginStatusRepositoryProvider.overrideWithValue(
        FakeLoginStatusRepository(),
      ),
      taskRepositoryProvider.overrideWithValue(
        FakeTaskRepository(FakeScenario.data),
      ),
      taskRunRepositoryProvider.overrideWithValue(FakeTaskRunRepository()),
      updateRepositoryProvider
          .overrideWithValue(FakeUpdateRepository(FakeScenario.data)),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: const AppShell(),
    ),
  );
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
