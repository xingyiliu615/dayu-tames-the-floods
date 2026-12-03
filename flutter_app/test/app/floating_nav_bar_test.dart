// 悬浮底栏：选中态、语义、点击切换、底部内边距不遮挡、宽屏 NavigationRail、
// 状态保持、减少动画、触觉、触控目标。
import 'dart:ui' show Tristate;

import 'package:animations/animations.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/app/app_shell.dart';
import 'package:water_widget/app/native_entry_source.dart';
import 'package:water_widget/app/nav_bar_scope.dart';
import 'package:water_widget/app/tab_fade_through.dart';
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
import 'package:water_widget/features/home/home_page.dart';
import 'package:water_widget/features/tasks/tasks_page.dart';
import 'package:water_widget/l10n/strings.dart';
import 'package:water_widget/l10n/strings_tasks.dart';
import 'package:water_widget/theme/app_theme.dart';
import 'package:water_widget/theme/app_tokens.dart';
import 'package:water_widget/widgets/widgets.dart';

import '../support/fake_native_entry_source.dart';

List<String> get navLabels => [
  AppStrings.navHome,
  AppStrings.navTasks,
  AppStrings.navMe,
];

void main() {
  testWidgets('窄屏：悬浮底栏三个目的地、选中态、标签始终显示', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pump();

    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationDestination), findsNWidgets(3));

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
    expect(bar.labelBehavior, NavigationDestinationLabelBehavior.alwaysShow);
    expect(bar.height, AppSpacing.floatingNavHeight);

    // 选中项 filled、未选中 outlined；三个标签都可见。
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
    expect(find.byIcon(Icons.task_alt_outlined), findsOneWidget);
    expect(find.byIcon(Icons.person_outlined), findsOneWidget);
    for (final label in navLabels) {
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('选中指示器为 secondaryContainer 胶囊、零阴影', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pump();

    final theme = Theme.of(tester.element(find.byType(FloatingNavBar)));
    final nav = theme.navigationBarTheme;
    expect(nav.indicatorColor, theme.colorScheme.secondaryContainer);
    expect(nav.indicatorShape, isA<StadiumBorder>());
    expect(nav.backgroundColor, theme.colorScheme.surfaceContainer);
    expect(nav.elevation, 0);
    expect(nav.shadowColor, Colors.transparent);
  });

  testWidgets('悬浮：左右外边距一致、栏底距底部手势区 16dp', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pump();

    final screen = tester.getRect(find.byType(Scaffold).first);
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(bar.left - screen.left, AppSpacing.floatingNavMargin);
    expect(screen.right - bar.right, AppSpacing.floatingNavMargin);
    expect(screen.bottom - bar.bottom, AppSpacing.floatingNavMargin);
    expect(bar.height, AppSpacing.floatingNavHeight);
  });

  testWidgets('点击切换页面：选中态与页面内容同步', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    expect(navSelectedIndex(tester), 0);
    expect(find.text(AppStrings.homeTitle), findsOneWidget);

    await tapNav(tester, 1);
    await tester.pumpAndSettle();
    expect(navSelectedIndex(tester), 1);
    expect(find.text(TasksStrings.statusTitle), findsOneWidget);
    expect(find.byIcon(Icons.task_alt), findsOneWidget);
    expect(find.byIcon(Icons.task_alt_outlined), findsNothing);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);

    await tapNav(tester, 2);
    await tester.pumpAndSettle();
    expect(navSelectedIndex(tester), 2);
    expect(find.byIcon(Icons.person), findsOneWidget);

    await tapNav(tester, 0);
    await tester.pumpAndSettle();
    expect(navSelectedIndex(tester), 0);
    expect(find.text(AppStrings.homeTitle), findsOneWidget);
  });

  testWidgets('页签状态保持：切换后页面 State 不重建（页面始终在树上）', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    expect(find.byType(TasksPage, skipOffstage: false), findsOneWidget);
    final tasksState = tester.state(find.byType(TasksPage, skipOffstage: false));

    await tapNav(tester, 2);
    await tester.pumpAndSettle();
    await tapNav(tester, 0);
    await tester.pumpAndSettle();
    await tapNav(tester, 1);
    await tester.pumpAndSettle();

    expect(
      tester.state(find.byType(TasksPage, skipOffstage: false)),
      same(tasksState),
    );
  });

  testWidgets('内容不被悬浮底栏遮挡：底部内边距 = 栏高 + 外边距 + 安全区 + 8dp',
      (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(HomePage));
    final pageBottom =
        AppSpacing.floatingNavExtent(0) + AppSpacing.floatingNavGap;
    expect(pageBottom, 64 + 16 + 8);
    expect(NavBarScope.pageBottomOf(context), pageBottom);
    expect(NavBarScope.scrollBottomOf(context), pageBottom);
    // 外壳把页面底部安全区替换成悬浮底栏的占位高度。
    expect(MediaQuery.paddingOf(context).bottom, pageBottom);

    final listPadding = tester
        .widget<ListView>(
          find.descendant(
            of: find.byType(HomePage),
            matching: find.byType(ListView),
          ),
        )
        .padding!
        .resolve(TextDirection.ltr);
    expect(listPadding.bottom, pageBottom);

    // extendBody：内容延伸到悬浮底栏之下，靠内边距保证最后一项不被遮挡。
    final scaffold = tester.widget<Scaffold>(
      find
          .descendant(
            of: find.byType(AppShell),
            matching: find.byType(Scaffold),
          )
          .first,
    );
    expect(scaffold.extendBody, isTrue);

    // 滚到底：列表内容下沿（扣除底部内边距）停在悬浮底栏上沿之上。
    // F4：设备列表改成嵌套的 AnimatedList 后，页面内会有多个 Scrollable；
    // 外层（页面 ListView）的 Scrollable 在遍历顺序里排第一。
    final scrollFinder = find
        .descendant(
          of: find.byType(HomePage),
          matching: find.byType(Scrollable),
        )
        .first;
    final position = tester.state<ScrollableState>(scrollFinder).position;
    expect(position.maxScrollExtent, greaterThan(0));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    final barTop = tester.getRect(find.byType(NavigationBar)).top;
    final listBottom =
        tester.getRect(find.byType(ListView).first).bottom - listPadding.bottom;
    expect(listBottom, lessThanOrEqualTo(barTop));
  });

  testWidgets('安全区：手势区高度计入底栏与页面底部内边距', (tester) async {
    setTestSize(tester, const Size(400, 900));
    tester.view.padding = const FakeViewPadding(bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    final screen = tester.getRect(find.byType(Scaffold).first);
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(screen.bottom - bar.bottom, AppSpacing.floatingNavMargin + 34);

    final context = tester.element(find.byType(HomePage));
    final pageBottom =
        AppSpacing.floatingNavExtent(34) + AppSpacing.floatingNavGap;
    expect(NavBarScope.pageBottomOf(context), pageBottom);
    expect(MediaQuery.paddingOf(context).bottom, pageBottom);
    expect(MediaQuery.viewPaddingOf(context).bottom, pageBottom);
  });

  testWidgets('宽屏改用 NavigationRail，不显示悬浮底栏', (tester) async {
    setTestSize(tester, const Size(960, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pump();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(FloatingNavBar), findsNothing);

    await tester.tap(find.text(AppStrings.navTasks));
    await tester.pumpAndSettle();
    expect(find.text(TasksStrings.statusTitle), findsOneWidget);

    // 宽屏没有悬浮底栏：页面不额外留白（只避开系统安全区，测试环境为 0）。
    final context = tester.element(find.byType(TasksPage));
    expect(find.byType(NavBarScope), findsNothing);
    expect(NavBarScope.pageBottomOf(context), 0);
    expect(NavBarScope.scrollBottomOf(context), 0);
  });

  testWidgets('无障碍：tab 角色、选中状态、「第 x 个，共 N 个」在标签之后', (tester) async {
    final handle = tester.ensureSemantics();
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    final localizations = MaterialLocalizations.of(
      tester.element(find.byType(NavigationBar)),
    );
    // 中文环境：Material 自带译文即「第 1 个，共 3 个」。
    // Material 自带中文译文（含「标签」二字），不再自造一套文案。
    expect(localizations.tabLabel(tabIndex: 1, tabCount: 3), contains('共 3 个'));

    final destinations = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .toList();
    expect(destinations.length, 3);
    for (var i = 0; i < destinations.length; i++) {
      final node = tester.getSemantics(find.byWidget(destinations[i]));
      final position = localizations.tabLabel(tabIndex: i + 1, tabCount: 3);
      expect(node.role, SemanticsRole.tab);
      expect(node.label, contains(navLabels[i]));
      expect(node.label, contains(position));
      expect(
        node.label.indexOf(navLabels[i]),
        lessThan(node.label.indexOf(position)),
      );
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    }
    expect(destinations[0], isNotNull);
    // 选中状态由语义节点表达，不只靠颜色。
    expect(
      tester
          .getSemantics(find.byWidget(destinations[0]))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(find.byWidget(destinations[1]))
          .flagsCollection
          .isSelected,
      Tristate.isFalse,
    );
    handle.dispose();
  });

  testWidgets('读屏/键盘的点击目标与视觉目标一致，点击可切换页签', (tester) async {
    final handle = tester.ensureSemantics();
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    final tasks = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .elementAt(1);
    // 语义节点带 tap 动作，且点击区域就是该目的地本身。
    expect(
      tester
          .getSemantics(find.byWidget(tasks))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    await tester.tap(find.byWidget(tasks));
    await tester.pumpAndSettle();
    expect(navSelectedIndex(tester), 1);
    handle.dispose();
  });

  testWidgets('切换时发出 selectionClick 触觉；点当前页不重复', (tester) async {
    setTestSize(tester, const Size(400, 900));
    final log = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          log.add('${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    await tapNav(tester, 2);
    await tester.pumpAndSettle();
    expect(log, contains('HapticFeedbackType.selectionClick'));

    final count = log.length;
    await tapNav(tester, 2);
    await tester.pumpAndSettle();
    expect(log.length, count);
  });

  testWidgets('每个目的地触控目标不小于 48dp；字体 200% 不溢出', (tester) async {
    setTestSize(tester, const Size(400, 900));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final element in find.byType(NavigationDestination).evaluate()) {
      final rect = tester.getRect(find.byWidget(element.widget));
      expect(rect.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(rect.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
    }
  });

  testWidgets('系统移除动画时切换即时完成，不产生过渡帧', (tester) async {
    setTestSize(tester, const Size(400, 900));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();
    expect(
      MediaQuery.disableAnimationsOf(tester.element(find.byType(AppShell))),
      isTrue,
    );

    await tapNav(tester, 1);
    await tester.pump();
    expect(navSelectedIndex(tester), 1);
    expect(find.byType(TasksPage), findsOneWidget);
  });

  testWidgets('转场用 FadeThrough，时长 ≤300ms，不用左右滑的 PageView', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    final transition = tester.widget<TabFadeThrough>(
      find.byType(TabFadeThrough),
    );
    expect(transition.duration, AppDurations.page);
    expect(transition.duration, lessThanOrEqualTo(AppDurations.common));
    expect(transition.disableAnimations, isFalse);
    expect(find.byType(FadeThroughTransition), findsOneWidget);
    expect(find.byType(PageView), findsNothing);
    expect(find.byType(TabBarView), findsNothing);
    // 返回栈语义不变：外壳仍用 PopScope 处理「非首页返回先回首页」。
    expect(find.byWidgetPredicate((w) => w is PopScope), findsOneWidget);
  });

  testWidgets('栏体为 28dp 连续圆角、surfaceContainer 底色', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pump();

    final clip = tester.widget<ClipPath>(
      find.descendant(
        of: find.byType(FloatingNavBar),
        matching: find.byType(ClipPath),
      ),
    );
    final clipper = clip.clipper! as ShapeBorderClipper;
    final shape = clipper.shape as RoundedSuperellipseBorder;
    expect(shape.borderRadius, AppRadius.floatingNav);
    expect(AppCorner.floatingNav, 28);
    // 不使用任何模糊（BackdropFilter 会耗电，禁用）。
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('转场结束后没有持续动画（无待调度帧）', (tester) async {
    setTestSize(tester, const Size(400, 900));
    await tester.pumpWidget(buildShellApp());
    await tester.pumpAndSettle();

    await tapNav(tester, 2);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

/// 恢复默认尺寸/字体/安全区后再设置本用例的视口。
void setTestSize(WidgetTester tester, Size size) {
  tester.view.reset();
  tester.platformDispatcher.clearTextScaleFactorTestValue();
  tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// 按底栏三等分的格子中心点按（点击目标由 NavigationBar 的 InkResponse 承担）。
Future<void> tapNav(WidgetTester tester, int index) async {
  final bar = tester.getRect(find.byType(NavigationBar));
  await tester.tapAt(
    Offset(bar.left + bar.width / 3 * (index + 0.5), bar.center.dy),
  );
}

int navSelectedIndex(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Widget buildShellApp() {
  return ProviderScope(
    overrides: [
      nativeEntrySourceProvider.overrideWithValue(FakeNativeEntrySource()),
      accountRepositoryProvider.overrideWithValue(
        FakeAccountRepository(FakeScenario.data),
      ),
      deviceRepositoryProvider.overrideWithValue(
        FakeDeviceRepository(FakeScenario.data, stateful: true),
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
    child: MaterialApp(
      theme: AppTheme.light(),
      // 与 AppGate 一致：中文 Material 本地化（tab 位置文案为中文）。
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('zh', 'CN')],
      locale: const Locale('zh', 'CN'),
      home: const AppShell(),
    ),
  );
}
