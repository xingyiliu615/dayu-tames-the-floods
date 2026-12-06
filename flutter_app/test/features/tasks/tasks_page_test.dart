import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_data.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/tasks/tasks_page.dart';
import 'package:dayu_zhishui/features/tasks/widgets/task_risk_dialog.dart';
import 'package:dayu_zhishui/l10n/strings.dart';
import 'package:dayu_zhishui/l10n/strings_tasks.dart';
import 'package:dayu_zhishui/theme/app_theme.dart';
import 'package:dayu_zhishui/widgets/widgets.dart';

import '../../support/memory_account_repository.dart';
import '../../support/scripted_task_repository.dart';

void main() {
  testWidgets('数据态展示可运行账号数、运行按钮与按账号分组的运行记录', (tester) async {
    _setSize(tester);
    await tester.pumpWidget(
      _app(ScriptedTaskRepository(snapshot: fakeTaskRun())),
    );
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.runnableAccountsLabel), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, TasksStrings.runAction),
      findsOneWidget,
    );
    expect(find.text(TasksStrings.recordsSection), findsOneWidget);
    expect(find.text('138****8000'), findsWidgets);
    expect(find.text('139****9000'), findsWidgets);

    // 「请求成功」与「积分已核验变化」分开显示。
    expect(find.text('签到成功 +5分'), findsOneWidget);
    expect(find.text('本账号已确认增加 5 分'), findsOneWidget);
    expect(find.text(TasksStrings.verifiedChip('5')), findsOneWidget);
    expect(find.text('09:01:03'), findsOneWidget);
  });

  testWidgets('账号未开通积分时禁用运行并提示', (tester) async {
    _setSize(tester);
    final overview = TaskOverview(
      totalAccounts: 1,
      runnableAccounts: 0,
      dualPlatformAccounts: 0,
      canRun: false,
      summary: '1 个账号未开通积分，当前不可运行',
      pointsBlockedAccounts: 1,
      dailyKnown: false,
      dailyTotalPoints: 0,
      dailyEarnedPoints: 0,
      dailyComplete: false,
      dailyAccountCount: 0,
      dailyCompleteAccounts: 0,
    );
    await tester.pumpWidget(
      _app(
        ScriptedTaskRepository(
          overview: overview,
          snapshot: fakeTaskRunEmpty(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, TasksStrings.needPointsAction),
    );
    expect(button.onPressed, isNull);
    expect(find.textContaining('未开通积分'), findsWidgets);
  });

  testWidgets('点击运行今日任务会调用原生启动并提示已开始', (tester) async {
    _setSize(tester);
    final repository = ScriptedTaskRepository(snapshot: fakeTaskRun());
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, TasksStrings.runAction));
    await tester.pumpAndSettle();

    expect(repository.startCalls, 1);
    expect(find.text(TasksStrings.runStarted), findsOneWidget);
  });

  testWidgets('运行中按钮禁用、显示进度与逐账号状态', (tester) async {
    _setSize(tester);
    final repository = ScriptedTaskRepository(snapshot: fakeTaskRunRunning());
    await tester.pumpWidget(_app(repository));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text(TasksStrings.runningSubtitle), findsWidgets);
    // P12：今日积分有可信分母时用确定进度条，不再叠加一条不确定波浪线。
    expect(find.byType(WavyProgressIndicator), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('13/30'), findsOneWidget);
    expect(find.text(TasksStrings.dailyPointsTotalHint), findsOneWidget);
    expect(find.text('每日签到'), findsOneWidget);
    expect(find.text(TasksStrings.rateLimitHint), findsOneWidget);

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, TasksStrings.runningAction),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('部分失败展示失败记录与已核验积分，不暗示一定到账', (tester) async {
    _setSize(tester);
    await tester.pumpWidget(
      _app(ScriptedTaskRepository(snapshot: fakeTaskRunPartial())),
    );
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.partialSubtitle), findsOneWidget);
    expect(find.textContaining('到账核验失败'), findsOneWidget);
    expect(find.text(TasksStrings.verifiedChip('5')), findsOneWidget);
    expect(find.text(TasksStrings.gainedSummary('5')), findsOneWidget);
    expect(find.text(TasksStrings.gainedNote), findsOneWidget);
  });

  testWidgets('首次进入且未确认风险时弹出不可关闭的风险提示', (tester) async {
    _setSize(tester);
    final repository = ScriptedTaskRepository(
      riskConfirmed: false,
      snapshot: fakeTaskRunEmpty(),
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.byType(TaskRiskDialog), findsOneWidget);
    expect(find.text(TasksStrings.riskTitle), findsOneWidget);
    expect(find.text(TasksStrings.riskItemPointsLoss), findsOneWidget);
    expect(find.text(TasksStrings.riskDisclaimer), findsOneWidget);

    // 返回键不能关闭风险提示（与原 TaskRiskDialog 一致）。
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TaskRiskDialog), findsOneWidget);

    await tester.tap(find.text(TasksStrings.riskConfirm));
    await tester.pumpAndSettle();

    expect(find.byType(TaskRiskDialog), findsNothing);
    expect(repository.confirmCalls, 1);
    expect(repository.riskConfirmed, isTrue);
  });

  testWidgets('没有可运行账号时显示空态并可去「我的」页', (tester) async {
    _setSize(tester);
    var openedMe = false;
    await tester.pumpWidget(
      _app(
        ScriptedTaskRepository(
          overview: fakeTaskOverviewEmpty(),
          snapshot: fakeTaskRunEmpty(),
        ),
        onOpenMe: () => openedMe = true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.emptyTitle), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, AppStrings.goToMe),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.goToMe));
    await tester.pump();

    expect(openedMe, isTrue);
  });

  testWidgets('被限流时展示核心原文案并说明原因', (tester) async {
    _setSize(tester);
    final repository = ScriptedTaskRepository(snapshot: fakeTaskRun())
      ..startResult = const Err<TaskStartResult>(
        AppError(AppErrorCode.rateLimited, '请求过于频繁，请稍后再试', 'RATE_LIMITED'),
      );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, TasksStrings.runAction));
    await tester.pumpAndSettle();

    expect(find.textContaining('请求过于频繁，请稍后再试'), findsOneWidget);
    expect(find.textContaining('不会提高请求频率'), findsOneWidget);
  });

  testWidgets('加载失败显示可重试错误，重试后恢复', (tester) async {
    _setSize(tester);
    final repository = ScriptedTaskRepository()
      ..overviewError = const AppError(
        AppErrorCode.network,
        '网络不可用',
        'NETWORK',
      );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.loadFailedTitle), findsOneWidget);

    repository.overviewError = null;
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.retry));
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.recordsSection), findsOneWidget);
  });

  testWidgets('仅看失败筛选只保留失败记录，并可恢复全部记录', (tester) async {
    _setSize(tester);
    await tester.pumpWidget(
      _app(ScriptedTaskRepository(snapshot: fakeTaskRunPartial())),
    );
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.recordsFilterFailures), findsOneWidget);
    expect(find.text(TasksStrings.recordsCount(5)), findsOneWidget);

    await tester.tap(find.text(TasksStrings.recordsFilterFailures));
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.recordsFailuresCount(1)), findsOneWidget);
    expect(find.textContaining('到账核验失败'), findsOneWidget);
    expect(find.text('本账号已确认增加 5 分'), findsNothing);

    await tester.tap(find.text(TasksStrings.recordsFilterFailures));
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.recordsCount(5)), findsOneWidget);
    expect(find.text('本账号已确认增加 5 分'), findsOneWidget);
  });

  testWidgets('字体放大 200% 时任务页不溢出', (tester) async {
    _setSize(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      _app(ScriptedTaskRepository(snapshot: fakeTaskRun())),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(TasksStrings.runnableAccountsLabel), findsOneWidget);
  });

  testWidgets('今日积分已领完时显示进度与完成态并禁用运行', (tester) async {
    _setSize(tester);
    final overview = TaskOverview(
      totalAccounts: 1,
      runnableAccounts: 1,
      dualPlatformAccounts: 0,
      canRun: true,
      summary: '1 个账号可运行',
      pointsBlockedAccounts: 0,
      dailyKnown: true,
      dailyTotalPoints: 20,
      dailyEarnedPoints: 20,
      dailyComplete: true,
      dailyAccountCount: 1,
      dailyCompleteAccounts: 1,
    );
    await tester.pumpWidget(
      _app(ScriptedTaskRepository(overview: overview, snapshot: fakeTaskRun())),
    );
    await tester.pumpAndSettle();

    expect(find.text(TasksStrings.dailyPointsValue(20, 20)), findsOneWidget);
    expect(find.text(TasksStrings.dailyCompleteMessage), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, TasksStrings.dailyCompleteAction),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('未开通积分时任务页按钮打开与首页相同的底部弹窗', (tester) async {
    _setSize(tester);
    final overview = TaskOverview(
      totalAccounts: 1,
      runnableAccounts: 0,
      dualPlatformAccounts: 0,
      canRun: false,
      summary: '1 个账号未开通积分，当前不可运行',
      pointsBlockedAccounts: 1,
      dailyKnown: false,
      dailyTotalPoints: 0,
      dailyEarnedPoints: 0,
      dailyComplete: false,
      dailyAccountCount: 0,
      dailyCompleteAccounts: 0,
    );
    await tester.pumpWidget(
      _app(
        ScriptedTaskRepository(
          overview: overview,
          snapshot: fakeTaskRunEmpty(),
        ),
        accounts: MemoryAccountRepository(fakeAccounts()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(OutlinedButton, TasksStrings.pointsBlockedAction),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.pointsPromptTitle), findsOneWidget);
  });
}

Widget _app(
  ScriptedTaskRepository repository, {
  FakeTaskRunRepository? run,
  VoidCallback? onOpenMe,
  AccountRepository? accounts,
}) {
  final fakeRun = run ?? FakeTaskRunRepository();
  addTearDown(fakeRun.dispose);
  return ProviderScope(
    overrides: [
      taskRepositoryProvider.overrideWithValue(repository),
      taskRunRepositoryProvider.overrideWithValue(fakeRun),
      if (accounts != null)
        accountRepositoryProvider.overrideWithValue(accounts),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: TasksPage(onOpenMe: onOpenMe),
    ),
  );
}

void _setSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
